import Foundation
import Combine

struct PlannedExercise: Identifiable, Equatable {
    var id: String { exercise.id }
    let exercise: Exercise
    let plannedSets: Int
}

/// Estado observable de la app. Las vistas solo hablan con esta clase; la persistencia vive
/// detrás de `ForjaRepository`.
@MainActor
final class ForjaStore: ObservableObject {
    @Published private(set) var profile: UserProfile = UserProfile()
    @Published private(set) var days: [String: WorkoutDayRecord] = [:]
    @Published private(set) var calibrations: [String: CalibrationRecord] = [:]
    @Published private(set) var weights: [String: WeightEntry] = [:]
    @Published private(set) var health: [String: HealthSnapshot] = [:]
    @Published var lastMessage: String?

    let repository: ForjaRepository
    let calendar: Calendar
    private let now: () -> Date

    init(
        repository: ForjaRepository,
        calendar: Calendar = .current,
        now: @escaping () -> Date = Date.init
    ) {
        self.repository = repository
        self.calendar = calendar
        self.now = now
        bootstrap()
    }

    private func bootstrap() {
        do {
            if let loaded = try repository.loadProfile() {
                profile = loaded
            } else {
                let fresh = UserProfile(startDate: calendar.startOfDay(for: now()))
                try repository.saveProfile(fresh)
                profile = fresh
            }
            days = Dictionary(uniqueKeysWithValues: try repository.loadDays().map { ($0.dayKey, $0) })
            calibrations = Dictionary(uniqueKeysWithValues: try repository.loadCalibrations().map { ($0.exerciseID, $0) })
            weights = Dictionary(uniqueKeysWithValues: try repository.loadWeights().map { ($0.dayKey, $0) })
            health = Dictionary(uniqueKeysWithValues: try repository.loadHealth().map { ($0.dayKey, $0) })
        } catch {
            lastMessage = "No se pudieron cargar los datos: \(error.localizedDescription)"
        }
    }

    func clearMessage() {
        lastMessage = nil
    }

    // MARK: - Fecha y plan

    var todayKey: String { DayKey.string(from: now(), calendar: calendar) }

    var currentPhase: PhaseInfo {
        PlanEngine.phase(on: now(), startDate: profile.startDate, calendar: calendar)
    }

    var weeksInPlan: Int {
        PlanEngine.weeksIn(on: now(), startDate: profile.startDate, calendar: calendar)
    }

    var todaySessionType: SessionType? {
        PlanEngine.sessionType(for: now(), calendar: calendar)
    }

    func plannedExercises(for type: SessionType) -> [PlannedExercise] {
        let phase = currentPhase
        return PlanEngine.sessionExercises(type, phase: phase).map { exercise in
            PlannedExercise(exercise: exercise, plannedSets: PlanEngine.plannedSets(for: exercise, phase: phase))
        }
    }

    // MARK: - Registro diario

    func record(for dayKey: String) -> WorkoutDayRecord? {
        days[dayKey]
    }

    func sets(dayKey: String, exerciseID: String) -> [SetEntry] {
        (days[dayKey]?.sets ?? [])
            .filter { $0.exerciseID == exerciseID }
            .sorted { $0.setIndex < $1.setIndex }
    }

    func setEntry(dayKey: String, exerciseID: String, setIndex: Int) -> SetEntry? {
        days[dayKey]?.sets.first { $0.exerciseID == exerciseID && $0.setIndex == setIndex }
    }

    func isDone(dayKey: String) -> Bool {
        TrainingStats.isDone(days[dayKey])
    }

