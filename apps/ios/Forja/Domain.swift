import Foundation

/// Clave de día local `yyyy-MM-dd` para agrupar registros y salud.
enum DayKey {
    static func string(from date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func date(from key: String, calendar: Calendar = .current) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var comps = DateComponents()
        comps.year = parts[0]
        comps.month = parts[1]
        comps.day = parts[2]
        return calendar.date(from: comps)
    }
}

/// Armado de mancuernas con el inventario del usuario:
/// mango de 1,5 kg; discos 4×2,5 kg, 6×2 kg y 6×1,25 kg; máximo 8 discos por mango.
/// En un par, los dos mangos llevan los mismos discos y comparten el inventario.
enum DumbbellAssembly {
    struct Composition: Equatable, Sendable {
        let weight: Double
        let plates25: Int
        let plates2: Int
        let plates125: Int

        var totalPlates: Int { plates25 + plates2 + plates125 }

        var breakdown: String {
            var parts: [String] = ["mango 1,5"]
            if plates25 > 0 { parts.append("\(plates25)×2,5") }
            if plates2 > 0 { parts.append("\(plates2)×2") }
            if plates125 > 0 { parts.append("\(plates125)×1,25") }
            return parts.joined(separator: " + ")
        }
    }

    static let handleWeight: Double = 1.5
    static let maxPlatesPerHandle = 8
    static let plate25Count = 4
    static let plate2Count = 6
    static let plate125Count = 6
    static let increment: Double = 1.25

    private static let pairLimits = (2, 3, 3)
    private static let singleLimits = (4, 6, 6)

    private static let pairCompositions = build(.pair)
    private static let singleCompositions = build(.single)

    static func compositions(for kind: Exercise.DumbbellKind) -> [Composition] {
        switch kind {
        case .pair: return pairCompositions
        case .single: return singleCompositions
        case .none: return []
        }
    }

    static func availableWeights(for kind: Exercise.DumbbellKind) -> [Double] {
        compositions(for: kind).map(\.weight)
    }

    static func maxWeight(for kind: Exercise.DumbbellKind) -> Double {
        compositions(for: kind).last?.weight ?? 0
    }

    static func isAchievable(_ weight: Double, kind: Exercise.DumbbellKind) -> Bool {
        composition(for: weight, kind: kind) != nil
    }

    static func composition(for weight: Double, kind: Exercise.DumbbellKind) -> Composition? {
        compositions(for: kind).first { abs($0.weight - weight) < 0.0001 }
    }

    /// Carga armable más cercana al objetivo; en empate gana la menor.
    static func round(_ target: Double, kind: Exercise.DumbbellKind) -> Double {
        let list = compositions(for: kind)
        guard let first = list.first else { return target }
        var best = first
        var bestDiff = abs(first.weight - target)
        for candidate in list.dropFirst() {
            let diff = abs(candidate.weight - target)
            if diff < bestDiff - 0.0001 || (abs(diff - bestDiff) <= 0.0001 && candidate.weight < best.weight) {
                best = candidate
                bestDiff = diff
            }
        }
        return best.weight
    }

    /// Carga siguiente tras una subida (por defecto +1,25 kg), redondeada al armado.
    /// Devuelve nil si ya se llegó al tope del equipo.
    static func nextWeight(
        after current: Double,
        increment: Double = DumbbellAssembly.increment,
        kind: Exercise.DumbbellKind
    ) -> Double? {
        let list = compositions(for: kind)
        guard !list.isEmpty, current < (list.last?.weight ?? 0) - 0.0001 else { return nil }
        let rounded = round(current + increment, kind: kind)
        if rounded > current + 0.0001 { return rounded }
        return list.first { $0.weight > current + 0.0001 }?.weight
    }

    private static func build(_ kind: Exercise.DumbbellKind) -> [Composition] {
        guard kind != .none else { return [] }
        let limits = kind == .pair ? pairLimits : singleLimits
        var byCenti: [Int: Composition] = [:]
        for a in 0...limits.0 {
            for b in 0...limits.1 {
                for c in 0...limits.2 {
                    guard a + b + c <= maxPlatesPerHandle else { continue }
                    let centi = 150 + a * 250 + b * 200 + c * 125
                    let candidate = Composition(weight: Double(centi) / 100, plates25: a, plates2: b, plates125: c)
                    if let previous = byCenti[centi] {
                        if candidate.totalPlates < previous.totalPlates ||
                            (candidate.totalPlates == previous.totalPlates && candidate.plates25 > previous.plates25) {
                            byCenti[centi] = candidate
                        }
                    } else {
                        byCenti[centi] = candidate
                    }
                }
            }
        }
        return byCenti.values.sorted { $0.weight < $1.weight }
    }
}

