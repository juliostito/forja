import XCTest
@testable import Forja

final class TrainingAdvisorTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Santiago")!
        return c
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 8) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func set(_ dayKey: String, _ exerciseID: String, index: Int, weight: Double, reps: Int, technique: Bool = true) -> SetEntry {
        SetEntry(
            dayKey: dayKey,
            exerciseID: exerciseID,
            setIndex: index,
            weight: weight,
            reps: reps,
            rpe: 8,
            lumbarPain: 0,
            techniqueGood: technique,
            createdAt: Date(timeIntervalSince1970: 0)
        )
    }

    private func day(_ key: String, sets: [SetEntry], type: SessionType = .upperA) -> WorkoutDayRecord {
        WorkoutDayRecord(dayKey: key, date: Date(timeIntervalSince1970: 0), sessionType: type, notes: "", sets: sets)
    }

    private func records(_ list: [WorkoutDayRecord]) -> [String: WorkoutDayRecord] {
        Dictionary(uniqueKeysWithValues: list.map { ($0.dayKey, $0) })
    }

    // MARK: - lastSets

    func testLastSetsPicksMostRecentEarlierDayWithExercise() {
        let days = records([
            day("2026-01-05", sets: [set("2026-01-05", "press", index: 0, weight: 6.75, reps: 12)]),
            day("2026-01-09", sets: [set("2026-01-09", "press", index: 0, weight: 8, reps: 12), set("2026-01-09", "curl", index: 0, weight: 4.75, reps: 20)]),
            day("2026-01-12", sets: [set("2026-01-12", "press", index: 0, weight: 9, reps: 15)])
        ])
        let last = TrainingAdvisor.lastSets(for: "press", before: "2026-01-12", days: days)
        XCTAssertEqual(last?.count, 1)
        XCTAssertEqual(last?.first?.weight ?? 0, 8, accuracy: 0.0001)
        // Un ejercicio sin registros anteriores devuelve nil.
        XCTAssertNil(TrainingAdvisor.lastSets(for: "hammer", before: "2026-01-12", days: days))
        // Días sin ese ejercicio se saltan.
        XCTAssertEqual(TrainingAdvisor.lastSets(for: "curl", before: "2026-01-12", days: days)?.first?.reps, 20)
    }

    // MARK: - suggest

    func testSuggestWithoutHistoryUsesStartLoadOrCalibration() {
        let press = ExerciseCatalog.require("press")
        let first = TrainingAdvisor.suggest(exercise: press, lastSets: nil, calibration: nil, plannedSets: 3)
        XCTAssertEqual(first.load ?? 0, 6.75, accuracy: 0.0001)
        XCTAssertTrue(first.message.contains("Primera vez"))

        let calibration = CalibrationRecord(exerciseID: "press", testWeight: 10, testReps: 10, estimatedOneRM: 13.333333, suggestedLoad: 9, updatedAt: Date(timeIntervalSince1970: 0))
        let calibrated = TrainingAdvisor.suggest(exercise: press, lastSets: nil, calibration: calibration, plannedSets: 3)
        XCTAssertEqual(calibrated.load ?? 0, 9, accuracy: 0.0001)
        XCTAssertTrue(calibrated.message.contains("Calibración"))
        XCTAssertTrue(calibrated.message.contains("1RM ~13,33 kg"))

        let pushup = ExerciseCatalog.require("inc_pu")
        let bw = TrainingAdvisor.suggest(exercise: pushup, lastSets: nil, calibration: nil, plannedSets: 3)
        XCTAssertNil(bw.load)
        XCTAssertTrue(bw.message.contains("Primera vez"))
    }

    func testSuggestWithHistoryDelegatesToProgression() {
        let press = ExerciseCatalog.require("press")
        let top = (0..<3).map { set("2026-01-09", "press", index: $0, weight: 6.75, reps: 15) }
        let increase = TrainingAdvisor.suggest(exercise: press, lastSets: top, calibration: nil, plannedSets: 3)
        XCTAssertEqual(increase.load ?? 0, 8, accuracy: 0.0001)
        XCTAssertTrue(increase.message.contains("Subes"))
        XCTAssertTrue(increase.message.contains("8 kg"))

        let partial = (0..<3).map { set("2026-01-09", "press", index: $0, weight: 8, reps: $0 == 1 ? 12 : 15) }
        let hold = TrainingAdvisor.suggest(exercise: press, lastSets: partial, calibration: nil, plannedSets: 3)
        XCTAssertEqual(hold.load ?? 0, 8, accuracy: 0.0001)
        XCTAssertTrue(hold.message.contains("La vez pasada: 15/12/15 reps con 8 kg"))
        XCTAssertTrue(hold.message.contains("Meta: +1 rep"))

        let cap = (0..<3).map { set("2026-01-09", "press", index: $0, weight: 16.25, reps: 15) }
        let capped = TrainingAdvisor.suggest(exercise: press, lastSets: cap, calibration: nil, plannedSets: 3)
        XCTAssertEqual(capped.load ?? 0, 16.25, accuracy: 0.0001)
        XCTAssertTrue(capped.message.contains("tope"))

        let pushup = ExerciseCatalog.require("inc_pu")
        let bodyweightTop = (0..<3).map { set("2026-01-09", "inc_pu", index: $0, weight: 0, reps: 15) }
        let mastered = TrainingAdvisor.suggest(exercise: pushup, lastSets: bodyweightTop, calibration: nil, plannedSets: 3)
        XCTAssertNil(mastered.load)
        XCTAssertTrue(mastered.message.contains("versión más difícil"))

        let bodyweightHold = (0..<3).map { set("2026-01-09", "inc_pu", index: $0, weight: 0, reps: 10) }
        let held = TrainingAdvisor.suggest(exercise: pushup, lastSets: bodyweightHold, calibration: nil, plannedSets: 3)
        XCTAssertNil(held.load)
        XCTAssertTrue(held.message.contains("10/10/10 reps"))
    }

    // MARK: - streak / weekCount

    func testStreakCountsCurrentConsecutiveTrainDays() {
        let start = date(2026, 1, 5) // lunes
        let mon = day("2026-01-05", sets: [set("2026-01-05", "press", index: 0, weight: 6.75, reps: 15)])
        let tue = day("2026-01-06", sets: [set("2026-01-06", "boxsq", index: 0, weight: 9, reps: 15)], type: .lowerA)

        // Jueves por la mañana: lunes y martes hechos; hoy aún no rompe la racha.
        XCTAssertEqual(TrainingStats.streak(days: records([mon, tue]), startDate: start, now: date(2026, 1, 8), calendar: calendar), 2)
        // Miércoles (día de descanso) mantiene la racha.
        XCTAssertEqual(TrainingStats.streak(days: records([mon, tue]), startDate: start, now: date(2026, 1, 7), calendar: calendar), 2)
        // Sábado: el jueves pasado sin hacer corta la racha.
        XCTAssertEqual(TrainingStats.streak(days: records([mon, tue]), startDate: start, now: date(2026, 1, 10), calendar: calendar), 0)
        // Lunes sin nada hecho: 0.
        XCTAssertEqual(TrainingStats.streak(days: [:], startDate: start, now: start, calendar: calendar), 0)
        // Antes de empezar: 0.
        XCTAssertEqual(TrainingStats.streak(days: records([mon, tue]), startDate: start, now: date(2026, 1, 4), calendar: calendar), 0)
    }

    func testStreakBreaksOnMissedTrainDayBeforeReachingEarlierDone() {
        let start = date(2026, 1, 5)
        let mon = day("2026-01-05", sets: [set("2026-01-05", "press", index: 0, weight: 6.75, reps: 15)])
        // Martes perdido; el miércoles la racha ya es 0 (igual que la PWA).
        XCTAssertEqual(TrainingStats.streak(days: records([mon]), startDate: start, now: date(2026, 1, 7), calendar: calendar), 0)
        // Un registro sin series no cuenta como hecho.
        let empty = day("2026-01-06", sets: [])
        XCTAssertEqual(TrainingStats.streak(days: records([mon, empty]), startDate: start, now: date(2026, 1, 7), calendar: calendar), 0)
    }

    func testStreakCarriesAcrossWeeksAndRespectsStartDate() {
        let start = date(2026, 1, 5)
        let days = records([
            day("2026-01-05", sets: [set("2026-01-05", "press", index: 0, weight: 6.75, reps: 15)]),
            day("2026-01-06", sets: [set("2026-01-06", "boxsq", index: 0, weight: 9, reps: 15)], type: .lowerA),
            day("2026-01-08", sets: [set("2026-01-08", "floor", index: 0, weight: 8, reps: 15)], type: .upperB),
            day("2026-01-09", sets: [set("2026-01-09", "split", index: 0, weight: 4, reps: 12)], type: .lowerB)
        ])
        // Lunes 12 por la mañana: 4 sesiones de la semana anterior.
        XCTAssertEqual(TrainingStats.streak(days: days, startDate: start, now: date(2026, 1, 12), calendar: calendar), 4)
        // Si el plan empezó el martes 6, el lunes 5 queda fuera: cuentan martes, jueves y viernes.
        XCTAssertEqual(TrainingStats.streak(days: days, startDate: date(2026, 1, 6), now: date(2026, 1, 12), calendar: calendar), 3)
        // Si empezó el miércoles 7, solo cuentan jueves y viernes.
        XCTAssertEqual(TrainingStats.streak(days: days, startDate: date(2026, 1, 7), now: date(2026, 1, 12), calendar: calendar), 2)
        // Si empezó el 8, solo jueves y viernes.
        XCTAssertEqual(TrainingStats.streak(days: days, startDate: date(2026, 1, 8), now: date(2026, 1, 12), calendar: calendar), 2)
    }

    func testWeekCountUsesMondayToSundayWeek() {
        func done(_ key: String) -> WorkoutDayRecord {
            day(key, sets: [set(key, "press", index: 0, weight: 6.75, reps: 15)])
        }
        // Semana del lunes 5 al domingo 11 de enero de 2026.
        let week = records([
            done("2026-01-05"), // lunes
            done("2026-01-06"), // martes
            done("2026-01-08"), // jueves
            done("2026-01-11")  // domingo: no es día de entreno
        ])
        XCTAssertEqual(TrainingStats.weekCount(days: week, now: date(2026, 1, 11, hour: 20), calendar: calendar), 3)
        XCTAssertEqual(TrainingStats.weekCount(days: week, now: date(2026, 1, 8, hour: 20), calendar: calendar), 3)
        // Cuenta la semana completa (lunes a domingo) aunque hoy sea lunes, igual que la PWA.
        XCTAssertEqual(TrainingStats.weekCount(days: week, now: date(2026, 1, 5, hour: 5), calendar: calendar), 3)

        // El domingo 11 sigue en la misma semana (lunes 5 a domingo 11); el lunes 12 abre otra.
        let next = records([done("2026-01-11"), done("2026-01-12")])
        XCTAssertEqual(TrainingStats.weekCount(days: next, now: date(2026, 1, 11, hour: 20), calendar: calendar), 0)
        XCTAssertEqual(TrainingStats.weekCount(days: next, now: date(2026, 1, 12, hour: 20), calendar: calendar), 1)
        // Un registro del lunes de la semana en curso sí cuenta el domingo.
        let withMonday = records([done("2026-01-05"), done("2026-01-11"), done("2026-01-12")])
        XCTAssertEqual(TrainingStats.weekCount(days: withMonday, now: date(2026, 1, 11, hour: 20), calendar: calendar), 1)
    }

    // MARK: - sessionsDone / personalRecords

    func testSessionsDoneCountsAnyDayWithSets() {
        let days = records([
            day("2026-01-05", sets: [set("2026-01-05", "press", index: 0, weight: 6.75, reps: 15)]),
            day("2026-01-06", sets: []),
            day("2026-01-11", sets: [set("2026-01-11", "pu_min", index: 0, weight: 0, reps: 10)], type: .minimal)
        ])
        XCTAssertEqual(TrainingStats.sessionsDone(days: days), 2)
        XCTAssertTrue(TrainingStats.isDone(days["2026-01-05"]))
        XCTAssertFalse(TrainingStats.isDone(days["2026-01-06"]))
        XCTAssertFalse(TrainingStats.isDone(days["2026-01-07"]))
        XCTAssertFalse(TrainingStats.isDone(nil))
    }

    func testPersonalRecordsPickBestSetPerExerciseInCatalogOrder() {
        let days = records([
            day("2026-01-06", sets: [
                set("2026-01-06", "press", index: 0, weight: 8, reps: 12),
                set("2026-01-06", "press", index: 1, weight: 7, reps: 20),
                set("2026-01-06", "curl", index: 0, weight: 5, reps: 15),
                set("2026-01-06", "inc_pu", index: 0, weight: 0, reps: 15),
                set("2026-01-06", "pu_min", index: 0, weight: 0, reps: 99),
                set("2026-01-06", "desconocido", index: 0, weight: 99, reps: 99)
            ]),
            day("2026-01-05", sets: [
                set("2026-01-05", "press", index: 0, weight: 6.75, reps: 15),
                set("2026-01-05", "press", index: 1, weight: 6.75, reps: 15),
                set("2026-01-05", "curl", index: 0, weight: 4.75, reps: 20),
                set("2026-01-05", "inc_pu", index: 0, weight: 0, reps: 10)
            ])
        ])
        let prs = TrainingStats.personalRecords(days: days)
        // Orden del catálogo: inc_pu (0), press (2), curl (4). Las variantes _min quedan fuera.
        XCTAssertEqual(prs.map(\.exercise.id), ["inc_pu", "press", "curl"])
        XCTAssertEqual(prs.first { $0.exercise.id == "press" }?.weight ?? 0, 8, accuracy: 0.0001)
        XCTAssertEqual(prs.first { $0.exercise.id == "press" }?.reps, 12)
        XCTAssertEqual(prs.first { $0.exercise.id == "press" }?.dayKey, "2026-01-06")
        XCTAssertEqual(prs.first { $0.exercise.id == "curl" }?.weight ?? 0, 5, accuracy: 0.0001)
        XCTAssertEqual(prs.first { $0.exercise.id == "curl" }?.reps, 15)
        XCTAssertEqual(prs.first { $0.exercise.id == "inc_pu" }?.weight ?? 1, 0, accuracy: 0.0001)
        XCTAssertEqual(prs.first { $0.exercise.id == "inc_pu" }?.reps, 15)
    }

    // MARK: - PlanTargets

    func testTargetsMatchPWADefaults() {
        let profile = UserProfile(age: 30, height: 173, startWeight: 104, startDate: date(2026, 1, 5), sex: "m")
        let t = PlanTargets.compute(profile: profile, latestWeight: 104, weeksIn: 0)
        XCTAssertEqual(t.bmr, 1976)
        XCTAssertEqual(t.tdee, 2866)
        XCTAssertEqual(t.kcal, 2250)
        XCTAssertEqual(t.prot, 145)
        XCTAssertEqual(t.fat, 70)
        XCTAssertEqual(t.carbs, 260)
        XCTAssertEqual(t.water, "3.4")
        XCTAssertEqual(t.fiber, 30)
    }

    func testTargetsForFemaleProfile() {
        let profile = UserProfile(age: 30, height: 165, startWeight: 70, startDate: date(2026, 1, 5), sex: "f")
        let t = PlanTargets.compute(profile: profile, latestWeight: 70, weeksIn: 0)
        XCTAssertEqual(t.bmr, 1420)
        XCTAssertEqual(t.tdee, 2059)
        XCTAssertEqual(t.kcal, 1450)
        XCTAssertEqual(t.prot, 130)
        XCTAssertEqual(t.fat, 45)
        XCTAssertEqual(t.carbs, 131)
        XCTAssertEqual(t.water, "2.3")
        XCTAssertEqual(t.fiber, 30)
    }

    func testStepsGoalGrowsEveryTwoWeeksUntil10000() {
        XCTAssertEqual(PlanTargets.stepsGoal(weeksIn: 0), 6000)
        XCTAssertEqual(PlanTargets.stepsGoal(weeksIn: 1), 6000)
        XCTAssertEqual(PlanTargets.stepsGoal(weeksIn: 2), 7000)
        XCTAssertEqual(PlanTargets.stepsGoal(weeksIn: 3), 7000)
        XCTAssertEqual(PlanTargets.stepsGoal(weeksIn: 4), 8000)
        XCTAssertEqual(PlanTargets.stepsGoal(weeksIn: 6), 9000)
        XCTAssertEqual(PlanTargets.stepsGoal(weeksIn: 8), 10000)
        XCTAssertEqual(PlanTargets.stepsGoal(weeksIn: 20), 10000)
        XCTAssertEqual(PlanTargets.stepsGoal(weeksIn: -3), 6000)
    }
}
