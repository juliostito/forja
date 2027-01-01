import XCTest
@testable import Forja

final class ProteinGoalTests: XCTestCase {
    func testProteinGoalAtOnePointEightGramsPerKg() {
        let weightKg = 104.0
        let goal = 1.8 * weightKg
        XCTAssertEqual(goal, 187.2, accuracy: 0.0001)

        let meal = GeminiMealAnalysis(
            name: "Pollo con arroz",
            portionG: 300,
            kcal: 500,
            proteinG: 50,
            carbsG: 55,
            fatG: 8,
            fiberG: 4,
            confidence: 0.9
        )
        let log = DailyNutritionLog(
            dayKey: "2026-01-05",
            meals: [MealEntry(dayKey: "2026-01-05", analysis: meal)],
            waterMl: 1000
        )
        XCTAssertEqual(log.summary().proteinG, 50.0, accuracy: 0.0001)
    }
}