struct CalibrationResult: Equatable, Sendable {
    let estimatedOneRM: Double
    let rawSuggestedLoad: Double
    let suggestedLoad: Double
    let targetReps: Int
    let kind: Exercise.DumbbellKind
}

/// Calibración por ejercicio: una serie al fallo con carga de prueba -> Epley -> carga para el rango.
enum CalibrationEngine {
    /// Epley: peso × (1 + reps/30).
    static func estimateOneRM(weight: Double, reps: Int) -> Double? {
        guard weight.isFinite, weight > 0, reps >= 1 else { return nil }
        return weight * (1 + Double(reps) / 30)
    }

    /// Sugiere la carga para el tope del rango objetivo (`repHigh`) y la redondea al armado.
    static func suggest(for exercise: Exercise, testWeight: Double, reps: Int) -> CalibrationResult? {
        guard exercise.unit == .kg,
              exercise.dumbbellKind != .none,
              let oneRM = estimateOneRM(weight: testWeight, reps: reps) else { return nil }
        let target = exercise.repHigh
        let raw = oneRM / (1 + Double(target) / 30)
        let rounded = DumbbellAssembly.round(raw, kind: exercise.dumbbellKind)
        return CalibrationResult(
            estimatedOneRM: oneRM,
            rawSuggestedLoad: raw,
            suggestedLoad: rounded,
            targetReps: target,
            kind: exercise.dumbbellKind
        )
    }
}

enum ProgressionStatus: Equatable, Sendable {
    case increase(Double)
    case hold
    case atCap
    case notWeighted
}

struct ProgressionResult: Equatable, Sendable {
    let status: ProgressionStatus
    let message: String
    let completedSets: Int
    let plannedSets: Int
}

enum ProgressionEngine {
    /// Regla del pedido: todas las series planificadas en el tope del rango y con buena técnica -> +1,25 kg.
    static func evaluate(exercise: Exercise, sets: [SetEntry], plannedSets: Int) -> ProgressionResult {
        let ordered = sets
            .filter { $0.exerciseID == exercise.id }
            .sorted { $0.setIndex < $1.setIndex }
        let selected = Array(ordered.prefix(max(0, plannedSets)))
        let completed = selected.count
        let allTop = plannedSets > 0 && completed >= plannedSets &&
            selected.allSatisfy { $0.reps >= exercise.repHigh && $0.techniqueGood }

        guard exercise.unit == .kg else {
            if allTop {
                return ProgressionResult(
                    status: .notWeighted,
                    message: "Sin carga: dominaste el tope. Pasa a la variante más difícil: \(exercise.progressionNote)",
                    completedSets: completed,
                    plannedSets: plannedSets
                )
            }
            return ProgressionResult(
                status: .hold,
                message: "Completa \(plannedSets) series en el tope (\(exercise.repHigh)) con buena técnica para pasar a la variante más difícil.",
                completedSets: completed,
                plannedSets: plannedSets
            )
        }

        guard allTop else {
            let missing = max(0, plannedSets - completed)
            let message: String
            if missing > 0 {
                message = "Faltan \(missing) serie(s) para completar las \(plannedSets) planificadas."
            } else if selected.contains(where: { !$0.techniqueGood }) {
                message = "Marca buena técnica en todas las series para subir de carga."
            } else {
                message = "Llega a \(exercise.repHigh) reps en todas las series para subir +1,25 kg."
            }
            return ProgressionResult(status: .hold, message: message, completedSets: completed, plannedSets: plannedSets)
        }

        let current = selected.map(\.weight).max() ?? 0
        guard current > 0 else {
            return ProgressionResult(
                status: .hold,
                message: "Registra el peso usado en las series para calcular la siguiente carga.",
                completedSets: completed,
                plannedSets: plannedSets
            )
        }

        if let next = DumbbellAssembly.nextWeight(after: current, increment: 1.25, kind: exercise.dumbbellKind) {
            return ProgressionResult(
                status: .increase(next),
                message: "¡Subes! Todas las series al tope con buena técnica: pasa a \(Exercise.formatKg(next)) kg.",
                completedSets: completed,
                plannedSets: plannedSets
            )
        }

        return ProgressionResult(
            status: .atCap,
            message: "Llegaste al tope de tus discos (\(Exercise.formatKg(current)) kg). Progresa con tempo más lento (4 s), pausa de 2 s, reps 1½ o versión unilateral.",
            completedSets: completed,
            plannedSets: plannedSets
        )
    }
}

