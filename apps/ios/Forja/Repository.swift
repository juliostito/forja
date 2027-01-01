import Foundation

struct UserProfile: Codable, Equatable, Sendable {
    var age: Int
    var height: Double
    var startWeight: Double
    var startDate: Date
    var trainTime: String
    var why: String
    var penalty: String
    /// "m" o "f"; solo se usa para el cálculo de objetivos del Coach.
    var sex: String
    var signedAt: Date?

    init(
        age: Int = 30,
        height: Double = 173,
        startWeight: Double = 104,
        startDate: Date = Date(),
        trainTime: String = "07:00",
        why: String = "",
        penalty: String = "",
        sex: String = "m",
        signedAt: Date? = nil
    ) {
        self.age = age
        self.height = height
        self.startWeight = startWeight
        self.startDate = startDate
        self.trainTime = trainTime
        self.why = why
        self.penalty = penalty
        self.sex = sex
        self.signedAt = signedAt
    }
}

struct WeightEntry: Identifiable, Equatable, Codable, Sendable {
    var id: String { dayKey }
    let dayKey: String
    var kg: Double
    var date: Date
}

/// Única frontera de persistencia. Hoy la implementa SwiftData; mañana podrá implementarla
/// un repositorio remoto (Supabase) sin tocar la UI ni `ForjaStore`.
@MainActor
protocol ForjaRepository: AnyObject {
    func loadProfile() throws -> UserProfile?
    func saveProfile(_ profile: UserProfile) throws

    func loadDays() throws -> [WorkoutDayRecord]
    func saveDay(_ record: WorkoutDayRecord) throws
    func deleteDay(dayKey: String) throws

    func loadCalibrations() throws -> [CalibrationRecord]
    func saveCalibration(_ record: CalibrationRecord) throws

    func loadWeights() throws -> [WeightEntry]
    func saveWeight(_ entry: WeightEntry) throws
    func deleteWeight(dayKey: String) throws

    func loadHealth() throws -> [HealthSnapshot]
    func saveHealth(_ snapshot: HealthSnapshot) throws
}

/// Implementación en memoria para tests y vistas previas de SwiftUI.
@MainActor
final class InMemoryRepository: ForjaRepository {
    private var profile: UserProfile?
    private var days: [String: WorkoutDayRecord] = [:]
    private var calibrations: [String: CalibrationRecord] = [:]
    private var weights: [String: WeightEntry] = [:]
    private var health: [String: HealthSnapshot] = [:]

    init(
        profile: UserProfile? = nil,
        days: [WorkoutDayRecord] = [],
        calibrations: [CalibrationRecord] = [],
        weights: [WeightEntry] = [],
        health: [HealthSnapshot] = []
    ) {
        self.profile = profile
        for day in days { self.days[day.dayKey] = day }
        for c in calibrations { self.calibrations[c.exerciseID] = c }
        for w in weights { self.weights[w.dayKey] = w }
        for h in health { self.health[h.dayKey] = h }
    }

    func loadProfile() throws -> UserProfile? { profile }

    func saveProfile(_ profile: UserProfile) throws { self.profile = profile }

    func loadDays() throws -> [WorkoutDayRecord] {
        days.values.sorted { $0.dayKey < $1.dayKey }
    }

    func saveDay(_ record: WorkoutDayRecord) throws { days[record.dayKey] = record }

    func deleteDay(dayKey: String) throws { days[dayKey] = nil }

    func loadCalibrations() throws -> [CalibrationRecord] {
        calibrations.values.sorted { $0.exerciseID < $1.exerciseID }
    }

    func saveCalibration(_ record: CalibrationRecord) throws { calibrations[record.exerciseID] = record }

    func loadWeights() throws -> [WeightEntry] {
        weights.values.sorted { $0.dayKey < $1.dayKey }
    }

    func saveWeight(_ entry: WeightEntry) throws { weights[entry.dayKey] = entry }

    func deleteWeight(dayKey: String) throws { weights[dayKey] = nil }

    func loadHealth() throws -> [HealthSnapshot] {
        health.values.sorted { $0.dayKey < $1.dayKey }
    }

    func saveHealth(_ snapshot: HealthSnapshot) throws { health[snapshot.dayKey] = snapshot }
}
