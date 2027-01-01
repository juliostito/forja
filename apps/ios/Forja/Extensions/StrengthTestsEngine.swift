import Foundation

enum StrengthTestKind: String, Codable, CaseIterable, Sendable {
    case pushupsByLevel
    case boxSquat60s
    case sidePlank

    var title: String {
        switch self {
        case .pushupsByLevel: return "Flexiones por niveles"
        case .boxSquat60s: return "Sentadillas a banca (60 s)"
        case .sidePlank: return "Plancha lateral"
        }
    }

    var unitLabel: String {
        switch self {
        case .pushupsByLevel: return "reps"
        case .boxSquat60s: return "reps"
        case .sidePlank: return "s"
        }
    }
}

enum PushupLevel: String, Codable, CaseIterable, Sendable {
    case wall = "Pared"
    case incline = "Inclinada (banca/mesa)"
    case knee = "Rodillas"
    case floor = "Suelo"
}

struct StrengthTestRecord: Identifiable, Equatable, Codable, Sendable {
    let id: UUID
    let week: Int
    let kind: StrengthTestKind
    let level: PushupLevel?
    let score: Int
    let notes: String
    let recordedAt: Date

    init(
        id: UUID = UUID(),
        week: Int,
        kind: StrengthTestKind,
        level: PushupLevel? = nil,
        score: Int,
        notes: String = "",
        recordedAt: Date = Date()
    ) {
        self.id = id
        self.week = week
        self.kind = kind
        self.level = level
        self.score = max(0, score)
        self.notes = notes
        self.recordedAt = recordedAt
    }
}

@MainActor
protocol StrengthTestsRepository: AnyObject {
    func loadRecords() throws -> [StrengthTestRecord]
    func saveRecord(_ record: StrengthTestRecord) throws
    func deleteRecord(id: UUID) throws
}

@MainActor
final class InMemoryStrengthTestsRepository: StrengthTestsRepository {
    private var records: [UUID: StrengthTestRecord] = [:]

    init(records: [StrengthTestRecord] = []) {
        for r in records { self.records[r.id] = r }
    }

    func loadRecords() throws -> [StrengthTestRecord] {
        records.values.sorted { ($0.week, $0.recordedAt) < ($1.week, $1.recordedAt) }
    }

    func saveRecord(_ record: StrengthTestRecord) throws {
        records[record.id] = record
    }

    func deleteRecord(id: UUID) throws {
        records[id] = nil
    }
}

/// Persistencia propia en `Documents/forja_strength_tests.json`, siguiendo el patrón de `FileNutritionRepository`.
@MainActor
final class FileStrengthTestsRepository: StrengthTestsRepository {
    private struct Snapshot: Codable {
        var records: [UUID: StrengthTestRecord]
    }

    private let fileURL: URL
    private var snapshot: Snapshot

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            self.fileURL = docs.appendingPathComponent("forja_strength_tests.json")
        }
        if let data = try? Data(contentsOf: self.fileURL),
           let decoded = try? JSONDecoder().decode(Snapshot.self, from: data) {
            self.snapshot = decoded
        } else {
            self.snapshot = Snapshot(records: [:])
        }
    }

    func loadRecords() throws -> [StrengthTestRecord] {
        snapshot.records.values.sorted { ($0.week, $0.recordedAt) < ($1.week, $1.recordedAt) }
    }

    func saveRecord(_ record: StrengthTestRecord) throws {
        snapshot.records[record.id] = record
        try persist()
    }

    func deleteRecord(id: UUID) throws {
        snapshot.records[id] = nil
        try persist()
    }

    private func persist() throws {
        let data = try JSONEncoder().encode(snapshot)
        try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
    }
}

enum StrengthTestsEngine {
    static let testWeeks: [Int] = [4, 8, 12]

    static func isTestWeek(_ week: Int) -> Bool {
        testWeeks.contains(week)
    }

    static func nextTestWeek(afterCurrentWeek totalWeek: Int) -> Int? {
        testWeeks.first { $0 >= totalWeek }
    }

    static func latestByKind(records: [StrengthTestRecord], week: Int) -> [StrengthTestKind: StrengthTestRecord] {
        var result: [StrengthTestKind: StrengthTestRecord] = [:]
        for record in records where record.week == week {
            if let existing = result[record.kind] {
                if record.recordedAt >= existing.recordedAt {
                    result[record.kind] = record
                }
            } else {
                result[record.kind] = record
            }
        }
        return result
    }
}
