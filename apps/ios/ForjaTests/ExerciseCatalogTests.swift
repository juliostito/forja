import XCTest
@testable import Forja

final class ExerciseCatalogTests: XCTestCase {
    private let pwaIDs = [
        "inc_pu", "row1", "press", "lat", "curl", "skull", "deadbug", "floor", "csrow",
        "ohp", "pullover", "rear", "hammer", "dpu", "boxsq", "rdl", "thrust", "calf",
        "sideplank", "split", "bridge1", "slrdl", "wallsit", "birddog", "mcurl",
        "goblet_min", "pu_min", "row_min", "bridge_min", "boxsq2", "thrust1", "press2",
        "ohp1", "csrow2", "rdl2", "split2"
    ]

    func testCatalogContainsEveryPWAExerciseExactlyOnce() {
        let ids = ExerciseCatalog.all.map(\.id)
        XCTAssertEqual(ids.count, 36)
        XCTAssertEqual(Set(ids).count, 36)
        XCTAssertEqual(Set(ids), Set(pwaIDs))
        for id in pwaIDs {
            XCTAssertNotNil(ExerciseCatalog.exercise(id), "falta \(id)")
        }
    }

    func testEveryExerciseHasCompleteDisplayData() {
        for exercise in ExerciseCatalog.all {
            XCTAssertGreaterThan(exercise.sets, 0, exercise.id)
            XCTAssertGreaterThanOrEqual(exercise.repHigh, exercise.repLow, exercise.id)
            XCTAssertGreaterThan(exercise.repLow, 0, exercise.id)
            XCTAssertFalse(exercise.name.isEmpty, exercise.id)
            XCTAssertFalse(exercise.cue.isEmpty, exercise.id)
            XCTAssertFalse(exercise.lumbarAlert.isEmpty, exercise.id)
            XCTAssertFalse(exercise.alternative.isEmpty, exercise.id)
            XCTAssertNotEqual(exercise.alternative, exercise.name, exercise.id)
            switch exercise.unit {
            case .kg:
                XCTAssertNotNil(exercise.startWeight, "\(exercise.id) debe tener carga inicial")
                XCTAssertNotEqual(exercise.dumbbellKind, .none, "\(exercise.id) usa mancuernas")
                if let start = exercise.startWeight {
                    XCTAssertTrue(DumbbellAssembly.isAchievable(start, kind: exercise.dumbbellKind),
                                  "\(exercise.id): \(start) no se puede armar")
                }
            case .bodyweight, .seconds:
                XCTAssertNil(exercise.startWeight, "\(exercise.id) no lleva carga")
                XCTAssertEqual(exercise.dumbbellKind, .none, "\(exercise.id) no usa mancuernas")
            }
        }
    }

    func testVideoTableRangesAndThreeSets() {
        let table: [(String, Int, Int, Int)] = [
            ("inc_pu", 3, 8, 15),   // flexiones (variante de press de pecho)
            ("press", 3, 8, 15),    // press de pecho en banca
            ("floor", 3, 8, 15),    // press en el suelo
            ("csrow", 3, 10, 15),   // dato de la PWA por indicación expresa
            ("ohp", 3, 8, 15),      // press de hombros
            ("curl", 3, 12, 20),    // curl de bíceps
            ("skull", 3, 15, 20),   // extensión de tríceps tumbado
            ("rear", 3, 15, 20),    // pájaro
            ("lat", 3, 15, 20),     // elevación lateral
            ("boxsq", 3, 8, 15),    // sentadilla goblet
            ("rdl", 3, 8, 15),      // peso muerto rumano
            ("calf", 3, 15, 25)     // elevación de talones en escalón
        ]
        for (id, sets, low, high) in table {
            let e = ExerciseCatalog.require(id)
            XCTAssertEqual(e.sets, sets, id)
            XCTAssertEqual(e.repLow, low, id)
            XCTAssertEqual(e.repHigh, high, id)
        }
    }

    func testPWAStartingWeightsRoundedToAvailableAssembly() {
        XCTAssertEqual(ExerciseCatalog.require("row1").startWeight ?? 0, 6.75, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("press").startWeight ?? 0, 6.75, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("lat").startWeight ?? 0, 1.5, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("curl").startWeight ?? 0, 4.75, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("skull").startWeight ?? 0, 4, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("floor").startWeight ?? 0, 8, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("csrow").startWeight ?? 0, 6.75, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("ohp").startWeight ?? 0, 4.75, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("pullover").startWeight ?? 0, 6, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("rear").startWeight ?? 0, 1.5, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("hammer").startWeight ?? 0, 6, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("boxsq").startWeight ?? 0, 9, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("rdl").startWeight ?? 0, 8, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("thrust").startWeight ?? 0, 9, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("split").startWeight ?? 0, 4, accuracy: 0.0001)
        XCTAssertEqual(ExerciseCatalog.require("slrdl").startWeight ?? 0, 6, accuracy: 0.0001)
    }

