import XCTest
@testable import Forja

final class DumbbellAssemblyTests: XCTestCase {
    private let pairWeights: [Double] = [
        1.5, 2.75, 3.5, 4, 4.75, 5.25, 5.5, 6, 6.5, 6.75, 7.25, 7.5, 7.75, 8, 8.5, 8.75,
        9, 9.25, 9.75, 10, 10.25, 10.5, 11, 11.25, 11.75, 12.25, 12.5, 13, 13.75, 14.25,
        15, 16.25
    ]

    private let singleWeights: [Double] = [
        1.5, 2.75, 3.5, 4, 4.75, 5.25, 5.5, 6, 6.5, 6.75, 7.25, 7.5, 7.75, 8, 8.5, 8.75,
        9, 9.25, 9.5, 9.75, 10, 10.25, 10.5, 10.75, 11, 11.25, 11.5, 11.75, 12, 12.25,
        12.5, 12.75, 13, 13.25, 13.5, 13.75, 14, 14.25, 14.5, 14.75, 15, 15.25, 15.5,
        15.75, 16, 16.25, 16.5, 16.75, 17, 17.25, 17.5, 17.75, 18, 18.25, 18.5, 18.75,
        19, 19.5
    ]

    private func assertWeights(_ actual: [Double], _ expected: [Double], file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(actual.count, expected.count, "cantidad de cargas", file: file, line: line)
        for (a, e) in zip(actual, expected) {
            XCTAssertEqual(a, e, accuracy: 0.0001, file: file, line: line)
        }
    }

    func testPairInventoryHas32Weights() {
        assertWeights(DumbbellAssembly.availableWeights(for: .pair), pairWeights)
        XCTAssertEqual(DumbbellAssembly.maxWeight(for: .pair), 16.25, accuracy: 0.0001)
    }

    func testSingleInventoryHas58Weights() {
        assertWeights(DumbbellAssembly.availableWeights(for: .single), singleWeights)
        XCTAssertEqual(DumbbellAssembly.maxWeight(for: .single), 19.5, accuracy: 0.0001)
    }

    func testNoneKindHasNoAssembly() {
        XCTAssertTrue(DumbbellAssembly.availableWeights(for: .none).isEmpty)
        XCTAssertEqual(DumbbellAssembly.maxWeight(for: .none), 0)
        XCTAssertFalse(DumbbellAssembly.isAchievable(5, kind: .none))
        XCTAssertEqual(DumbbellAssembly.round(7.3, kind: .none), 7.3, accuracy: 0.0001)
        XCTAssertNil(DumbbellAssembly.nextWeight(after: 7, kind: .none))
    }

    func testConstantsMatchUserEquipment() {
        XCTAssertEqual(DumbbellAssembly.handleWeight, 1.5, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.maxPlatesPerHandle, 8)
        XCTAssertEqual(DumbbellAssembly.plate25Count, 4)
        XCTAssertEqual(DumbbellAssembly.plate2Count, 6)
        XCTAssertEqual(DumbbellAssembly.plate125Count, 6)
        XCTAssertEqual(DumbbellAssembly.increment, 1.25, accuracy: 0.0001)
    }

    func testRoundPairToNearestAndTieGoesLower() {
        XCTAssertEqual(DumbbellAssembly.round(7, kind: .pair), 6.75, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.round(8.25, kind: .pair), 8, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.round(10.1, kind: .pair), 10, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.round(8.3, kind: .pair), 8.5, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.round(12.375, kind: .pair), 12.25, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.round(0, kind: .pair), 1.5, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.round(100, kind: .pair), 16.25, accuracy: 0.0001)
        // Empate exacto entre 4,75 y 5,25: gana la menor.
        XCTAssertEqual(DumbbellAssembly.round(5.0, kind: .pair), 4.75, accuracy: 0.0001)
    }

    func testRoundSingleToNearestAndTieGoesLower() {
        XCTAssertEqual(DumbbellAssembly.round(9, kind: .single), 9, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.round(12, kind: .single), 12, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.round(9.3, kind: .single), 9.25, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.round(16.2, kind: .single), 16.25, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.round(18, kind: .single), 18, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.round(25, kind: .single), 19.5, accuracy: 0.0001)
        XCTAssertEqual(DumbbellAssembly.round(5.0, kind: .single), 4.75, accuracy: 0.0001)
    }

