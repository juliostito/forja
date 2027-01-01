import SwiftUI
enum MuscleGroup: String, CaseIterable, Identifiable, Sendable {
    case chest = "Pecho"
    case back = "Espalda"
    case shoulders = "Hombros"
    case arms = "Brazos"
    case quads = "Cuádriceps"
    case posteriorChain = "Glúteo / Isquios"
    case calves = "Pantorrillas"
    case core = "Core"
    var id: String { rawValue }
    var weeklyTargetSets: Int {
        switch self {
        case .chest: return 10
        case .back: return 12
        case .shoulders: return 9
        case .arms: return 8
        case .quads: return 9
        case .posteriorChain: return 12
        case .calves: return 6
        case .core: return 8
        }
    }
    static func primary(for exerciseID: String) -> MuscleGroup {
        switch exerciseID {
        case "inc_pu", "press", "press2", "floor", "dpu", "pu_min":
            return .chest
        case "row1", "csrow", "csrow2", "pullover", "row_min":
            return .back
        case "ohp", "ohp1", "lat", "rear":
            return .shoulders
        case "curl", "hammer", "skull":
            return .arms
        case "boxsq", "boxsq2", "split", "split2", "wallsit", "goblet_min":
            return .quads
        case "rdl", "rdl2", "thrust", "thrust1", "bridge1", "slrdl", "bridge_min":
            return .posteriorChain
        case "calf":
            return .calves
        case "deadbug", "sideplank", "birddog", "mcurl":
            return .core
        default:
            return .core
        }
    }
}
struct WeeklyMuscleVolume: Identifiable, Equatable, Sendable {
    var id: String { group.id }
    let group: MuscleGroup
    let completedSets: Int
    let targetSets: Int
    var progress: Double {
        guard targetSets > 0 else { return 0 }
        return min(1.0, max(0.0, Double(completedSets) / Double(targetSets)))
    }
}
struct WeightTrendSummary: Equatable, Sendable {
    let currentAverageKg: Double?
    let previousAverageKg: Double?
    let deltaKg: Double?
    let entriesThisWeek: Int
}
struct WeeklySummaryReport: Equatable, Sendable {
    let startDayKey: String
    let endDayKey: String
    let exerciseDays: Int
    let plannedSessions: Int
    let totalSets: Int
    let averageProteinG: Double?
    let proteinGoalG: Double
    let proteinLoggedDays: Int
    let weightTrend: WeightTrendSummary
    let muscleVolumes: [WeeklyMuscleVolume]
}
enum WeeklySummaryCalculator {
    static func compute(
        workoutDays: [String: WorkoutDayRecord],
        weights: [String: WeightEntry],
        nutritionLogs: [String: DailyNutritionLog],
        proteinGoalG: Double = NutritionGoals.julio.proteinG,
        plannedSessions: Int = 4,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> WeeklySummaryReport {
        let today = calendar.startOfDay(for: now)
        let weekStart = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        let prevStart = calendar.date(byAdding: .day, value: -13, to: today) ?? today
        let prevEnd = calendar.date(byAdding: .day, value: -7, to: today) ?? today
        let weekStartKey = DayKey.string(from: weekStart, calendar: calendar)
        let weekEndKey = DayKey.string(from: today, calendar: calendar)
        let prevStartKey = DayKey.string(from: prevStart, calendar: calendar)
        let prevEndKey = DayKey.string(from: prevEnd, calendar: calendar)
        var exerciseDays = 0
        var totalSets = 0
        var volumeByGroup: [MuscleGroup: Int] = [:]
        for (key, record) in workoutDays where key >= weekStartKey && key <= weekEndKey {
            guard !record.sets.isEmpty else { continue }
            exerciseDays += 1
            totalSets += record.sets.count
            for set in record.sets {
                let group = MuscleGroup.primary(for: set.exerciseID)
                volumeByGroup[group, default: 0] += 1
            }
        }
        let volumes = MuscleGroup.allCases.map { group in
            WeeklyMuscleVolume(
                group: group,
                completedSets: volumeByGroup[group] ?? 0,
                targetSets: group.weeklyTargetSets
            )
        }
        let currentWeights = weights.values.filter { $0.dayKey >= weekStartKey && $0.dayKey <= weekEndKey }.map(\.kg)
        let previousWeights = weights.values.filter { $0.dayKey >= prevStartKey && $0.dayKey <= prevEndKey }.map(\.kg)
        let currentAvg = currentWeights.isEmpty ? nil : round1(currentWeights.reduce(0, +) / Double(currentWeights.count))
        let previousAvg = previousWeights.isEmpty ? nil : round1(previousWeights.reduce(0, +) / Double(previousWeights.count))
        let delta: Double? = {
            guard let currentAvg, let previousAvg else { return nil }
            return round1(currentAvg - previousAvg)
        }()
        var proteinDays = 0
        var proteinSum = 0.0
        for (key, log) in nutritionLogs where key >= weekStartKey && key <= weekEndKey {
            guard !log.meals.isEmpty else { continue }
            proteinDays += 1
            proteinSum += log.summary().proteinG
        }
        let avgProtein = proteinDays > 0 ? round1(proteinSum / Double(proteinDays)) : nil
        return WeeklySummaryReport(
            startDayKey: weekStartKey,
            endDayKey: weekEndKey,
            exerciseDays: exerciseDays,
            plannedSessions: plannedSessions,
            totalSets: totalSets,
            averageProteinG: avgProtein,
            proteinGoalG: proteinGoalG,
            proteinLoggedDays: proteinDays,
            weightTrend: WeightTrendSummary(
                currentAverageKg: currentAvg,
                previousAverageKg: previousAvg,
                deltaKg: delta,
                entriesThisWeek: currentWeights.count
            ),
            muscleVolumes: volumes
        )
    }
    private static func round1(_ value: Double) -> Double {
        (value * 10.0).rounded() / 10.0
    }
}
struct WeeklySummaryView: View {
    @ObservedObject var forjaStore: ForjaStore
    @ObservedObject var nutritionStore: NutritionStore
    private var report: WeeklySummaryReport {
        WeeklySummaryCalculator.compute(
            workoutDays: forjaStore.days,
            weights: forjaStore.weights,
            nutritionLogs: nutritionStore.logs,
            proteinGoalG: nutritionStore.goals.proteinG,
            calendar: forjaStore.calendar
        )
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerStats
                weightCard
                proteinCard
                muscleVolumeCard
            }
            .padding(16)
        }
        .background(ForjaTheme.page.ignoresSafeArea())
        .navigationTitle("Resumen semanal")
    }
    private var headerStats: some View {
        HStack(spacing: 12) {
            StatBox(
                title: "Días de ejercicio",
                value: "\(report.exerciseDays) / \(report.plannedSessions)",
                detail: "\(report.totalSets) series totales",
                color: report.exerciseDays >= report.plannedSessions ? ForjaTheme.green : ForjaTheme.accent
            )
            StatBox(
                title: "Proteína prom.",
                value: report.averageProteinG.map { "\(Formatting.oneDecimal($0)) g" } ?? "—",
                detail: "Meta \(Int(report.proteinGoalG.rounded())) g",
                color: (report.averageProteinG ?? 0) >= report.proteinGoalG ? ForjaTheme.green : ForjaTheme.blue
            )
        }
    }
    private var weightCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Tendencia de peso")
                .font(.headline)
            if let current = report.weightTrend.currentAverageKg {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(Formatting.oneDecimal(current)) kg")
                        .font(.title2.weight(.bold).monospacedDigit())
                    Spacer()
                    if let delta = report.weightTrend.deltaKg {
                        let sign = delta > 0 ? "+" : ""
                        Pill(
                            text: "\(sign)\(Formatting.oneDecimal(delta)) kg vs sem. ant.",
                            color: delta <= 0 ? ForjaTheme.green : ForjaTheme.accent
                        )
                    }
                }
                Text("\(report.weightTrend.entriesThisWeek) registro(s) en los últimos 7 días.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Aún no hay pesos registrados esta semana. Pésate al menos 2 veces para ver la tendencia.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .forjaCard()
    }
    private var proteinCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Proteína promedio (7 días)")
                .font(.headline)
            if let avg = report.averageProteinG {
                let ratio = min(1.0, max(0.0, avg / max(1.0, report.proteinGoalG)))
                HStack {
                    Text("\(Formatting.oneDecimal(avg)) g / día")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                    Spacer()
                    Text("\(report.proteinLoggedDays) día(s) con comidas")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: ratio)
                    .tint(avg >= report.proteinGoalG ? ForjaTheme.green : ForjaTheme.blue)
            } else {
                Text("Registra tus comidas en «Foto y diario» para ver tu promedio semanal de proteína.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .forjaCard()
    }
    private var muscleVolumeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Volumen por grupo muscular vs meta")
                .font(.headline)
            ForEach(report.muscleVolumes) { item in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(item.group.rawValue)
                            .font(.subheadline)
                        Spacer()
                        Text("\(item.completedSets) / \(item.targetSets) series")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    ProgressView(value: item.progress)
                        .tint(item.completedSets >= item.targetSets ? ForjaTheme.green : ForjaTheme.accent)
                }
            }
        }
        .forjaCard()
    }
}
#Preview {
    NavigationStack {
        WeeklySummaryView(
            forjaStore: ForjaStore(repository: InMemoryRepository()),
            nutritionStore: NutritionStore(repository: InMemoryNutritionRepository())
        )
    }
}
