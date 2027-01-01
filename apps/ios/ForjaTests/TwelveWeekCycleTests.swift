import XCTest
@testable import Forja

final class TwelveWeekCycleTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Santiago")!
        return c
    }

    func testCurrentPhaseMatchesEightPlusOneCycle() {
        let start = calendar.date(from: DateComponents(year: 2026, month: 1, day: 5, hour: 12))!
        let week1 = PlanEngine.phase(on: start, startDate: start, calendar: calendar)
        XCTAssertEqual(week1.phase, 1)
        XCTAssertEqual(week1.totalWeek, 1)
        XCTAssertFalse(week1.isDeload)

        let week9 = calendar.date(byAdding: .day, value: 8 * 7, to: start)!
        let deload1 = PlanEngine.phase(on: week9, startDate: start, calendar: calendar)
        XCTAssertTrue(deload1.isDeload)
        XCTAssertEqual(deload1.totalWeek, 9)

        let week18 = calendar.date(byAdding: .day, value: 17 * 7, to: start)!
        let deload2 = PlanEngine.phase(on: week18, startDate: start, calendar: calendar)
        XCTAssertTrue(deload2.isDeload)
        XCTAssertEqual(deload2.totalWeek, 18)
    }

    func testStrengthTestWeeksContract() {
        XCTAssertEqual(StrengthTestsEngine.testWeeks, [4, 8, 12])
        XCTAssertTrue(StrengthTestsEngine.isTestWeek(4))
        XCTAssertTrue(StrengthTestsEngine.isTestWeek(8))
        XCTAssertTrue(StrengthTestsEngine.isTestWeek(12))
        XCTAssertFalse(StrengthTestsEngine.isTestWeek(6))
        XCTAssertEqual(StrengthTestsEngine.nextTestWeek(afterCurrentWeek: 1), 4)
        XCTAssertEqual(StrengthTestsEngine.nextTestWeek(afterCurrentWeek: 5), 8)
        XCTAssertEqual(StrengthTestsEngine.nextTestWeek(afterCurrentWeek: 9), 12)
    }
}
