import SwiftUI
struct TravelCircuitExercise: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let workSeconds: Int
    let restSeconds: Int
}
/// Circuito de 20 minutos sin equipo de la PWA (src/extras.js, "Estoy de viaje / sin equipo").
struct TravelCircuitPlan: Equatable, Sendable {
    let title: String
    let totalMinutes: Int
    let rounds: Int
    let workSeconds: Int
    let restSeconds: Int
    let exercises: [TravelCircuitExercise]
    let note: String
    static let pwaDefault = TravelCircuitPlan(
        title: "Circuito de viaje · 20 min",
        totalMinutes: 20,
        rounds: 4,
        workSeconds: 45,
        restSeconds: 15,
        exercises: [
            TravelCircuitExercise(id: 1, name: "Flexiones inclinadas (cama o mesa)", workSeconds: 45, restSeconds: 15),
            TravelCircuitExercise(id: 2, name: "Sentadilla a una silla", workSeconds: 45, restSeconds: 15),
            TravelCircuitExercise(id: 3, name: "Remo con mochila con libros", workSeconds: 45, restSeconds: 15),
            TravelCircuitExercise(id: 4, name: "Puente de glúteo", workSeconds: 45, restSeconds: 15),
            TravelCircuitExercise(id: 5, name: "Bird dog", workSeconds: 45, restSeconds: 15)
        ],
        note: "4 vueltas, 45 s trabajo / 15 s pausa. Camina todo lo que puedas para mantener la racha."
    )
}
struct TravelModeStatus: Equatable, Sendable {
    let isActive: Bool
    let consecutiveMissedDays: Int
    let missedDayKeys: [String]
    let planMarker: String?
    let circuit: TravelCircuitPlan?
}
struct TravelPlanEntry: Equatable, Sendable {
    let dayKey: String
    let regularSession: SessionType?
    let isTravelModeMarked: Bool
    let displayTitle: String
}
enum TravelModeEngine {
    static let missedThreshold = 2
    static func evaluate(
        days: [String: WorkoutDayRecord],
        startDate: Date,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> TravelModeStatus {
        let start = calendar.startOfDay(for: startDate)
        let startKey = DayKey.string(from: start, calendar: calendar)
        let today = calendar.startOfDay(for: now)
        var missedKeys: [String] = []
        var cursor = calendar.date(byAdding: .day, value: -1, to: today)
        for _ in 0..<60 {
            guard let date = cursor else { break }
            let key = DayKey.string(from: date, calendar: calendar)
            if key < startKey { break }
            if PlanEngine.sessionType(for: date, calendar: calendar) != nil {
                if TrainingStats.isDone(days[key]) {
                    break
                } else {
                    missedKeys.append(key)
                }
            }
            cursor = calendar.date(byAdding: .day, value: -1, to: date)
        }
        let orderedMissed = missedKeys.sorted()
        let active = orderedMissed.count >= missedThreshold
        return TravelModeStatus(
            isActive: active,
            consecutiveMissedDays: orderedMissed.count,
            missedDayKeys: orderedMissed,
            planMarker: active ? "Modo viaje · Circuito 20 min" : nil,
            circuit: active ? .pwaDefault : nil
        )
    }
    static func planEntry(
        for date: Date,
        status: TravelModeStatus,
        calendar: Calendar = .current
    ) -> TravelPlanEntry {
        let key = DayKey.string(from: date, calendar: calendar)
        let regular = PlanEngine.sessionType(for: date, calendar: calendar)
        if status.isActive, let marker = status.planMarker {
            return TravelPlanEntry(
                dayKey: key,
                regularSession: regular,
                isTravelModeMarked: true,
                displayTitle: marker
            )
        }
        return TravelPlanEntry(
            dayKey: key,
            regularSession: regular,
            isTravelModeMarked: false,
            displayTitle: regular?.name ?? "Descanso activo"
        )
    }
}
struct TravelModeCard: View {
    let status: TravelModeStatus
    var onAcceptCircuit: (() -> Void)?
    var body: some View {
        if status.isActive, let circuit = status.circuit {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(status.planMarker ?? "Modo viaje", systemImage: "airplane.circle.fill")
                        .font(.headline)
                        .foregroundStyle(ForjaTheme.blue)
                    Spacer()
                    Pill(text: "\(status.consecutiveMissedDays) días perdidos", color: ForjaTheme.accent)
                }
                Text("Faltaron \(status.consecutiveMissedDays) días de entrenamiento. Para no perder la racha, tu plan marca hoy este circuito de \(circuit.totalMinutes) min sin equipo:")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                ForEach(circuit.exercises) { exercise in
                    HStack(spacing: 8) {
                        Text("\(exercise.id).")
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(ForjaTheme.accent)
                        Text(exercise.name)
                            .font(.subheadline)
                        Spacer()
                        Text("\(exercise.workSeconds) s / \(exercise.restSeconds) s")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                Text(circuit.note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let onAcceptCircuit {
                    Button("Usar circuito de 20 min hoy") {
                        onAcceptCircuit()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ForjaTheme.blue)
                    .frame(maxWidth: .infinity)
                }
            }
            .forjaCard()
        }
    }
}
#Preview {
    TravelModeCard(
        status: TravelModeStatus(
            isActive: true,
            consecutiveMissedDays: 2,
            missedDayKeys: ["2026-12-29", "2026-12-31"],
            planMarker: "Modo viaje · Circuito 20 min",
            circuit: .pwaDefault
        )
    )
    .padding()
}