    func testDumbbellKindMatchesHandsNeeded() {
        let singleIDs: Set<String> = ["boxsq", "boxsq2", "thrust", "thrust1", "pullover", "skull", "goblet_min"]
        for exercise in ExerciseCatalog.all where exercise.unit == .kg {
            let expected: Exercise.DumbbellKind = singleIDs.contains(exercise.id) ? .single : .pair
            XCTAssertEqual(exercise.dumbbellKind, expected, exercise.id)
        }
        XCTAssertEqual(ExerciseCatalog.require("inc_pu").unit, .bodyweight)
        XCTAssertEqual(ExerciseCatalog.require("calf").unit, .bodyweight)
        XCTAssertEqual(ExerciseCatalog.require("sideplank").unit, .seconds)
        XCTAssertEqual(ExerciseCatalog.require("wallsit").unit, .seconds)
    }

    func testUnilateralFlagsFromPWA() {
        let unilateral: Set<String> = ["row1", "deadbug", "sideplank", "split", "bridge1", "slrdl", "birddog", "thrust1", "ohp1", "split2"]
        for exercise in ExerciseCatalog.all {
            XCTAssertEqual(exercise.isUnilateral, unilateral.contains(exercise.id), exercise.id)
        }
    }

    func testTemposAndDisplayHelpers() {
        let press = ExerciseCatalog.require("press")
        XCTAssertEqual(press.tempo, "3-1-1")
        XCTAssertEqual(press.tempoDisplay, "3-1-1")
        XCTAssertEqual(press.targetSummary, "3 × 8–15 · tempo 3-1-1")
        XCTAssertEqual(press.loadLabel, "~6,75 kg")

        let curl = ExerciseCatalog.require("curl")
        XCTAssertNil(curl.tempo)
        XCTAssertEqual(curl.tempoDisplay, "Controlado")
        XCTAssertEqual(curl.targetSummary, "3 × 12–20")

        let pushup = ExerciseCatalog.require("inc_pu")
        XCTAssertEqual(pushup.targetSummary, "3 × 8–15")
        XCTAssertEqual(pushup.loadLabel, "cuerpo")

        let plank = ExerciseCatalog.require("sideplank")
        XCTAssertEqual(plank.targetSummary, "2 × 20–30 s /lado")
        XCTAssertEqual(plank.loadLabel, "tiempo")

        XCTAssertEqual(ExerciseCatalog.require("boxsq").targetSummary, "3 × 8–15 · tempo 3-1-1")
        XCTAssertEqual(ExerciseCatalog.require("rdl").targetSummary, "3 × 8–15")
    }

    func testKilogramFormattingUsesSpanishComma() {
        XCTAssertEqual(Exercise.formatKg(6.75), "6,75")
        XCTAssertEqual(Exercise.formatKg(8), "8")
        XCTAssertEqual(Exercise.formatKg(16.25), "16,25")
        XCTAssertEqual(Exercise.formatKg(6.5), "6,5")
        XCTAssertEqual(Exercise.formatKg(19.5), "19,5")
        XCTAssertEqual(Exercise.formatKg(1.5), "1,5")
        XCTAssertEqual(Exercise.formatKg(10), "10")
    }

    func testEveryPhaseMappingTargetExistsInCatalog() {
        for (_, mapped) in PlanEngine.phase2Map {
            XCTAssertNotNil(ExerciseCatalog.exercise(mapped), "falta variante \(mapped)")
        }
        for (type, ids) in PlanEngine.sessionExerciseIDs {
            for id in ids {
                XCTAssertNotNil(ExerciseCatalog.exercise(id), "\(type.rawValue): falta \(id)")
            }
        }
    }

    func testSessionMetadata() {
        XCTAssertEqual(SessionType.upperA.name, "Upper A")
        XCTAssertEqual(SessionType.lowerA.name, "Lower A")
        XCTAssertEqual(SessionType.upperB.name, "Upper B")
        XCTAssertEqual(SessionType.lowerB.name, "Lower B")
        XCTAssertEqual(SessionType.minimal.name, "Versión mínima")
        XCTAssertEqual(SessionType.minimal.minutes, 15)
        XCTAssertEqual(SessionType.upperA.minutes, 45)
        XCTAssertEqual(SessionType.upperA.rawValue, "UA")
        XCTAssertEqual(SessionType.minimal.rawValue, "MIN")
        XCTAssertEqual(SessionType.allCases.count, 5)
    }
}
