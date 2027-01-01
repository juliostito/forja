import XCTest
@testable import Forja

final class TravelModeEngineTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Santiago")!
        return c
    }

    func testEvaluateActivatesAfterTwoMissedTrainingDays() {
        let start = calendar.date(from: DateComponents(year: 2026, month: 1, day: 5))! // lunes
        let now = calendar.date(from: DateComponents(year: 2026, month: 1, day: 8))! // jueves

        let status = TravelModeEngine.evaluate(days: [:], startDate: start, now: now, calendar: calendar)
        XCTAssertTrue(status.isActive)
        XCTAssertEqual(status.consecutiveMissedDays, 2)
        XCTAssertEqual(status.missedDayKeys, ["2026-01-05", "2026-01-06"])
        XCTAssertNotNil(status.circuit)
    }

    func testEvaluateInactiveWhenRecentSessionDone() {
        let start = calendar.date(from: DateComponents(year: 2026, month: 1, day: 5))!
        let tuesday = calendar.date(from: DateComponents(year: 2026, month: 1, day: 6))!
        let now = calendar.date(from: DateComponents(year: 2026, month: 1, day: 8))!
        let record = WorkoutDayRecord(
            dayKey: "2026-01-06",
            date: tuesday,
            sessionType: .lowerA,
            sets: [SetEntry(dayKey: "2026-01-06", exerciseID: "boxsq", setIndex: 0, weight: 9, reps: 12, rpe: 8, lumbarPain: 0, techniqueGood: true)]
        )

        let status = TravelModeEngine.evaluate(days: ["2026-01-06": record], startDate: start, now: now, calendar: calendar)
        XCTAssertFalse(status.isActive)
    }
}