    /// Crea o reemplaza la serie `setIndex` de un ejercicio en el día, conservando su id si ya existía.
    @discardableResult
    func saveSet(
        dayKey: String,
        date: Date,
        sessionType: SessionType?,
        exerciseID: String,
        setIndex: Int,
        weight: Double,
        reps: Int,
        rpe: Int,
        lumbarPain: Int,
        techniqueGood: Bool
    ) -> Bool {
        var record = days[dayKey] ?? WorkoutDayRecord(dayKey: dayKey, date: date, sessionType: sessionType)
        if record.sessionType == nil { record.sessionType = sessionType }
        let existing = record.sets.first { $0.exerciseID == exerciseID && $0.setIndex == setIndex }
        let entry = SetEntry(
            id: existing?.id ?? UUID(),
            dayKey: dayKey,
            exerciseID: exerciseID,
            setIndex: setIndex,
            weight: max(0, weight.isFinite ? weight : 0),
            reps: max(0, reps),
            rpe: min(10, max(1, rpe)),
            lumbarPain: min(10, max(0, lumbarPain)),
            techniqueGood: techniqueGood,
            createdAt: existing?.createdAt ?? date
        )
        record.sets.removeAll { $0.exerciseID == exerciseID && $0.setIndex == setIndex }
        record.sets.append(entry)
        record.sets.sort { ($0.exerciseID, $0.setIndex) < ($1.exerciseID, $1.setIndex) }
        return persistDay(record)
    }

    @discardableResult
    func deleteSet(dayKey: String, exerciseID: String, setIndex: Int) -> Bool {
        guard var record = days[dayKey] else { return true }
        record.sets.removeAll { $0.exerciseID == exerciseID && $0.setIndex == setIndex }
        if record.sets.isEmpty {
            return removeDay(dayKey: dayKey)
        }
        return persistDay(record)
    }

    @discardableResult
    func updateNotes(dayKey: String, date: Date, sessionType: SessionType?, notes: String) -> Bool {
        let trimmed = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var record = days[dayKey] else {
            guard !trimmed.isEmpty else { return true }
            return persistDay(WorkoutDayRecord(dayKey: dayKey, date: date, sessionType: sessionType, notes: trimmed))
        }
        record.notes = trimmed
        if record.sessionType == nil { record.sessionType = sessionType }
        return persistDay(record)
    }

    private func persistDay(_ record: WorkoutDayRecord) -> Bool {
        do {
            try repository.saveDay(record)
            days[record.dayKey] = record
            return true
        } catch {
            lastMessage = "No se pudo guardar la serie: \(error.localizedDescription)"
            return false
        }
    }

    private func removeDay(dayKey: String) -> Bool {
        do {
            try repository.deleteDay(dayKey: dayKey)
            days[dayKey] = nil
            return true
        } catch {
            lastMessage = "No se pudo borrar el registro: \(error.localizedDescription)"
            return false
        }
    }

    // MARK: - Calibración

    @discardableResult
    func saveCalibration(exerciseID: String, testWeight: Double, testReps: Int) -> CalibrationResult? {
        guard let exercise = ExerciseCatalog.exercise(exerciseID),
              let result = CalibrationEngine.suggest(for: exercise, testWeight: testWeight, reps: testReps) else {
            return nil
        }
        let record = CalibrationRecord(
            exerciseID: exerciseID,
            testWeight: testWeight,
            testReps: testReps,
            estimatedOneRM: result.estimatedOneRM,
            suggestedLoad: result.suggestedLoad,
            updatedAt: now()
        )
        do {
            try repository.saveCalibration(record)
            calibrations[exerciseID] = record
            return result
        } catch {
            lastMessage = "No se pudo guardar la calibración: \(error.localizedDescription)"
            return nil
        }
    }

    func calibration(for exerciseID: String) -> CalibrationRecord? {
        calibrations[exerciseID]
    }

    /// Ejercicios de peso corporal con mancuernas, ordenados como el catálogo.
    var calibratedExercises: [Exercise] {
        ExerciseCatalog.all.filter { $0.unit == .kg && $0.dumbbellKind != .none }
    }

    // MARK: - Peso y salud

