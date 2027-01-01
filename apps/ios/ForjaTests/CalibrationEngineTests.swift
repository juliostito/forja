import XCTest
@testable import Forja

final class CalibrationEngineTests: XCTestCase {
    func testEpleyFormula() {
        XCTAssertEqual(CalibrationEngine.estimateOneRM(weight: 10, reps: 10) ?? 0, 13.333333, accuracy: 0.0001)
        XCTAssertEqual(CalibrationEngine.estimateOneRM(weight: 8, reps: 12) ?? 0, 11.2, accuracy: 0.0001)
        XCTAssertEqual(CalibrationEngine.estimateOneRM(weight: 12, reps: 8) ?? 0, 15.2, accuracy: 0.0001)
        XCTAssertEqual(CalibrationEngine.estimateOneRM(weight: 5, reps: 15) ?? 0, 7.5, accuracy: 0.0001)
        XCTAssertEqual(CalibrationEngine.estimateOneRM(weight: 12, reps: 1) ?? 0, 12.4, accuracy: 0.0001)
    }

    func testEpleyRejectsInvalidInput() {
        XCTAssertNil(CalibrationEngine.estimateOneRM(weight: 10, reps: 0))
        XCTAssertNil(CalibrationEngine.estimateOneRM(weight: 0, reps: 10))
        XCTAssertNil(CalibrationEngine.estimateOneRM(weight: -5, reps: 10))
        XCTAssertNil(CalibrationEngine.estimateOneRM(weight: .nan, reps: 10))
        XCTAssertNil(CalibrationEngine.estimateOneRM(weight: .infinity, reps: 10))
    }

    func testSuggestForPressInVideoRange8to15() {
        let press = ExerciseCatalog.require("press") // par, 8–15, objetivo 15
        let r1 = CalibrationEngine.suggest(for: press, testWeight: 10, reps: 10)
        XCTAssertEqual(r1?.estimatedOneRM ?? 0, 13.333333, accuracy: 0.0001)
        XCTAssertEqual(r1?.rawSuggestedLoad ?? 0, 8.888888, accuracy: 0.0001)
        XCTAssertEqual(r1?.suggestedLoad ?? 0, 9, accuracy: 0.0001)
        XCTAssertEqual(r1?.targetReps, 15)
        XCTAssertEqual(r1?.kind, .pair)

        let r2 = CalibrationEngine.suggest(for: press, testWeight: 8, reps: 12)
        XCTAssertEqual(r2?.estimatedOneRM ?? 0, 11.2, accuracy: 0.0001)
        XCTAssertEqual(r2?.rawSuggestedLoad ?? 0, 7.466666, accuracy: 0.0001)
        XCTAssertEqual(r2?.suggestedLoad ?? 0, 7.5, accuracy: 0.0001)

        let r3 = CalibrationEngine.suggest(for: press, testWeight: 12, reps: 8)
        XCTAssertEqual(r3?.estimatedOneRM ?? 0, 15.2, accuracy: 0.0001)
        XCTAssertEqual(r3?.rawSuggestedLoad ?? 0, 10.133333, accuracy: 0.0001)
        XCTAssertEqual(r3?.suggestedLoad ?? 0, 10.25, accuracy: 0.0001)

        // 7,5 / 1,5 = 5,0 exacto: empate entre 4,75 y 5,25, gana la menor.
        let r4 = CalibrationEngine.suggest(for: press, testWeight: 5, reps: 15)
        XCTAssertEqual(r4?.rawSuggestedLoad ?? 0, 5.0, accuracy: 0.0001)
        XCTAssertEqual(r4?.suggestedLoad ?? 0, 4.75, accuracy: 0.0001)
    }

    func testSuggestForSingleDumbbellExercise() {
        let boxsq = ExerciseCatalog.require("boxsq") // una mancuerna, 8–15
        let r1 = CalibrationEngine.suggest(for: boxsq, testWeight: 10, reps: 10)
        XCTAssertEqual(r1?.kind, .single)
        XCTAssertEqual(r1?.suggestedLoad ?? 0, 9, accuracy: 0.0001)

        let r2 = CalibrationEngine.suggest(for: boxsq, testWeight: 12, reps: 8)
        XCTAssertEqual(r2?.suggestedLoad ?? 0, 10.25, accuracy: 0.0001)

        let r3 = CalibrationEngine.suggest(for: boxsq, testWeight: 5, reps: 15)
        XCTAssertEqual(r3?.rawSuggestedLoad ?? 0, 5.0, accuracy: 0.0001)
        XCTAssertEqual(r3?.suggestedLoad ?? 0, 4.75, accuracy: 0.0001)

        let r4 = CalibrationEngine.suggest(for: boxsq, testWeight: 9, reps: 10)
        XCTAssertEqual(r4?.rawSuggestedLoad ?? 0, 8.0, accuracy: 0.0001)
        XCTAssertEqual(r4?.suggestedLoad ?? 0, 8.0, accuracy: 0.0001)
    }

    func testSuggestUsesRepHighOfTargetRange() {
        // curl: 3×12–20 -> objetivo 20 reps.
        let curl = ExerciseCatalog.require("curl")
        let r1 = CalibrationEngine.suggest(for: curl, testWeight: 7, reps: 15)
        // 1RM = 7 × 1,5 = 10,5; carga para 20 = 10,5 / (1 + 20/30) = 6,3 -> 6,5.
        XCTAssertEqual(r1?.targetReps, 20)
        XCTAssertEqual(r1?.estimatedOneRM ?? 0, 10.5, accuracy: 0.0001)
        XCTAssertEqual(r1?.rawSuggestedLoad ?? 0, 6.3, accuracy: 0.0001)
        XCTAssertEqual(r1?.suggestedLoad ?? 0, 6.5, accuracy: 0.0001)

        let r2 = CalibrationEngine.suggest(for: curl, testWeight: 6, reps: 20)
        // 1RM = 10; carga para 20 = 6,0 exacto -> 6,0.
        XCTAssertEqual(r2?.rawSuggestedLoad ?? 0, 6.0, accuracy: 0.0001)
        XCTAssertEqual(r2?.suggestedLoad ?? 0, 6.0, accuracy: 0.0001)

        // Variante de fase 2 rdl2: 3×8–12 -> objetivo 12 reps.
        let rdl2 = ExerciseCatalog.require("rdl2")
        let r3 = CalibrationEngine.suggest(for: rdl2, testWeight: 10, reps: 10)
        // 1RM = 13,3333; carga para 12 = 9,5238 -> 9,75 (par).
        XCTAssertEqual(r3?.targetReps, 12)
        XCTAssertEqual(r3?.rawSuggestedLoad ?? 0, 9.523809, accuracy: 0.0001)
        XCTAssertEqual(r3?.suggestedLoad ?? 0, 9.75, accuracy: 0.0001)
    }

    func testSuggestIgnoresNonWeightedExercises() {
        let plank = ExerciseCatalog.require("sideplank")
        let pushup = ExerciseCatalog.require("inc_pu")
        XCTAssertNil(CalibrationEngine.suggest(for: plank, testWeight: 10, reps: 10))
        XCTAssertNil(CalibrationEngine.suggest(for: pushup, testWeight: 10, reps: 10))
        XCTAssertNil(CalibrationEngine.suggest(for: ExerciseCatalog.require("ohp"), testWeight: 0, reps: 10))
        XCTAssertNil(CalibrationEngine.suggest(for: ExerciseCatalog.require("ohp"), testWeight: 10, reps: 0))
    }
}
