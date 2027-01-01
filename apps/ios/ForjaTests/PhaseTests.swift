import XCTest
@testable import Forja

final class PhaseTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Santiago")!
        return c
    }

    /// Jueves 1 de enero de 2026, al mediodía.
    private func startDate() -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: 12))!
    }

    private func date(daysAfterStart days: Int) -> Date {
        calendar.date(byAdding: .day, value: days, to: startDate())!
    }

    private func phase(week w: Int) -> PhaseInfo {
        PlanEngine.phase(on: date(daysAfterStart: w * 7), startDate: startDate(), calendar: calendar)
    }

    func testWeeksInCountsCompletedWeeks() {
        XCTAssertEqual(PlanEngine.weeksIn(on: startDate(), startDate: startDate(), calendar: calendar), 0)
        XCTAssertEqual(PlanEngine.weeksIn(on: date(daysAfterStart: 6), startDate: startDate(), calendar: calendar), 0)
        XCTAssertEqual(PlanEngine.weeksIn(on: date(daysAfterStart: 7), startDate: startDate(), calendar: calendar), 1)
        XCTAssertEqual(PlanEngine.weeksIn(on: date(daysAfterStart: 13), startDate: startDate(), calendar: calendar), 1)
        XCTAssertEqual(PlanEngine.weeksIn(on: date(daysAfterStart: 14), startDate: startDate(), calendar: calendar), 2)
        XCTAssertEqual(PlanEngine.weeksIn(on: date(daysAfterStart: 56), startDate: startDate(), calendar: calendar), 8)
        // Antes de empezar no hay semanas negativas.
        XCTAssertEqual(PlanEngine.weeksIn(on: date(daysAfterStart: -10), startDate: startDate(), calendar: calendar), 0)
    }

    func testPhase1Weeks1To8() {
        for w in 0..<8 {
            let info = phase(week: w)
            XCTAssertEqual(info.phase, 1)
            XCTAssertFalse(info.isDeload)
            XCTAssertEqual(info.weekInPhase, w + 1)
            XCTAssertEqual(info.totalWeek, w + 1)
            XCTAssertEqual(info.label, "Fase 1 · Base · semana \(w + 1) de 8")
        }
    }

    func testWeek9IsDeloadOfPhase1() {
        let info = phase(week: 8)
        XCTAssertEqual(info.phase, 1)
        XCTAssertTrue(info.isDeload)
        XCTAssertNil(info.weekInPhase)
        XCTAssertEqual(info.totalWeek, 9)
        XCTAssertEqual(info.label, "Semana de descarga: mitad de series, misma técnica. Tu cuerpo se recupera y vuelve más fuerte.")
    }

    func testPhase2Weeks10To17() {
        for k in 1...8 {
            let info = phase(week: 8 + k)
            XCTAssertEqual(info.phase, 2)
            XCTAssertFalse(info.isDeload)
            XCTAssertEqual(info.weekInPhase, k)
            XCTAssertEqual(info.totalWeek, 9 + k)
            XCTAssertEqual(info.label, "Fase 2 · Intensidad · semana \(k) de 8")
        }
    }

    func testWeek18IsDeloadOfPhase2() {
        let info = phase(week: 17)
        XCTAssertEqual(info.phase, 2)
        XCTAssertTrue(info.isDeload)
        XCTAssertNil(info.weekInPhase)
        XCTAssertEqual(info.totalWeek, 18)
        XCTAssertEqual(info.label, "Semana de descarga: mitad de series, misma técnica. Tu cuerpo se recupera y vuelve más fuerte.")
    }

    func testCycleRepeatsInPhase2AfterWeek18() {
        let w18 = phase(week: 18)
        XCTAssertEqual(w18.phase, 2)
        XCTAssertFalse(w18.isDeload)
        XCTAssertEqual(w18.weekInPhase, 1)
        XCTAssertEqual(w18.totalWeek, 19)

        let w25 = phase(week: 25)
        XCTAssertEqual(w25.phase, 2)
        XCTAssertEqual(w25.weekInPhase, 8)

        let w26 = phase(week: 26)
        XCTAssertEqual(w26.phase, 2)
        XCTAssertTrue(w26.isDeload)
        XCTAssertEqual(w26.totalWeek, 27)

        let w27 = phase(week: 27)
        XCTAssertEqual(w27.phase, 2)
        XCTAssertEqual(w27.weekInPhase, 1)
        XCTAssertEqual(w27.totalWeek, 28)
    }

    func testTrainDaysMondayTuesdayThursdayFriday() {
        // Semana del lunes 5 de enero de 2026.
        let monday = calendar.date(from: DateComponents(year: 2026, month: 1, day: 5, hour: 12))!
        let expected: [SessionType?] = [.upperA, .lowerA, nil, .upperB, .lowerB, nil, nil]
        for offset in 0..<7 {
            let day = calendar.date(byAdding: .day, value: offset, to: monday)!
            XCTAssertEqual(PlanEngine.sessionType(for: day, calendar: calendar), expected[offset], "día +\(offset)")
        }
    }

    func testSessionExerciseIDsMatchPWA() {
        XCTAssertEqual(PlanEngine.sessionExerciseIDs[.upperA], ["inc_pu", "row1", "press", "lat", "curl", "skull", "deadbug"])
        XCTAssertEqual(PlanEngine.sessionExerciseIDs[.lowerA], ["boxsq", "rdl", "thrust", "calf", "sideplank"])
        XCTAssertEqual(PlanEngine.sessionExerciseIDs[.upperB], ["floor", "csrow", "ohp", "pullover", "rear", "hammer", "dpu"])
        XCTAssertEqual(PlanEngine.sessionExerciseIDs[.lowerB], ["split", "bridge1", "slrdl", "wallsit", "birddog", "mcurl"])
        XCTAssertEqual(PlanEngine.sessionExerciseIDs[.minimal], ["pu_min", "goblet_min", "row_min", "bridge_min"])
    }

    func testPhase2Substitutions() {
        XCTAssertEqual(PlanEngine.phase2Map, [
            "boxsq": "boxsq2", "thrust": "thrust1", "press": "press2", "ohp": "ohp1",
            "csrow": "csrow2", "rdl": "rdl2", "split": "split2"
        ])
        let phase2 = phase(week: 9)
        XCTAssertEqual(PlanEngine.sessionExercises(.upperA, phase: phase2).map(\.id),
                       ["inc_pu", "row1", "press2", "lat", "curl", "skull", "deadbug"])
        XCTAssertEqual(PlanEngine.sessionExercises(.lowerA, phase: phase2).map(\.id),
                       ["boxsq2", "rdl2", "thrust1", "calf", "sideplank"])
        XCTAssertEqual(PlanEngine.sessionExercises(.upperB, phase: phase2).map(\.id),
                       ["floor", "csrow2", "ohp1", "pullover", "rear", "hammer", "dpu"])
        XCTAssertEqual(PlanEngine.sessionExercises(.lowerB, phase: phase2).map(\.id),
                       ["split2", "bridge1", "slrdl", "wallsit", "birddog", "mcurl"])
    }

    func testPhase1KeepsOriginalExercises() {
        let phase1 = phase(week: 3)
        XCTAssertEqual(PlanEngine.sessionExercises(.upperA, phase: phase1).map(\.id),
                       ["inc_pu", "row1", "press", "lat", "curl", "skull", "deadbug"])
        XCTAssertEqual(PlanEngine.sessionExercises(.lowerA, phase: phase1).map(\.id),
                       ["boxsq", "rdl", "thrust", "calf", "sideplank"])
    }

    func testMinimalVersionNeverChangesWithPhase() {
        let phase1 = phase(week: 0)
        let phase2 = phase(week: 9)
        let expected = ["pu_min", "goblet_min", "row_min", "bridge_min"]
        XCTAssertEqual(PlanEngine.sessionExercises(.minimal, phase: phase1).map(\.id), expected)
        XCTAssertEqual(PlanEngine.sessionExercises(.minimal, phase: phase2).map(\.id), expected)
    }

    func testDeloadUsesHalfSetsRoundedUp() {
        let deload1 = phase(week: 8)   // descarga con variantes de fase 1
        XCTAssertEqual(PlanEngine.sessionExercises(.lowerA, phase: deload1).map(\.id),
                       ["boxsq", "rdl", "thrust", "calf", "sideplank"])

        let lowerA = PlanEngine.sessionExercises(.lowerA, phase: deload1)
        let planned = lowerA.map { PlanEngine.plannedSets(for: $0, phase: deload1) }
        // boxsq 3->2, rdl 3->2, thrust 3->2, calf 3->2, sideplank 2->1
        XCTAssertEqual(planned, [2, 2, 2, 2, 1])

        let upperA = PlanEngine.sessionExercises(.upperA, phase: deload1)
        let plannedUpper = upperA.map { PlanEngine.plannedSets(for: $0, phase: deload1) }
        // inc_pu 3, row1 3, press 3, lat 3, curl 3, skull 3, deadbug 2 -> 2,2,2,2,2,2,1
        XCTAssertEqual(plannedUpper, [2, 2, 2, 2, 2, 2, 1])

        let deload2 = phase(week: 17)  // descarga con variantes de fase 2
        XCTAssertEqual(PlanEngine.sessionExercises(.lowerA, phase: deload2).map(\.id),
                       ["boxsq2", "rdl2", "thrust1", "calf", "sideplank"])
        let pull = ExerciseCatalog.require("pullover") // 2 series -> 1 en descarga
        XCTAssertEqual(PlanEngine.plannedSets(for: pull, phase: deload2), 1)
        let wall = ExerciseCatalog.require("wallsit") // 3 -> 2
        XCTAssertEqual(PlanEngine.plannedSets(for: wall, phase: deload2), 2)
    }

    func testNormalPhaseKeepsFullSets() {
        let phase1 = phase(week: 0)
        let phase2 = phase(week: 9)
        let press = ExerciseCatalog.require("press")
        let press2 = ExerciseCatalog.require("press2")
        XCTAssertEqual(PlanEngine.plannedSets(for: press, phase: phase1), 3)
        XCTAssertEqual(PlanEngine.plannedSets(for: press2, phase: phase2), 3)
        let deadbug = ExerciseCatalog.require("deadbug")
        XCTAssertEqual(PlanEngine.plannedSets(for: deadbug, phase: phase1), 2)
    }

    func testDayKeyFormatAndRoundTrip() {
        let day = calendar.date(from: DateComponents(year: 2026, month: 3, day: 7, hour: 23, minute: 59))!
        let key = DayKey.string(from: day, calendar: calendar)
        XCTAssertEqual(key, "2026-03-07")
        let parsed = DayKey.date(from: key, calendar: calendar)
        XCTAssertNotNil(parsed)
        XCTAssertEqual(DayKey.string(from: parsed!, calendar: calendar), key)
        XCTAssertNil(DayKey.date(from: "no-es-fecha", calendar: calendar))
    }
}
