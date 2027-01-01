import XCTest
@testable import Forja

final class RecalibrationEngineTests: XCTestCase {
    func testIsDueAt28Days() {
        let cal = Calendar(identifier: .gregorian)
        let start = cal.date(from: DateComponents(year: 2026, month: 1, day: 1))!
        let day27 = cal.date(byAdding: .day, value: 27, to: start)!
        let day28 = cal.date(byAdding: .day, value: 28, to: start)!

        XCTAssertTrue(RecalibrationEngine.isDue(lastCalibrationDate: nil, now: start, calendar: cal))
        XCTAssertFalse(RecalibrationEngine.isDue(lastCalibrationDate: start, now: day27, calendar: cal))
        XCTAssertTrue(RecalibrationEngine.isDue(lastCalibrationDate: start, now: day28, calendar: cal))
        XCTAssertEqual(RecalibrationEngine.intervalDays, 28)
    }
}
