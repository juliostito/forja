import Foundation
/// Única frontera de persistencia del diario de nutrición.
@MainActor
protocol NutritionRepository: AnyObject {
    func loadGoals() throws -> NutritionGoals?
    func saveGoals(_ goals: NutritionGoals) throws
    func loadLogs() throws -> [DailyNutritionLog]
    func saveLog(_ log: DailyNutritionLog) throws
    func deleteLog(dayKey: String) throws
}
/// Implementación en memoria para tests y previews.
@MainActor
final class InMemoryNutritionRepository: NutritionRepository {
    private var goals: NutritionGoals?
    private var logs: [String: DailyNutritionLog] = [:]
    init(goals: NutritionGoals? = nil, logs: [DailyNutritionLog] = []) {
        self.goals = goals
        for log in logs { self.logs[log.dayKey] = log }
    }
    func loadGoals() throws -> NutritionGoals? { goals }
    func saveGoals(_ goals: NutritionGoals) throws { self.goals = goals }
    func loadLogs() throws -> [DailyNutritionLog] {
        logs.values.sorted { $0.dayKey < $1.dayKey }
    }
    func saveLog(_ log: DailyNutritionLog) throws { logs[log.dayKey] = log }
    func deleteLog(dayKey: String) throws { logs[dayKey] = nil }
}
/// Implementación local persistente en `Documents/forja_nutrition.json`.
@MainActor
final class FileNutritionRepository: NutritionRepository {
    private struct Snapshot: Codable {
        var goals: NutritionGoals?
        var logs: [String: DailyNutritionLog]
    }
    private let fileURL: URL
    private var snapshot: Snapshot
    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            self.fileURL = docs.appendingPathComponent("forja_nutrition.json")
        }
        if let data = try? Data(contentsOf: self.fileURL),
           let decoded = try? JSONDecoder().decode(Snapshot.self, from: data) {
            self.snapshot = decoded
        } else {
            self.snapshot = Snapshot(goals: nil, logs: [:])
        }
    }
    func loadGoals() throws -> NutritionGoals? {
        snapshot.goals
    }
    func saveGoals(_ goals: NutritionGoals) throws {
        snapshot.goals = goals
        try persist()
    }
    func loadLogs() throws -> [DailyNutritionLog] {
        snapshot.logs.values.sorted { $0.dayKey < $1.dayKey }
    }
    func saveLog(_ log: DailyNutritionLog) throws {
        snapshot.logs[log.dayKey] = log
        try persist()
    }
    func deleteLog(dayKey: String) throws {
        snapshot.logs[dayKey] = nil
        try persist()
    }
    private func persist() throws {
        let data = try JSONEncoder().encode(snapshot)
        try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
    }
}