    /// Guarda el peso del día si está entre 30 y 300 kg, redondeado a 0,1 kg.
    @discardableResult
    func saveWeight(kg: Double, dayKey: String? = nil, date: Date? = nil) -> Bool {
        guard kg.isFinite, kg > 30, kg < 300 else {
            lastMessage = "Escribe un peso válido en kg (entre 30 y 300)."
            return false
        }
        let key = dayKey ?? todayKey
        let entry = WeightEntry(dayKey: key, kg: (kg * 10).rounded() / 10, date: date ?? now())
        do {
            try repository.saveWeight(entry)
            weights[key] = entry
            return true
        } catch {
            lastMessage = "No se pudo guardar el peso: \(error.localizedDescription)"
            return false
        }
    }

    @discardableResult
    func deleteWeight(dayKey: String) -> Bool {
        do {
            try repository.deleteWeight(dayKey: dayKey)
            weights[dayKey] = nil
            return true
        } catch {
            lastMessage = "No se pudo borrar el peso: \(error.localizedDescription)"
            return false
        }
    }

    var sortedWeights: [WeightEntry] {
        weights.values.sorted { $0.dayKey < $1.dayKey }
    }

    func latestWeight() -> Double {
        var latest: WeightEntry?
        for entry in weights.values where entry.dayKey <= todayKey {
            if let current = latest {
                if entry.dayKey > current.dayKey { latest = entry }
            } else {
                latest = entry
            }
        }
        if let latest { return latest.kg }
        return sortedWeights.last?.kg ?? profile.startWeight
    }

    /// Pega el texto del atajo de Salud (`FORJA;pasos=...;...`), lo parsea y lo guarda como
    /// snapshot de hoy. Si trae un peso válido, también lo guarda como peso del día (como la PWA).
    @discardableResult
    func importHealth(from text: String) -> HealthMetrics? {
        guard let metrics = HealthTextParser.parse(text) else { return nil }
        let snapshot = HealthSnapshot(dayKey: todayKey, date: now(), metrics: metrics, updatedAt: now())
        do {
            try repository.saveHealth(snapshot)
            health[snapshot.dayKey] = snapshot
        } catch {
            lastMessage = "No se pudieron guardar los datos de Salud: \(error.localizedDescription)"
            return nil
        }
        if let weight = metrics.weight, weight > 30, weight < 300 {
            _ = saveWeight(kg: weight, dayKey: todayKey, date: now())
        }
        return metrics
    }

    func healthSnapshot(for dayKey: String) -> HealthSnapshot? {
        health[dayKey]
    }

    // MARK: - Progresión y estadísticas

    func suggestedLoad(for exercise: Exercise, plannedSets: Int) -> LoadSuggestion {
        let last = TrainingAdvisor.lastSets(for: exercise.id, before: todayKey, days: days)
        return TrainingAdvisor.suggest(
            exercise: exercise,
            lastSets: last,
            calibration: calibrations[exercise.id],
            plannedSets: plannedSets
        )
    }

    func todayProgression(for exercise: Exercise, plannedSets: Int) -> ProgressionResult {
        ProgressionEngine.evaluate(
            exercise: exercise,
            sets: sets(dayKey: todayKey, exerciseID: exercise.id),
            plannedSets: plannedSets
        )
    }

    func streak() -> Int {
        TrainingStats.streak(days: days, startDate: profile.startDate, now: now(), calendar: calendar)
    }

    func weekCount() -> Int {
        TrainingStats.weekCount(days: days, now: now(), calendar: calendar)
    }

    var sessionsDone: Int {
        TrainingStats.sessionsDone(days: days)
    }

    var personalRecords: [PersonalRecord] {
        TrainingStats.personalRecords(days: days)
    }

    var targets: PlanTargets {
        PlanTargets.compute(profile: profile, latestWeight: latestWeight(), weeksIn: weeksInPlan)
    }

    var stepsGoal: Int {
        PlanTargets.stepsGoal(weeksIn: weeksInPlan)
    }

    // MARK: - Ajustes

    @discardableResult
    func saveProfile(_ newProfile: UserProfile) -> Bool {
        do {
            try repository.saveProfile(newProfile)
            profile = newProfile
            return true
        } catch {
            lastMessage = "No se pudo guardar el perfil: \(error.localizedDescription)"
            return false
        }
    }
}
