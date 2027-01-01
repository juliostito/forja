import XCTest
@testable import Forja

final class RepositoryTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Santiago")!
        return c
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    @MainActor
    private func makeStore(
        repository: InMemoryRepository? = nil,
        now: Date? = nil
    ) -> ForjaStore {
        let repo = repository ?? InMemoryRepository()
        let fixed = now ?? date(2026, 1, 5, hour: 8) // lunes 5 de enero de 2026
        return ForjaStore(repository: repo, calendar: calendar, now: { fixed })
    }

    @MainActor
    func testFreshStoreCreatesProfileWithTodayAsStartDate() throws {
        let repo = InMemoryRepository()
        let store = makeStore(repository: repo)
        XCTAssertEqual(store.todayKey, "2026-01-05")
        XCTAssertEqual(store.profile.startDate, calendar.startOfDay(for: date(2026, 1, 5, hour: 8)))
        XCTAssertEqual(store.profile.age, 30)
        XCTAssertEqual(store.profile.height, 173, accuracy: 0.0001)
        XCTAssertEqual(store.profile.startWeight, 104, accuracy: 0.0001)
        XCTAssertEqual(store.profile.trainTime, "07:00")
        XCTAssertNotNil(try repo.loadProfile())
        XCTAssertEqual(store.todaySessionType, .upperA)
        XCTAssertEqual(store.currentPhase.phase, 1)
        XCTAssertEqual(store.currentPhase.weekInPhase, 1)
        XCTAssertEqual(store.sessionsDone, 0)
    }

    @MainActor
    func testSaveSetPersistsAndReloads() throws {
        let repo = InMemoryRepository()
        let store = makeStore(repository: repo)
        let saved = store.saveSet(
            dayKey: store.todayKey,
            date: date(2026, 1, 5, hour: 8),
            sessionType: .upperA,
            exerciseID: "press",
            setIndex: 0,
            weight: 6.75,
            reps: 15,
            rpe: 8,
            lumbarPain: 1,
            techniqueGood: true
        )
        XCTAssertTrue(saved)
        XCTAssertTrue(store.isDone(dayKey: "2026-01-05"))
        XCTAssertEqual(store.sessionsDone, 1)

        let persisted = try repo.loadDays()
        XCTAssertEqual(persisted.count, 1)
        XCTAssertEqual(persisted.first?.dayKey, "2026-01-05")
        XCTAssertEqual(persisted.first?.sessionType, .upperA)
        XCTAssertEqual(persisted.first?.sets.count, 1)
        XCTAssertEqual(persisted.first?.sets.first?.weight ?? 0, 6.75, accuracy: 0.0001)
        XCTAssertEqual(persisted.first?.sets.first?.reps, 15)
        XCTAssertEqual(persisted.first?.sets.first?.rpe, 8)
        XCTAssertEqual(persisted.first?.sets.first?.lumbarPain, 1)
        XCTAssertEqual(persisted.first?.sets.first?.techniqueGood, true)

        // Un store nuevo sobre el mismo repositorio recupera todo.
        let reloaded = makeStore(repository: repo)
        XCTAssertEqual(reloaded.sets(dayKey: "2026-01-05", exerciseID: "press").count, 1)
        XCTAssertEqual(reloaded.setEntry(dayKey: "2026-01-05", exerciseID: "press", setIndex: 0)?.reps, 15)
    }

    @MainActor
    func testSavingSameSetIndexReplacesWithoutDuplicatingAndKeepsID() throws {
        let repo = InMemoryRepository()
        let store = makeStore(repository: repo)
        let when = date(2026, 1, 5, hour: 8)
        store.saveSet(dayKey: "2026-01-05", date: when, sessionType: .upperA, exerciseID: "press", setIndex: 0, weight: 6.75, reps: 12, rpe: 7, lumbarPain: 0, techniqueGood: true)
        let firstID = store.setEntry(dayKey: "2026-01-05", exerciseID: "press", setIndex: 0)?.id
        store.saveSet(dayKey: "2026-01-05", date: when, sessionType: .upperA, exerciseID: "press", setIndex: 0, weight: 6.75, reps: 15, rpe: 9, lumbarPain: 2, techniqueGood: false)

        let sets = store.sets(dayKey: "2026-01-05", exerciseID: "press")
        XCTAssertEqual(sets.count, 1)
        XCTAssertEqual(sets.first?.id, firstID)
        XCTAssertEqual(sets.first?.reps, 15)
        XCTAssertEqual(sets.first?.rpe, 9)
        XCTAssertEqual(sets.first?.lumbarPain, 2)
        XCTAssertEqual(sets.first?.techniqueGood, false)
        XCTAssertEqual(try repo.loadDays().first?.sets.count, 1)
    }

    @MainActor
    func testDeleteSetRemovesDayWhenLastSetGoes() throws {
        let repo = InMemoryRepository()
        let store = makeStore(repository: repo)
        let when = date(2026, 1, 5, hour: 8)
        store.saveSet(dayKey: "2026-01-05", date: when, sessionType: .upperA, exerciseID: "press", setIndex: 0, weight: 6.75, reps: 15, rpe: 8, lumbarPain: 0, techniqueGood: true)
        store.saveSet(dayKey: "2026-01-05", date: when, sessionType: .upperA, exerciseID: "press", setIndex: 1, weight: 6.75, reps: 14, rpe: 8, lumbarPain: 0, techniqueGood: true)
        store.saveSet(dayKey: "2026-01-05", date: when, sessionType: .upperA, exerciseID: "curl", setIndex: 0, weight: 4.75, reps: 20, rpe: 9, lumbarPain: 0, techniqueGood: true)
        XCTAssertEqual(try repo.loadDays().first?.sets.count, 3)

        store.deleteSet(dayKey: "2026-01-05", exerciseID: "press", setIndex: 0)
        XCTAssertEqual(store.sets(dayKey: "2026-01-05", exerciseID: "press").map(\.setIndex), [1])
        XCTAssertEqual(store.sets(dayKey: "2026-01-05", exerciseID: "curl").count, 1)

        store.deleteSet(dayKey: "2026-01-05", exerciseID: "press", setIndex: 1)
        store.deleteSet(dayKey: "2026-01-05", exerciseID: "curl", setIndex: 0)
        XCTAssertNil(store.record(for: "2026-01-05"))
        XCTAssertTrue(try repo.loadDays().isEmpty)
        XCTAssertFalse(store.isDone(dayKey: "2026-01-05"))
    }

    @MainActor
    func testSetValuesAreSanitized() throws {
        let repo = InMemoryRepository()
        let store = makeStore(repository: repo)
        store.saveSet(dayKey: "2026-01-05", date: date(2026, 1, 5, hour: 8), sessionType: .upperA, exerciseID: "press", setIndex: 0, weight: -4, reps: -2, rpe: 99, lumbarPain: -3, techniqueGood: true)
        let entry = try XCTUnwrap(store.setEntry(dayKey: "2026-01-05", exerciseID: "press", setIndex: 0))
        XCTAssertEqual(entry.weight, 0)
        XCTAssertEqual(entry.reps, 0)
        XCTAssertEqual(entry.rpe, 10)
        XCTAssertEqual(entry.lumbarPain, 0)

        store.saveSet(dayKey: "2026-01-05", date: date(2026, 1, 5, hour: 8), sessionType: .upperA, exerciseID: "press", setIndex: 0, weight: 6.75, reps: 15, rpe: 0, lumbarPain: 42, techniqueGood: true)
        let second = try XCTUnwrap(store.setEntry(dayKey: "2026-01-05", exerciseID: "press", setIndex: 0))
        XCTAssertEqual(second.rpe, 1)
        XCTAssertEqual(second.lumbarPain, 10)
    }

    @MainActor
    func testCalibrationPersistsAndReplaces() throws {
        let repo = InMemoryRepository()
        let store = makeStore(repository: repo)
        let result = store.saveCalibration(exerciseID: "press", testWeight: 10, testReps: 10)
        XCTAssertEqual(result?.suggestedLoad ?? 0, 9, accuracy: 0.0001)
        XCTAssertEqual(result?.estimatedOneRM ?? 0, 13.333333, accuracy: 0.0001)
        XCTAssertEqual(store.calibration(for: "press")?.testReps, 10)
        XCTAssertEqual(try repo.loadCalibrations().count, 1)

        let second = store.saveCalibration(exerciseID: "press", testWeight: 8, testReps: 12)
        XCTAssertEqual(second?.suggestedLoad ?? 0, 7.5, accuracy: 0.0001)
        let persisted = try repo.loadCalibrations()
        XCTAssertEqual(persisted.count, 1)
        XCTAssertEqual(persisted.first?.testWeight ?? 0, 8, accuracy: 0.0001)
        XCTAssertEqual(store.calibration(for: "press")?.testReps, 12)

        XCTAssertNil(store.saveCalibration(exerciseID: "sideplank", testWeight: 10, testReps: 10))
        XCTAssertNil(store.saveCalibration(exerciseID: "press", testWeight: 10, testReps: 0))
        XCTAssertNil(store.saveCalibration(exerciseID: "press", testWeight: 0, testReps: 10))
        XCTAssertNil(store.saveCalibration(exerciseID: "no_existe", testWeight: 10, testReps: 10))
        XCTAssertNil(store.calibration(for: "sideplank"))
    }

    @MainActor
    func testCalibratedExercisesAreWeightedOnly() {
        let store = makeStore()
        let ids = Set(store.calibratedExercises.map(\.id))
        XCTAssertTrue(ids.contains("press"))
        XCTAssertTrue(ids.contains("boxsq"))
        XCTAssertTrue(ids.contains("press2"))
        XCTAssertFalse(ids.contains("inc_pu"))
        XCTAssertFalse(ids.contains("sideplank"))
        XCTAssertFalse(ids.contains("calf"))
        XCTAssertEqual(store.calibratedExercises.count, ExerciseCatalog.all.filter { $0.unit == .kg }.count)
    }

    @MainActor
    func testWeightValidationRoundingLatestAndDelete() throws {
        let repo = InMemoryRepository()
        let store = makeStore(repository: repo)
        XCTAssertEqual(store.latestWeight(), 104, accuracy: 0.0001)

        XCTAssertFalse(store.saveWeight(kg: 20))
        XCTAssertFalse(store.saveWeight(kg: 350))
        XCTAssertFalse(store.saveWeight(kg: .nan))
        XCTAssertTrue(store.weights.isEmpty)

        XCTAssertTrue(store.saveWeight(kg: 104.26))
        XCTAssertEqual(store.latestWeight(), 104.3, accuracy: 0.0001)
        XCTAssertEqual(store.sortedWeights.count, 1)
        XCTAssertEqual(try repo.loadWeights().first?.kg ?? 0, 104.3, accuracy: 0.0001)

        // Un peso de ayer no tapa al de hoy.
        XCTAssertTrue(store.saveWeight(kg: 105, dayKey: "2026-01-04", date: date(2026, 1, 4)))
        XCTAssertEqual(store.latestWeight(), 104.3, accuracy: 0.0001)
        XCTAssertEqual(store.sortedWeights.map(\.dayKey), ["2026-01-04", "2026-01-05"])

        XCTAssertTrue(store.saveWeight(kg: 103.4))
        XCTAssertEqual(store.latestWeight(), 103.4, accuracy: 0.0001)
        XCTAssertEqual(store.sortedWeights.count, 2)

        XCTAssertTrue(store.deleteWeight(dayKey: "2026-01-05"))
        XCTAssertEqual(store.latestWeight(), 105, accuracy: 0.0001)
    }

    @MainActor
    func testImportHealthStoresSnapshotAndWeight() throws {
        let repo = InMemoryRepository()
        let store = makeStore(repository: repo)
        let metrics = store.importHealth(from: "FORJA;pasos=8123;kcal=512;ejercicio=34;fcr=62;peso=103,2;sueno=7,1")
        XCTAssertEqual(metrics?.steps, 8123)
        let snapshot = try XCTUnwrap(store.healthSnapshot(for: "2026-01-05"))
        XCTAssertEqual(snapshot.steps, 8123)
        XCTAssertEqual(snapshot.kcal, 512)
        XCTAssertEqual(snapshot.exMin, 34)
        XCTAssertEqual(snapshot.rhr, 62)
        XCTAssertEqual(snapshot.weight ?? 0, 103.2, accuracy: 0.0001)
        XCTAssertEqual(snapshot.sleep ?? 0, 7.1, accuracy: 0.0001)
        XCTAssertEqual(store.latestWeight(), 103.2, accuracy: 0.0001)
        XCTAssertEqual(try repo.loadHealth().count, 1)
        XCTAssertEqual(try repo.loadWeights().count, 1)

        // Reimportar actualiza el snapshot del día (no duplica).
        store.importHealth(from: "FORJA;pasos=9000;fcr=60")
        let updated = try XCTUnwrap(store.healthSnapshot(for: "2026-01-05"))
        XCTAssertEqual(updated.steps, 9000)
        XCTAssertEqual(updated.rhr, 60)
        XCTAssertNil(updated.kcal)
        XCTAssertEqual(try repo.loadHealth().count, 1)
        // El peso anterior sigue siendo el último peso guardado.
        XCTAssertEqual(store.latestWeight(), 103.2, accuracy: 0.0001)

        // Texto inválido: no toca nada.
        XCTAssertNil(store.importHealth(from: "pasos=1000"))
        XCTAssertEqual(store.healthSnapshot(for: "2026-01-05")?.steps, 9000)

        // Peso fuera de rango en el texto: se guarda el snapshot pero no como peso.
        let light = store.importHealth(from: "FORJA;peso=20")
        XCTAssertEqual(light?.weight ?? 0, 20, accuracy: 0.0001)
        XCTAssertEqual(store.healthSnapshot(for: "2026-01-05")?.weight ?? 0, 20, accuracy: 0.0001)
        XCTAssertEqual(store.latestWeight(), 103.2, accuracy: 0.0001)
    }

    @MainActor
    func testPlannedExercisesReflectPhaseAndDeload() {
        let monday = date(2026, 1, 5, hour: 8)
        let start = calendar.startOfDay(for: monday)
        let profile = UserProfile(startDate: start)

        // Semana 10 del plan (w = 9): Fase 2, semana 1 -> variantes de fase 2.
        let phase2Now = calendar.date(byAdding: .day, value: 63, to: monday)!
        let repo2 = InMemoryRepository(profile: profile)
        let store2 = ForjaStore(repository: repo2, calendar: calendar, now: { phase2Now })
        XCTAssertEqual(store2.todayKey, "2026-03-09")
        XCTAssertEqual(store2.currentPhase.phase, 2)
        XCTAssertEqual(store2.currentPhase.weekInPhase, 1)
        let upperA2 = store2.plannedExercises(for: .upperA)
        XCTAssertEqual(upperA2.map(\.exercise.id), ["inc_pu", "row1", "press2", "lat", "curl", "skull", "deadbug"])
        XCTAssertEqual(upperA2.map(\.plannedSets), [3, 3, 3, 3, 3, 3, 2])
        XCTAssertEqual(store2.plannedExercises(for: .minimal).map(\.exercise.id), ["pu_min", "goblet_min", "row_min", "bridge_min"])
        XCTAssertEqual(store2.plannedExercises(for: .lowerA).map(\.exercise.id), ["boxsq2", "rdl2", "thrust1", "calf", "sideplank"])

        // Semana 9 del plan (w = 8): descarga de Fase 1 con mitad de series.
        let deloadNow = calendar.date(byAdding: .day, value: 56, to: monday)!
        let repoDeload = InMemoryRepository(profile: profile)
        let storeDeload = ForjaStore(repository: repoDeload, calendar: calendar, now: { deloadNow })
        XCTAssertTrue(storeDeload.currentPhase.isDeload)
        XCTAssertEqual(storeDeload.currentPhase.phase, 1)
        XCTAssertEqual(storeDeload.currentPhase.totalWeek, 9)
        let upperADeload = storeDeload.plannedExercises(for: .upperA)
        XCTAssertEqual(upperADeload.map(\.exercise.id), ["inc_pu", "row1", "press", "lat", "curl", "skull", "deadbug"])
        XCTAssertEqual(upperADeload.map(\.plannedSets), [2, 2, 2, 2, 2, 2, 1])
    }

    @MainActor
    func testSuggestedLoadUsesCalibrationWithoutHistory() {
        let repo = InMemoryRepository()
        let store = makeStore(repository: repo)
        let press = ExerciseCatalog.require("press")
        store.saveCalibration(exerciseID: "press", testWeight: 10, testReps: 10)
        let suggestion = store.suggestedLoad(for: press, plannedSets: 3)
        XCTAssertEqual(suggestion.load ?? 0, 9, accuracy: 0.0001)
        XCTAssertTrue(suggestion.message.contains("Calibración"))
        XCTAssertTrue(suggestion.message.contains("9 kg"))

        // Sin calibración usa la carga inicial armada.
        let curl = ExerciseCatalog.require("curl")
        let first = store.suggestedLoad(for: curl, plannedSets: 3)
        XCTAssertEqual(first.load ?? 0, 4.75, accuracy: 0.0001)
        XCTAssertTrue(first.message.contains("Primera vez"))
    }

    @MainActor
    func testSuggestedLoadUsesLastPerformanceBeforeToday() throws {
        let today = date(2026, 1, 12, hour: 8) // lunes siguiente
        let previousDay = "2026-01-09"
        let previous = WorkoutDayRecord(
            dayKey: previousDay,
            date: date(2026, 1, 9, hour: 8),
            sessionType: .upperA,
            notes: "",
            sets: [
                SetEntry(dayKey: previousDay, exerciseID: "press", setIndex: 0, weight: 6.75, reps: 15, rpe: 8, lumbarPain: 0, techniqueGood: true),
                SetEntry(dayKey: previousDay, exerciseID: "press", setIndex: 1, weight: 6.75, reps: 15, rpe: 8, lumbarPain: 0, techniqueGood: true),
                SetEntry(dayKey: previousDay, exerciseID: "press", setIndex: 2, weight: 6.75, reps: 15, rpe: 9, lumbarPain: 0, techniqueGood: true)
            ]
        )
        let repo = InMemoryRepository(profile: UserProfile(startDate: date(2026, 1, 5)), days: [previous])
        let store = ForjaStore(repository: repo, calendar: calendar, now: { today })
        let press = ExerciseCatalog.require("press")
        let suggestion = store.suggestedLoad(for: press, plannedSets: 3)
        // 6,75 + 1,25 = 8,0 (armable en par) -> sube a 8 kg.
        XCTAssertEqual(suggestion.load ?? 0, 8, accuracy: 0.0001)
        XCTAssertTrue(suggestion.message.contains("Subes"))

        // Si la última vez no llegó al tope, mantiene el peso.
        let partial = WorkoutDayRecord(
            dayKey: "2026-01-11",
            date: date(2026, 1, 11, hour: 8),
            sessionType: .upperA,
            notes: "",
            sets: [
                SetEntry(dayKey: "2026-01-11", exerciseID: "press", setIndex: 0, weight: 8, reps: 15, rpe: 8, lumbarPain: 0, techniqueGood: true),
                SetEntry(dayKey: "2026-01-11", exerciseID: "press", setIndex: 1, weight: 8, reps: 13, rpe: 9, lumbarPain: 0, techniqueGood: true),
                SetEntry(dayKey: "2026-01-11", exerciseID: "press", setIndex: 2, weight: 8, reps: 12, rpe: 9, lumbarPain: 0, techniqueGood: true)
            ]
        )
        let repo2 = InMemoryRepository(profile: UserProfile(startDate: date(2026, 1, 5)), days: [previous, partial])
        let store2 = ForjaStore(repository: repo2, calendar: calendar, now: { today })
        let hold = store2.suggestedLoad(for: press, plannedSets: 3)
        XCTAssertEqual(hold.load ?? 0, 8, accuracy: 0.0001)
        XCTAssertTrue(hold.message.contains("La vez pasada: 15/13/12 reps con 8 kg"))
    }

    @MainActor
    func testTodayProgressionReadsTodaysSets() {
        let repo = InMemoryRepository()
        let store = makeStore(repository: repo)
        let press = ExerciseCatalog.require("press")
        let when = date(2026, 1, 5, hour: 8)
        for index in 0..<3 {
            store.saveSet(dayKey: "2026-01-05", date: when, sessionType: .upperA, exerciseID: "press", setIndex: index, weight: 9, reps: 15, rpe: 9, lumbarPain: 0, techniqueGood: true)
        }
        let result = store.todayProgression(for: press, plannedSets: 3)
        XCTAssertEqual(result.status, .increase(10.25))
    }

    @MainActor
    func testStreakWeekCountAndTargetsThroughStore() {
        let day1 = "2026-01-05" // lunes
        let day2 = "2026-01-06" // martes
        let day4 = "2026-01-08" // jueves
        func record(_ key: String) -> WorkoutDayRecord {
            WorkoutDayRecord(
                dayKey: key,
                date: calendar.date(from: DateComponents(year: 2026, month: 1, day: Int(key.suffix(2))!, hour: 8))!,
                sessionType: .upperA,
                sets: [SetEntry(dayKey: key, exerciseID: "press", setIndex: 0, weight: 9, reps: 15, rpe: 8, lumbarPain: 0, techniqueGood: true)]
            )
        }
        let profile = UserProfile(startDate: date(2026, 1, 5))
        let repo = InMemoryRepository(profile: profile, days: [record(day1), record(day2), record(day4)])
        let now = date(2026, 1, 9, hour: 9) // viernes: hoy aún sin hacer no rompe la racha
        let store = ForjaStore(repository: repo, calendar: calendar, now: { now })
        XCTAssertEqual(store.streak(), 3)
        XCTAssertEqual(store.weekCount(), 3)
        XCTAssertEqual(store.sessionsDone, 3)
        XCTAssertEqual(store.personalRecords.first?.exercise.id, "press")
        XCTAssertEqual(store.personalRecords.first?.weight ?? 0, 9, accuracy: 0.0001)
        XCTAssertEqual(store.weeksInPlan, 0)
        XCTAssertEqual(store.targets.kcal, 2250)
        XCTAssertEqual(store.targets.prot, 145)
        XCTAssertEqual(store.stepsGoal, 6000)
        XCTAssertEqual(store.targets.water, "3.4")
    }
}
