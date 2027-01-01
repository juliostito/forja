import Foundation
import Combine
/// Estado observable del diario nutricional, metas y configuración no secreta de Gemini.
@MainActor
final class NutritionStore: ObservableObject {
    @Published private(set) var goals: NutritionGoals = .julio
    @Published private(set) var logs: [String: DailyNutritionLog] = [:]
    @Published var modelName: String {
        didSet {
            UserDefaults.standard.set(modelName, forKey: Self.modelDefaultsKey)
        }
    }
    @Published var hasAcceptedPrivacyNotice: Bool {
        didSet {
            UserDefaults.standard.set(hasAcceptedPrivacyNotice, forKey: Self.privacyDefaultsKey)
        }
    }
    @Published var savePhotosLocally: Bool {
        didSet {
            UserDefaults.standard.set(savePhotosLocally, forKey: Self.savePhotosDefaultsKey)
        }
    }
    @Published var lastMessage: String?
    let repository: NutritionRepository
    private let calendar: Calendar
    private let now: () -> Date
    private static let modelDefaultsKey = "forja.gemini.model"
    private static let privacyDefaultsKey = "forja.gemini.privacyAccepted"
    private static let savePhotosDefaultsKey = "forja.gemini.savePhotosLocally"
    init(
        repository: NutritionRepository,
        calendar: Calendar = .current,
        now: @escaping () -> Date = Date.init
    ) {
        self.repository = repository
        self.calendar = calendar
        self.now = now
        self.modelName = UserDefaults.standard.string(forKey: Self.modelDefaultsKey) ?? GeminiVisionClient.defaultModel
        self.hasAcceptedPrivacyNotice = UserDefaults.standard.bool(forKey: Self.privacyDefaultsKey)
        self.savePhotosLocally = UserDefaults.standard.bool(forKey: Self.savePhotosDefaultsKey)
        bootstrap()
    }
    private func bootstrap() {
        do {
            if let loadedGoals = try repository.loadGoals() {
                goals = loadedGoals
            } else {
                goals = .julio
                try repository.saveGoals(.julio)
            }
            logs = Dictionary(uniqueKeysWithValues: try repository.loadLogs().map { ($0.dayKey, $0) })
        } catch {
            lastMessage = "No se pudo cargar el diario de nutrición: \(error.localizedDescription)"
        }
    }
    var todayKey: String {
        DayKey.string(from: now(), calendar: calendar)
    }
    func log(for dayKey: String) -> DailyNutritionLog {
        logs[dayKey] ?? DailyNutritionLog(dayKey: dayKey)
    }
    func summary(for dayKey: String) -> DailyNutritionSummary {
        log(for: dayKey).summary(against: goals)
    }
    @discardableResult
    func addMeal(
        dayKey: String? = nil,
        analysis: GeminiMealAnalysis,
        wasCorrected: Bool,
        photoFilename: String? = nil
    ) -> Bool {
        let key = dayKey ?? todayKey
        var dayLog = logs[key] ?? DailyNutritionLog(dayKey: key)
        let entry = MealEntry(
            dayKey: key,
            analysis: analysis,
            wasCorrected: wasCorrected,
            photoFilename: photoFilename,
            createdAt: now()
        )
        dayLog.meals.append(entry)
        return persist(dayLog)
    }
    @discardableResult
    func deleteMeal(id: UUID, dayKey: String? = nil) -> Bool {
        let key = dayKey ?? todayKey
        guard var dayLog = logs[key] else { return true }
        if let removed = dayLog.meals.first(where: { $0.id == id }), let photo = removed.photoFilename {
            MealPhotoStorage.delete(filename: photo)
        }
        dayLog.meals.removeAll { $0.id == id }
        if dayLog.meals.isEmpty && dayLog.waterMl == 0 {
            do {
                try repository.deleteLog(dayKey: key)
                logs[key] = nil
                return true
            } catch {
                lastMessage = "No se pudo borrar el registro: \(error.localizedDescription)"
                return false
            }
        }
        return persist(dayLog)
    }
    @discardableResult
    func addWater(ml: Int, dayKey: String? = nil) -> Bool {
        let key = dayKey ?? todayKey
        var dayLog = logs[key] ?? DailyNutritionLog(dayKey: key)
        dayLog.waterMl = max(0, dayLog.waterMl + ml)
        return persist(dayLog)
    }
    @discardableResult
    func updateGoals(_ newGoals: NutritionGoals) -> Bool {
        do {
            try repository.saveGoals(newGoals)
            goals = newGoals
            return true
        } catch {
            lastMessage = "No se pudieron guardar las metas: \(error.localizedDescription)"
            return false
        }
    }
    func deleteAllSavedPhotos() {
        MealPhotoStorage.deleteAll()
        for key in logs.keys {
            guard var dayLog = logs[key] else { continue }
            var changed = false
            for idx in dayLog.meals.indices where dayLog.meals[idx].photoFilename != nil {
                dayLog.meals[idx].photoFilename = nil
                changed = true
            }
            if changed {
                _ = persist(dayLog)
            }
        }
    }
    private func persist(_ log: DailyNutritionLog) -> Bool {
        do {
            try repository.saveLog(log)
            logs[log.dayKey] = log
            return true
        } catch {
            lastMessage = "No se pudo guardar el diario: \(error.localizedDescription)"
            return false
        }
    }
}
