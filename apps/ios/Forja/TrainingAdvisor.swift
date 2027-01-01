import Foundation

struct LoadSuggestion: Equatable, Sendable {
    let load: Double?
    let message: String
}

struct PersonalRecord: Identifiable, Equatable, Sendable {
    var id: String { exercise.id }
    let exercise: Exercise
    let weight: Double
    let reps: Int
    let dayKey: String
}

/// Sugerencias de carga, rachas y récords a partir de los registros locales.
enum TrainingAdvisor {
    /// Últimas series registradas de un ejercicio en un día anterior a `dayKey`.
    static func lastSets(for exerciseID: String, before dayKey: String, days: [String: WorkoutDayRecord]) -> [SetEntry]? {
        for key in days.keys.filter({ $0 < dayKey }).sorted().reversed() {
            guard let day = days[key] else { continue }
            let sets = day.sets.filter { $0.exerciseID == exerciseID }.sorted { $0.setIndex < $1.setIndex }
            if !sets.isEmpty { return sets }
        }
        return nil
    }

    /// Texto y carga sugerida para el editor de hoy, con la misma idea que `suggestion()` de la PWA:
    /// si la última vez se completó el tope con buena técnica, propone la carga siguiente ya armable.
    static func suggest(
        exercise: Exercise,
        lastSets: [SetEntry]?,
        calibration: CalibrationRecord?,
        plannedSets: Int
    ) -> LoadSuggestion {
        if let lastSets, !lastSets.isEmpty {
            let result = ProgressionEngine.evaluate(exercise: exercise, sets: lastSets, plannedSets: plannedSets)
            let repsText = lastSets.map { String($0.reps) }.joined(separator: "/")
            switch result.status {
            case .increase(let next):
                return LoadSuggestion(
                    load: next,
                    message: "¡Subes! Hiciste el máximo la vez pasada → \(Exercise.formatKg(next)) kg."
                )
            case .atCap:
                return LoadSuggestion(load: lastSets.map(\.weight).max() ?? 0, message: result.message)
            case .notWeighted:
                return LoadSuggestion(
                    load: nil,
                    message: "¡Dominado! Pasa a la versión más difícil: \(exercise.progressionNote)"
                )
            case .hold:
                if exercise.unit == .kg {
                    let current = lastSets.map(\.weight).max() ?? 0
                    let weightText = current > 0 ? " con \(Exercise.formatKg(current)) kg" : ""
                    return LoadSuggestion(
                        load: current,
                        message: "La vez pasada: \(repsText) reps\(weightText). Meta: +1 rep en al menos una serie."
                    )
                }
                let unit = exercise.unit == .seconds ? "s" : "reps"
                return LoadSuggestion(
                    load: nil,
                    message: "La vez pasada: \(repsText) \(unit). Meta: +1 rep en al menos una serie."
                )
            }
        }

        if exercise.unit == .kg {
            if let calibration {
                return LoadSuggestion(
                    load: calibration.suggestedLoad,
                    message: "Calibración: \(Exercise.formatKg(calibration.testWeight)) kg × \(calibration.testReps) → 1RM ~\(Exercise.formatKg(calibration.estimatedOneRM)) kg. Prueba con ~\(Exercise.formatKg(calibration.suggestedLoad)) kg."
                )
            }
            if let start = exercise.startWeight {
                return LoadSuggestion(
                    load: start,
                    message: "Primera vez: empieza con ~\(Exercise.formatKg(start)) kg y deja 2–3 reps en reserva."
                )
            }
        }
        return LoadSuggestion(load: nil, message: "Primera vez: deja 2–3 reps en reserva.")
    }
}

/// Estadísticas locales para Progreso y Coach. Replican las funciones de la PWA.
enum TrainingStats {
    static func isDone(_ record: WorkoutDayRecord?) -> Bool {
        guard let record else { return false }
        return !record.sets.isEmpty
    }

