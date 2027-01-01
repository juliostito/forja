import Foundation
/// Metas diarias de nutrición de Julio (desde `mechanics.json`).
struct NutritionGoals: Equatable, Codable, Sendable {
    var kcal: Double
    var proteinG: Double
    var fatG: Double
    var fiberG: Double
    var waterLiters: Double
    static let julio = NutritionGoals(
        kcal: 2250,
        proteinG: 145,
        fatG: 70,
        fiberG: 30,
        waterLiters: 3.4
    )
    var waterMl: Int {
        Int((waterLiters * 1000.0).rounded())
    }
}
/// Resultado validado del análisis de una foto con Gemini.
struct GeminiMealAnalysis: Equatable, Codable, Sendable {
    var name: String
    var portionG: Double
    var kcal: Double
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    var fiberG: Double
    /// Confianza en `[0, 1]`. Con `< 0.6` la UI exige corrección o confirmación antes de guardar.
    var confidence: Double
    static let lowConfidenceThreshold: Double = 0.6
    var requiresCorrection: Bool {
        confidence < Self.lowConfidenceThreshold
    }
    func scaled(toPortionG newPortionG: Double) -> GeminiMealAnalysis {
        guard portionG > 0, newPortionG > 0, newPortionG.isFinite else { return self }
        let factor = newPortionG / portionG
        return GeminiMealAnalysis(
            name: name,
            portionG: Self.round1(newPortionG),
            kcal: Self.round1(kcal * factor),
            proteinG: Self.round1(proteinG * factor),
            carbsG: Self.round1(carbsG * factor),
            fatG: Self.round1(fatG * factor),
            fiberG: Self.round1(fiberG * factor),
            confidence: confidence
        )
    }
    private static func round1(_ value: Double) -> Double {
        (value * 10.0).rounded() / 10.0
    }
}
/// Comida registrada en el diario de un día.
struct MealEntry: Identifiable, Equatable, Codable, Sendable {
    let id: UUID
    let dayKey: String
    var name: String
    var portionG: Double
    var kcal: Double
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    var fiberG: Double
    var confidence: Double
    var wasCorrected: Bool
    var photoFilename: String?
    var createdAt: Date
    init(
        id: UUID = UUID(),
        dayKey: String,
        analysis: GeminiMealAnalysis,
        wasCorrected: Bool = false,
        photoFilename: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.dayKey = dayKey
        self.name = analysis.name
        self.portionG = analysis.portionG
        self.kcal = analysis.kcal
        self.proteinG = analysis.proteinG
        self.carbsG = analysis.carbsG
        self.fatG = analysis.fatG
        self.fiberG = analysis.fiberG
        self.confidence = analysis.confidence
        self.wasCorrected = wasCorrected
        self.photoFilename = photoFilename
        self.createdAt = createdAt
    }
    init(
        id: UUID = UUID(),
        dayKey: String,
        name: String,
        portionG: Double,
        kcal: Double,
        proteinG: Double,
        carbsG: Double,
        fatG: Double,
        fiberG: Double,
        confidence: Double = 1.0,
        wasCorrected: Bool = false,
        photoFilename: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.dayKey = dayKey
        self.name = name
        self.portionG = portionG
        self.kcal = kcal
        self.proteinG = proteinG
        self.carbsG = carbsG
        self.fatG = fatG
        self.fiberG = fiberG
        self.confidence = confidence
        self.wasCorrected = wasCorrected
        self.photoFilename = photoFilename
        self.createdAt = createdAt
    }
}
/// Diario nutricional completo de un día.
struct DailyNutritionLog: Identifiable, Equatable, Codable, Sendable {
    var id: String { dayKey }
    let dayKey: String
    var meals: [MealEntry]
    var waterMl: Int
    init(dayKey: String, meals: [MealEntry] = [], waterMl: Int = 0) {
        self.dayKey = dayKey
        self.meals = meals
        self.waterMl = max(0, waterMl)
    }
    func summary(against goals: NutritionGoals = .julio) -> DailyNutritionSummary {
        DailyNutritionSummary(log: self, goals: goals)
    }
}
/// Totales diarios y progreso frente a las metas.
struct DailyNutritionSummary: Equatable, Sendable {
    let kcal: Double
    let proteinG: Double
    let carbsG: Double
    let fatG: Double
    let fiberG: Double
    let waterMl: Int
    let goals: NutritionGoals
    init(log: DailyNutritionLog, goals: NutritionGoals = .julio) {
        var totalKcal = 0.0
        var totalProt = 0.0
        var totalCarbs = 0.0
        var totalFat = 0.0
        var totalFiber = 0.0
        for meal in log.meals {
            totalKcal += meal.kcal
            totalProt += meal.proteinG
            totalCarbs += meal.carbsG
            totalFat += meal.fatG
            totalFiber += meal.fiberG
        }
        self.kcal = Self.round1(totalKcal)
        self.proteinG = Self.round1(totalProt)
        self.carbsG = Self.round1(totalCarbs)
        self.fatG = Self.round1(totalFat)
        self.fiberG = Self.round1(totalFiber)
        self.waterMl = log.waterMl
        self.goals = goals
    }
    var waterLiters: Double {
        Double(waterMl) / 1000.0
    }
    var kcalRemaining: Double { goals.kcal - kcal }
    var proteinRemainingG: Double { goals.proteinG - proteinG }
    var fatRemainingG: Double { goals.fatG - fatG }
    var fiberRemainingG: Double { goals.fiberG - fiberG }
    var waterRemainingMl: Int { goals.waterMl - waterMl }
    var kcalProgress: Double { Self.ratio(kcal, goals.kcal) }
    var proteinProgress: Double { Self.ratio(proteinG, goals.proteinG) }
    var fatProgress: Double { Self.ratio(fatG, goals.fatG) }
    var fiberProgress: Double { Self.ratio(fiberG, goals.fiberG) }
    var waterProgress: Double { Self.ratio(Double(waterMl), Double(goals.waterMl)) }
    private static func round1(_ value: Double) -> Double {
        (value * 10.0).rounded() / 10.0
    }
    private static func ratio(_ value: Double, _ goal: Double) -> Double {
        guard goal > 0 else { return 0 }
        return min(1.0, max(0.0, value / goal))
    }
}