/// Plan Upper/Lower 4×, variantes de fase 2, versión mínima y descargas.
enum PlanEngine {
    static let phase2Map: [String: String] = [
        "boxsq": "boxsq2",
        "thrust": "thrust1",
        "press": "press2",
        "ohp": "ohp1",
        "csrow": "csrow2",
        "rdl": "rdl2",
        "split": "split2"
    ]

    static let sessionExerciseIDs: [SessionType: [String]] = [
        .upperA: ["inc_pu", "row1", "press", "lat", "curl", "skull", "deadbug"],
        .lowerA: ["boxsq", "rdl", "thrust", "calf", "sideplank"],
        .upperB: ["floor", "csrow", "ohp", "pullover", "rear", "hammer", "dpu"],
        .lowerB: ["split", "bridge1", "slrdl", "wallsit", "birddog", "mcurl"],
        .minimal: ["pu_min", "goblet_min", "row_min", "bridge_min"]
    ]

    static func weeksIn(on date: Date, startDate: Date, calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: startDate)
        let end = calendar.startOfDay(for: date)
        let days = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        return max(0, days / 7)
    }

    /// Ciclo de 12 semanas: fase 1 semanas 1–5, descarga 6, fase 2 semanas 7–11, descarga 12.
    /// Pruebas de fuerza en 4, 8 y 12. Se repite cada 12 semanas desde la fecha de inicio.
    static func phase(on date: Date, startDate: Date, calendar: Calendar = .current) -> PhaseInfo {
        let w = weeksIn(on: date, startDate: startDate, calendar: calendar)
        return phase12Week(totalWeek: w + 1)
    }

    static func phase12Week(totalWeek: Int) -> PhaseInfo {
        let clamped = max(1, totalWeek)
        let cycleWeek = ((clamped - 1) % 12) + 1
        let isDeload = cycleWeek == 6 || cycleWeek == 12
        let phase = cycleWeek <= 6 ? 1 : 2
        let isTestWeek = cycleWeek == 4 || cycleWeek == 8 || cycleWeek == 12
        let suffix = isTestWeek ? " · Prueba de fuerza" : ""
        let label = isDeload
            ? "Ciclo 12 sem · Semana \(cycleWeek) (descarga)\(suffix)"
            : "Ciclo 12 sem · Fase \(phase) · Semana \(cycleWeek) de 12\(suffix)"
        return PhaseInfo(
            phase: phase,
            isDeload: isDeload,
            weekInPhase: isDeload ? nil : (phase == 1 ? cycleWeek : cycleWeek - 6),
            totalWeek: clamped,
            label: label
        )
    }

    /// Lunes UA, martes LA, jueves UB, viernes LB; el resto descanso activo.
    static func sessionType(for date: Date, calendar: Calendar = .current) -> SessionType? {
        switch calendar.component(.weekday, from: date) {
        case 2: return .upperA
        case 3: return .lowerA
        case 5: return .upperB
        case 6: return .lowerB
        default: return nil
        }
    }

    static func sessionExercises(_ type: SessionType, phase: PhaseInfo) -> [Exercise] {
        let ids = sessionExerciseIDs[type] ?? []
        return ids.map { id in
            let mapped: String
            if type != .minimal && phase.phase == 2 {
                mapped = phase2Map[id] ?? id
            } else {
                mapped = id
            }
            return ExerciseCatalog.require(mapped)
        }
    }

    static func plannedSets(for exercise: Exercise, phase: PhaseInfo) -> Int {
        phase.isDeload ? max(1, Int(ceil(Double(exercise.sets) / 2.0))) : exercise.sets
    }
}
