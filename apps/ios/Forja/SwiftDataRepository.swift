import Foundation
import SwiftData

// Modelos SwiftData locales. Solo esta capa conoce SwiftData; la UI usa `ForjaStore`.
// Las series de un día se guardan como JSON (`setsData`) para mantener un esquema mínimo
// y estable; se codifican/decodifican con las mismas claves que `SetEntry`.

@Model
final class SDProfile {
    @Attribute(.unique) var id: String
    var age: Int
    var height: Double
    var startWeight: Double
    var startDate: Date
    var trainTime: String
    var why: String
    var penalty: String
    var sex: String
    var signedAt: Date?

    init(profile: UserProfile) {
        self.id = "profile"
        self.age = profile.age
        self.height = profile.height
        self.startWeight = profile.startWeight
        self.startDate = profile.startDate
        self.trainTime = profile.trainTime
        self.why = profile.why
        self.penalty = profile.penalty
        self.sex = profile.sex
        self.signedAt = profile.signedAt
    }

    func apply(_ profile: UserProfile) {
        age = profile.age
        height = profile.height
        startWeight = profile.startWeight
        startDate = profile.startDate
        trainTime = profile.trainTime
        why = profile.why
        penalty = profile.penalty
        sex = profile.sex
        signedAt = profile.signedAt
    }

    var value: UserProfile {
        UserProfile(
            age: age,
            height: height,
            startWeight: startWeight,
            startDate: startDate,
            trainTime: trainTime,
            why: why,
            penalty: penalty,
            sex: sex,
            signedAt: signedAt
        )
    }
}

@Model
final class SDWorkoutDay {
    @Attribute(.unique) var dayKey: String
    var date: Date
    var sessionTypeRaw: String?
    var notes: String
    var setsData: Data

    init(record: WorkoutDayRecord) throws {
        self.dayKey = record.dayKey
        self.date = record.date
        self.sessionTypeRaw = record.sessionType?.rawValue
        self.notes = record.notes
        self.setsData = try JSONEncoder().encode(record.sets)
    }

    func apply(_ record: WorkoutDayRecord) throws {
        date = record.date
        sessionTypeRaw = record.sessionType?.rawValue
        notes = record.notes
        setsData = try JSONEncoder().encode(record.sets)
    }

    func value() -> WorkoutDayRecord? {
        let sets = (try? JSONDecoder().decode([SetEntry].self, from: setsData)) ?? []
        return WorkoutDayRecord(
            dayKey: dayKey,
            date: date,
            sessionType: sessionTypeRaw.flatMap(SessionType.init(rawValue:)),
            notes: notes,
            sets: sets
        )
    }
}

@Model
final class SDCalibration {
    @Attribute(.unique) var exerciseID: String
    var testWeight: Double
    var testReps: Int
    var estimatedOneRM: Double
    var suggestedLoad: Double
    var updatedAt: Date

    init(record: CalibrationRecord) {
        self.exerciseID = record.exerciseID
        self.testWeight = record.testWeight
        self.testReps = record.testReps
        self.estimatedOneRM = record.estimatedOneRM
        self.suggestedLoad = record.suggestedLoad
        self.updatedAt = record.updatedAt
    }

    func apply(_ record: CalibrationRecord) {
        testWeight = record.testWeight
        testReps = record.testReps
        estimatedOneRM = record.estimatedOneRM
        suggestedLoad = record.suggestedLoad
        updatedAt = record.updatedAt
    }

    var value: CalibrationRecord {
        CalibrationRecord(
            exerciseID: exerciseID,
            testWeight: testWeight,
            testReps: testReps,
            estimatedOneRM: estimatedOneRM,
            suggestedLoad: suggestedLoad,
            updatedAt: updatedAt
        )
    }
}

@Model
final class SDWeight {
    @Attribute(.unique) var dayKey: String
    var kg: Double
    var date: Date

    init(entry: WeightEntry) {
        self.dayKey = entry.dayKey
        self.kg = entry.kg
        self.date = entry.date
    }

    func apply(_ entry: WeightEntry) {
        kg = entry.kg
        date = entry.date
    }

    var value: WeightEntry {
        WeightEntry(dayKey: dayKey, kg: kg, date: date)
    }
}

@Model
final class SDHealth {
    @Attribute(.unique) var dayKey: String
    var date: Date
    var steps: Int?
    var kcal: Int?
    var exMin: Int?
    var rhr: Int?
    var weight: Double?
    var sleep: Double?
    var updatedAt: Date

