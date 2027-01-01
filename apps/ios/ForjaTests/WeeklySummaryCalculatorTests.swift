import XCTest
@testable import Forja

final class WeeklySummaryCalculatorTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Santiago")!
        return c
    }

    func testComputeAggregatesSetsWeightsAndProtein() {
        let now = calendar.date(from: DateComponents(year: 2026, month: 1, day: 11, hour: 12))!
        let dayRecord = WorkoutDayRecord(
            dayKey: "2026-01-11",
            date: now,
            sessionType: .upperA,
            sets: [SetEntry(dayKey: "2026-01-11", exerciseID: "press", setIndex: 0, weight: 8, reps: 12, rpe: 8, lumbarPain: 0, techniqueGood: true)]
        )
        let weightEntry = WeightEntry(dayKey: "2026-01-11", kg: 103.5, date: now)
        let meal = MealEntry(
            dayKey: "2026-01-11",
            name: "Atún",
            portionG: 150,
            kcal: 220,
            proteinG: 38,
            carbsG: 0,
            fatG: 5,
            fiberG: 0
        )
        let log = DailyNutritionLog(dayKey: "2026-01-11", meals: [meal], waterMl: 2000)

        let report = WeeklySummaryCalculator.compute(
            workoutDays: ["2026-01-11": dayRecord],
            weights: ["2026-01-11": weightEntry],
            nutritionLogs: ["2026-01-11": log],
            proteinGoalG: 180,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(report.exerciseDays, 1)
        XCTAssertEqual(report.totalSets, 1)
        XCTAssertEqual(report.weightTrend.currentAverageKg ?? 0, 103.5, accuracy: 0.0001)
        XCTAssertEqual(report.averageProteinG ?? 0, 38.0, accuracy: 0.0001)
    }
}