    func testCompositionRespectsInventoryAndPlateLimit() {
        let pair9 = DumbbellAssembly.composition(for: 9, kind: .pair)
        XCTAssertEqual(pair9?.plates25, 2)
        XCTAssertEqual(pair9?.plates2, 0)
        XCTAssertEqual(pair9?.plates125, 2)
        XCTAssertEqual(pair9?.totalPlates, 4)
        XCTAssertEqual(pair9?.breakdown, "mango 1,5 + 2×2,5 + 2×1,25")

        let pairMax = DumbbellAssembly.composition(for: 16.25, kind: .pair)
        XCTAssertEqual(pairMax?.plates25, 2)
        XCTAssertEqual(pairMax?.plates2, 3)
        XCTAssertEqual(pairMax?.plates125, 3)
        XCTAssertEqual(pairMax?.totalPlates, 8)

        let single9 = DumbbellAssembly.composition(for: 9, kind: .single)
        XCTAssertEqual(single9?.plates25, 3)
        XCTAssertEqual(single9?.plates2, 0)
        XCTAssertEqual(single9?.plates125, 0)

        let single1625 = DumbbellAssembly.composition(for: 16.25, kind: .single)
        XCTAssertEqual(single1625?.plates25, 3)
        XCTAssertEqual(single1625?.plates2, 3)
        XCTAssertEqual(single1625?.plates125, 1)
        XCTAssertEqual(single1625?.totalPlates, 7)

        let singleMax = DumbbellAssembly.composition(for: 19.5, kind: .single)
        XCTAssertEqual(singleMax?.plates25, 4)
        XCTAssertEqual(singleMax?.plates2, 4)
        XCTAssertEqual(singleMax?.plates125, 0)
        XCTAssertEqual(singleMax?.totalPlates, 8)

        let empty = DumbbellAssembly.composition(for: 1.5, kind: .pair)
        XCTAssertEqual(empty?.totalPlates, 0)
        XCTAssertEqual(empty?.breakdown, "mango 1,5")
    }

    func testAchievability() {
        XCTAssertTrue(DumbbellAssembly.isAchievable(9, kind: .pair))
        XCTAssertFalse(DumbbellAssembly.isAchievable(9.5, kind: .pair))
        XCTAssertTrue(DumbbellAssembly.isAchievable(9.5, kind: .single))
        XCTAssertFalse(DumbbellAssembly.isAchievable(19.25, kind: .single))
        XCTAssertFalse(DumbbellAssembly.isAchievable(20, kind: .single))
    }

    func testNextWeightRoundsUpToNextAssemblyAndStopsAtCap() {
        XCTAssertEqual(DumbbellAssembly.nextWeight(after: 7, kind: .pair), 8)
        XCTAssertEqual(DumbbellAssembly.nextWeight(after: 5.25, kind: .pair), 6.5)
        XCTAssertEqual(DumbbellAssembly.nextWeight(after: 8, kind: .pair), 9.25)
        XCTAssertEqual(DumbbellAssembly.nextWeight(after: 10.5, kind: .pair), 11.75)
        XCTAssertEqual(DumbbellAssembly.nextWeight(after: 12.5, kind: .pair), 13.75)
        XCTAssertEqual(DumbbellAssembly.nextWeight(after: 14.25, kind: .pair), 15)
        XCTAssertEqual(DumbbellAssembly.nextWeight(after: 15, kind: .pair), 16.25)
        XCTAssertNil(DumbbellAssembly.nextWeight(after: 16.25, kind: .pair))

        XCTAssertEqual(DumbbellAssembly.nextWeight(after: 9, kind: .single), 10.25)
        XCTAssertEqual(DumbbellAssembly.nextWeight(after: 19, kind: .single), 19.5)
        XCTAssertNil(DumbbellAssembly.nextWeight(after: 19.5, kind: .single))
    }
}