    init(snapshot: HealthSnapshot) {
        self.dayKey = snapshot.dayKey
        self.date = snapshot.date
        self.steps = snapshot.steps
        self.kcal = snapshot.kcal
        self.exMin = snapshot.exMin
        self.rhr = snapshot.rhr
        self.weight = snapshot.weight
        self.sleep = snapshot.sleep
        self.updatedAt = snapshot.updatedAt
    }

    func apply(_ snapshot: HealthSnapshot) {
        date = snapshot.date
        steps = snapshot.steps
        kcal = snapshot.kcal
        exMin = snapshot.exMin
        rhr = snapshot.rhr
        weight = snapshot.weight
        sleep = snapshot.sleep
        updatedAt = snapshot.updatedAt
    }

    var value: HealthSnapshot {
        HealthSnapshot(
            dayKey: dayKey,
            date: date,
            metrics: HealthMetrics(steps: steps, kcal: kcal, exMin: exMin, rhr: rhr, weight: weight, sleep: sleep),
            updatedAt: updatedAt
        )
    }
}

/// Almacén local con SwiftData. Se crea con el `ModelContext` del `ModelContainer` de la app
/// (o de un contenedor en memoria para previews).
@MainActor
final class SwiftDataRepository: ForjaRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    static func makeContainer(inMemory: Bool) throws -> ModelContainer {
        let schema = Schema([
            SDProfile.self, SDWorkoutDay.self, SDCalibration.self, SDWeight.self, SDHealth.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    func loadProfile() throws -> UserProfile? {
        try context.fetch(FetchDescriptor<SDProfile>()).first?.value
    }

    func saveProfile(_ profile: UserProfile) throws {
        if let existing = try context.fetch(FetchDescriptor<SDProfile>()).first {
            existing.apply(profile)
        } else {
            context.insert(SDProfile(profile: profile))
        }
        try context.save()
    }

    func loadDays() throws -> [WorkoutDayRecord] {
        let stored = try context.fetch(FetchDescriptor<SDWorkoutDay>())
        return stored.compactMap { $0.value() }.sorted { $0.dayKey < $1.dayKey }
    }

    func saveDay(_ record: WorkoutDayRecord) throws {
        let key = record.dayKey
        let descriptor = FetchDescriptor<SDWorkoutDay>(predicate: #Predicate { $0.dayKey == key })
        if let existing = try context.fetch(descriptor).first {
            try existing.apply(record)
        } else {
            context.insert(try SDWorkoutDay(record: record))
        }
        try context.save()
    }

    func deleteDay(dayKey: String) throws {
        let key = dayKey
        let descriptor = FetchDescriptor<SDWorkoutDay>(predicate: #Predicate { $0.dayKey == key })
        for item in try context.fetch(descriptor) {
            context.delete(item)
        }
        try context.save()
    }

    func loadCalibrations() throws -> [CalibrationRecord] {
        try context.fetch(FetchDescriptor<SDCalibration>()).map(\.value).sorted { $0.exerciseID < $1.exerciseID }
    }

    func saveCalibration(_ record: CalibrationRecord) throws {
        let key = record.exerciseID
        let descriptor = FetchDescriptor<SDCalibration>(predicate: #Predicate { $0.exerciseID == key })
        if let existing = try context.fetch(descriptor).first {
            existing.apply(record)
        } else {
            context.insert(SDCalibration(record: record))
        }
        try context.save()
    }

    func loadWeights() throws -> [WeightEntry] {
        try context.fetch(FetchDescriptor<SDWeight>()).map(\.value).sorted { $0.dayKey < $1.dayKey }
    }

    func saveWeight(_ entry: WeightEntry) throws {
        let key = entry.dayKey
        let descriptor = FetchDescriptor<SDWeight>(predicate: #Predicate { $0.dayKey == key })
        if let existing = try context.fetch(descriptor).first {
            existing.apply(entry)
        } else {
            context.insert(SDWeight(entry: entry))
        }
        try context.save()
    }

    func deleteWeight(dayKey: String) throws {
        let key = dayKey
        let descriptor = FetchDescriptor<SDWeight>(predicate: #Predicate { $0.dayKey == key })
        for item in try context.fetch(descriptor) {
            context.delete(item)
        }
        try context.save()
    }

    func loadHealth() throws -> [HealthSnapshot] {
        try context.fetch(FetchDescriptor<SDHealth>()).map(\.value).sorted { $0.dayKey < $1.dayKey }
    }

    func saveHealth(_ snapshot: HealthSnapshot) throws {
        let key = snapshot.dayKey
        let descriptor = FetchDescriptor<SDHealth>(predicate: #Predicate { $0.dayKey == key })
        if let existing = try context.fetch(descriptor).first {
            existing.apply(snapshot)
        } else {
            context.insert(SDHealth(snapshot: snapshot))
        }
        try context.save()
    }
}