    /// Días seguidos de entreno (lun, mar, jue, vie) con registro; hoy sin hacer no rompe la racha.
    static func streak(
        days: [String: WorkoutDayRecord],
        startDate: Date,
        now: Date,
        calendar: Calendar = .current
    ) -> Int {
        var count = 0
        let start = calendar.startOfDay(for: startDate)
        let todayKey = DayKey.string(from: now, calendar: calendar)
        var cursor = calendar.startOfDay(for: now)
        for _ in 0..<400 {
            let key = DayKey.string(from: cursor, calendar: calendar)
            if key < DayKey.string(from: start, calendar: calendar) { break }
            if PlanEngine.sessionType(for: cursor, calendar: calendar) != nil {
                if isDone(days[key]) {
                    count += 1
                } else if key != todayKey {
                    break
                }
            }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }

    /// Sesiones hechas esta semana (lunes a domingo).
    static func weekCount(
        days: [String: WorkoutDayRecord],
        now: Date,
        calendar: Calendar = .current
    ) -> Int {
        let today = calendar.startOfDay(for: now)
        let weekday = calendar.component(.weekday, from: today) // 1 = domingo ... 7 = sábado
        let daysFromMonday = (weekday + 5) % 7
        guard let monday = calendar.date(byAdding: .day, value: -daysFromMonday, to: today) else { return 0 }
        var count = 0
        for offset in 0..<7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: monday) else { continue }
            let key = DayKey.string(from: day, calendar: calendar)
            if PlanEngine.sessionType(for: day, calendar: calendar) != nil, isDone(days[key]) {
                count += 1
            }
        }
        return count
    }

    static func sessionsDone(days: [String: WorkoutDayRecord]) -> Int {
        days.values.filter { !$0.sets.isEmpty }.count
    }

    /// Mejor serie por ejercicio (peso*100 + reps), sin contar las variantes de versión mínima.
    static func personalRecords(days: [String: WorkoutDayRecord]) -> [PersonalRecord] {
        var best: [String: (score: Double, weight: Double, reps: Int, dayKey: String)] = [:]
        for dayKey in days.keys.sorted() {
            guard let day = days[dayKey] else { continue }
            for set in day.sets {
                guard !set.exerciseID.hasSuffix("_min"), ExerciseCatalog.exercise(set.exerciseID) != nil else { continue }
                let score = set.weight * 100 + Double(set.reps)
                if let current = best[set.exerciseID], current.score >= score { continue }
                best[set.exerciseID] = (score, set.weight, set.reps, dayKey)
            }
        }
        let order = Dictionary(uniqueKeysWithValues: ExerciseCatalog.all.enumerated().map { item in
            (item.element.id, item.offset)
        })
        return best.compactMap { pair -> PersonalRecord? in
            guard let exercise = ExerciseCatalog.exercise(pair.key) else { return nil }
            return PersonalRecord(
                exercise: exercise,
                weight: pair.value.weight,
                reps: pair.value.reps,
                dayKey: pair.value.dayKey
            )
        }.sorted { (order[$0.exercise.id] ?? 0) < (order[$1.exercise.id] ?? 0) }
    }
}

/// Objetivos calculados como `targets()` y `stepsGoal()` de la PWA.
struct PlanTargets: Equatable, Sendable {
    let bmr: Int
    let tdee: Int
    let kcal: Int
    let prot: Int
    let fat: Int
    let carbs: Int
    let water: String
    let fiber: Int

    static func stepsGoal(weeksIn: Int) -> Int {
        min(10000, 6000 + 1000 * (max(0, weeksIn) / 2))
    }

    static func compute(profile: UserProfile, latestWeight: Double, weeksIn: Int) -> PlanTargets {
        let w = latestWeight
        let p = profile
        let bmr = 10 * w + 6.25 * p.height - 5 * Double(p.age) + (p.sex == "f" ? -161 : 5)
        let tdee = bmr * 1.45
        let kcal = ((tdee - 600) / 50).rounded() * 50
        let prot = (2 * (p.height - 100) / 5).rounded() * 5
        let fat = (kcal * 0.28 / 9).rounded()
        let carbs = ((kcal - prot * 4 - kcal * 0.28) / 4).rounded()
        return PlanTargets(
            bmr: Int(bmr.rounded()),
            tdee: Int(tdee.rounded()),
            kcal: Int(kcal),
            prot: Int(prot),
            fat: Int(fat),
            carbs: Int(carbs),
            water: String(format: "%.1f", w * 0.033),
            fiber: 30
        )
    }
}
