import XCTest
@testable import Forja

final class ProgressionEngineTests: XCTestCase {
    private let day = "2026-01-05"

    private func entry(_ exerciseID: String, index: Int, weight: Double, reps: Int, technique: Bool = true) -> SetEntry {
        SetEntry(
            dayKey: day,
            exerciseID: exerciseID,
            setIndex: index,
            weight: weight,
            reps: reps,
            rpe: 9,
            lumbarPain: 0,
            techniqueGood: technique,
            createdAt: Date(timeIntervalSince1970: 0)
        )
    }

    func testAllSetsAtTopWithGoodTechniqueIncreaseBy1_25Rounded() {
        let press = ExerciseCatalog.require("press") // par, 3×8–15
        let sets = [
            entry("press", index: 0, weight: 9, reps: 15),
            entry("press", index: 1, weight: 9, reps: 15),
            entry("press", index: 2, weight: 9, reps: 15)
        ]
        let result = ProgressionEngine.evaluate(exercise: press, sets: sets, plannedSets: 3)
        XCTAssertEqual(result.status, .increase(10.25))
        XCTAssertEqual(result.completedSets, 3)
        XCTAssertEqual(result.plannedSets, 3)
    }

    func testIncreaseRoundsToAssemblyTieGoesLower() {
        let press = ExerciseCatalog.require("press")
        // 7 + 1,25 = 8,25 -> empate 8 / 8,5 -> 8.
        let sets = (0..<3).map { entry("press", index: $0, weight: 7, reps: 15) }
        XCTAssertEqual(ProgressionEngine.evaluate(exercise: press, sets: sets, plannedSets: 3).status, .increase(8))
    }

    func testOneRepBelowTopHolds() {
        let press = ExerciseCatalog.require("press")
        let sets = [
            entry("press", index: 0, weight: 9, reps: 15),
            entry("press", index: 1, weight: 9, reps: 14),
            entry("press", index: 2, weight: 9, reps: 15)
        ]
        XCTAssertEqual(ProgressionEngine.evaluate(exercise: press, sets: sets, plannedSets: 3).status, .hold)
    }

    func testBadTechniqueHolds() {
        let press = ExerciseCatalog.require("press")
        let sets = [
            entry("press", index: 0, weight: 9, reps: 15),
            entry("press", index: 1, weight: 9, reps: 15, technique: false),
            entry("press", index: 2, weight: 9, reps: 15)
        ]
        XCTAssertEqual(ProgressionEngine.evaluate(exercise: press, sets: sets, plannedSets: 3).status, .hold)
    }

    func testMissingSetHolds() {
        let press = ExerciseCatalog.require("press")
        let sets = [
            entry("press", index: 0, weight: 9, reps: 15),
            entry("press", index: 1, weight: 9, reps: 15)
        ]
        let result = ProgressionEngine.evaluate(exercise: press, sets: sets, plannedSets: 3)
        XCTAssertEqual(result.status, .hold)
        XCTAssertEqual(result.completedSets, 2)
    }

    func testDeloadPlannedSetsOnlyNeedsHalfOfSets() {
        let press = ExerciseCatalog.require("press")
        let sets = [
            entry("press", index: 0, weight: 9, reps: 15),
            entry("press", index: 1, weight: 9, reps: 15)
        ]
        let result = ProgressionEngine.evaluate(exercise: press, sets: sets, plannedSets: 2)
        XCTAssertEqual(result.status, .increase(10.25))
    }

    func testSetsFromOtherExerciseAreIgnored() {
        let press = ExerciseCatalog.require("press")
        let sets = [
            entry("curl", index: 0, weight: 9, reps: 15),
            entry("curl", index: 1, weight: 9, reps: 15),
            entry("curl", index: 2, weight: 9, reps: 15)
        ]
        XCTAssertEqual(ProgressionEngine.evaluate(exercise: press, sets: sets, plannedSets: 3).status, .hold)
    }

    func testPairCapDoesNotInventLoad() {
        let press = ExerciseCatalog.require("press")
        let sets = (0..<3).map { entry("press", index: $0, weight: 16.25, reps: 15) }
        let result = ProgressionEngine.evaluate(exercise: press, sets: sets, plannedSets: 3)
        XCTAssertEqual(result.status, .atCap)
        XCTAssertTrue(result.message.contains("16,25 kg"))
    }

    func testSingleCapAndSingleNextLoad() {
        let boxsq = ExerciseCatalog.require("boxsq")
        let atCap = (0..<3).map { entry("boxsq", index: $0, weight: 19.5, reps: 15) }
        XCTAssertEqual(ProgressionEngine.evaluate(exercise: boxsq, sets: atCap, plannedSets: 3).status, .atCap)

        // Una mancuerna en 19 kg: 19 + 1,25 = 20,25 -> 19,5 (tope).
        let nearCap = (0..<3).map { entry("boxsq", index: $0, weight: 19, reps: 15) }
        XCTAssertEqual(ProgressionEngine.evaluate(exercise: boxsq, sets: nearCap, plannedSets: 3).status, .increase(19.5))
    }

    func testBodyweightAtTopMovesToHarderVariation() {
        let pushup = ExerciseCatalog.require("inc_pu")
        let sets = (0..<3).map { entry("inc_pu", index: $0, weight: 0, reps: 15) }
        let result = ProgressionEngine.evaluate(exercise: pushup, sets: sets, plannedSets: 3)
        XCTAssertEqual(result.status, .notWeighted)
        XCTAssertTrue(result.message.contains("variante"))
    }

    func testBodyweightBelowTopHolds() {
        let pushup = ExerciseCatalog.require("inc_pu")
        let sets = (0..<3).map { entry("inc_pu", index: $0, weight: 0, reps: 14) }
        XCTAssertEqual(ProgressionEngine.evaluate(exercise: pushup, sets: sets, plannedSets: 3).status, .hold)
    }

    func testWeightZeroWithTopRepsHoldsInsteadOfIncreasing() {
        let press = ExerciseCatalog.require("press")
        let sets = (0..<3).map { entry("press", index: $0, weight: 0, reps: 15) }
        XCTAssertEqual(ProgressionEngine.evaluate(exercise: press, sets: sets, plannedSets: 3).status, .hold)
    }

    func testZeroPlannedSetsNeverIncreases() {
        let press = ExerciseCatalog.require("press")
        let sets = (0..<3).map { entry("press", index: $0, weight: 9, reps: 15) }
        XCTAssertEqual(ProgressionEngine.evaluate(exercise: press, sets: sets, plannedSets: 0).status, .hold)
    }

    func testIsometricExerciseUsesSecondsAsReps() {
        let plank = ExerciseCatalog.require("sideplank") // 2×20–30 s
        let sets = [
            entry("sideplank", index: 0, weight: 0, reps: 30),
            entry("sideplank", index: 1, weight: 0, reps: 30)
        ]
        XCTAssertEqual(ProgressionEngine.evaluate(exercise: plank, sets: sets, plannedSets: 2).status, .notWeighted)
        XCTAssertEqual(ProgressionEngine.evaluate(exercise: plank, sets: Array(sets.prefix(1)), plannedSets: 2).status, .hold)
    }
}
