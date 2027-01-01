import Foundation

/// Un ejercicio del catálogo nativo. Los campos vienen del objeto EX de la PWA y de la tabla del video.
struct Exercise: Identifiable, Hashable, Codable, Sendable {
    enum Unit: String, Codable, Sendable {
        case kg
        case bodyweight
        case seconds
    }

    enum DumbbellKind: String, Codable, Sendable {
        case pair
        case single
        case none
    }

    let id: String
    let name: String
    let sets: Int
    let repLow: Int
    let repHigh: Int
    let unit: Unit
    let startWeight: Double?
    let tempo: String?
    let cue: String
    let lumbarAlert: String
    let alternative: String
    let progressionNote: String
    let isUnilateral: Bool
    let dumbbellKind: DumbbellKind

    var tempoDisplay: String { tempo ?? "Controlado" }

    var unitLabel: String {
        switch unit {
        case .kg: return "kg"
        case .bodyweight: return "reps"
        case .seconds: return "s"
        }
    }

    var targetSummary: String {
        let range = unit == .seconds ? "\(repLow)-\(repHigh) s" : "\(repLow)-\(repHigh)"
        var text = "\(sets) × \(range)"
        if isUnilateral { text += " /lado" }
        if let tempo { text += " · tempo \(tempo)" }
        return text
    }

    var loadLabel: String {
        switch unit {
        case .kg:
            guard let startWeight else { return "—" }
            return "~\(Exercise.formatKg(startWeight)) kg"
        case .seconds:
            return "tiempo"
        case .bodyweight:
            return "cuerpo"
        }
    }

    /// Formato de kg con coma decimal y sin ceros sobrantes (6.75 -> "6,75", 8 -> "8").
    static func formatKg(_ value: Double) -> String {
        var text = String(format: "%.2f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text.replacingOccurrences(of: ".", with: ",")
    }
}

enum SessionType: String, Codable, CaseIterable, Sendable {
    case upperA = "UA"
    case lowerA = "LA"
    case upperB = "UB"
    case lowerB = "LB"
    case minimal = "MIN"

    var name: String {
        switch self {
        case .upperA: return "Upper A"
        case .lowerA: return "Lower A"
        case .upperB: return "Upper B"
        case .lowerB: return "Lower B"
        case .minimal: return "Versión mínima"
        }
    }

    var subtitle: String {
        switch self {
        case .upperA: return "Empuje + tirón horizontal"
        case .lowerA: return "Sentadilla + bisagra"
        case .upperB: return "Hombros + espalda"
        case .lowerB: return "Unilateral + core McGill"
        case .minimal: return "15 minutos. Cuenta. No hay excusa."
        }
    }

    var minutes: Int {
        self == .minimal ? 15 : 45
    }
}

struct PhaseInfo: Equatable, Sendable {
    /// 1 = Base, 2 = Intensidad. En la descarga conserva la fase que corresponde (como la PWA).
    let phase: Int
    let isDeload: Bool
    /// Semana 1...8 dentro de la fase; nil en una semana de descarga.
    let weekInPhase: Int?
    /// Semana total del plan empezando en 1.
    let totalWeek: Int
    let label: String
}

struct SetEntry: Identifiable, Equatable, Codable, Sendable {
    let id: UUID
    let dayKey: String
    let exerciseID: String
    let setIndex: Int
    let weight: Double
    /// Repeticiones; en ejercicios de tiempo son segundos.
    let reps: Int
    /// Esfuerzo percibido de la serie, 1...10.
    let rpe: Int
    /// Dolor lumbar de la serie, 0...10.
    let lumbarPain: Int
    let techniqueGood: Bool
    let createdAt: Date

    init(
        id: UUID = UUID(),
        dayKey: String,
        exerciseID: String,
        setIndex: Int,
        weight: Double,
        reps: Int,
        rpe: Int,
        lumbarPain: Int,
        techniqueGood: Bool,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.dayKey = dayKey
        self.exerciseID = exerciseID
        self.setIndex = setIndex
        self.weight = weight
        self.reps = reps
        self.rpe = rpe
        self.lumbarPain = lumbarPain
        self.techniqueGood = techniqueGood
        self.createdAt = createdAt
    }
}

struct WorkoutDayRecord: Identifiable, Equatable, Codable, Sendable {
    var id: String { dayKey }
    let dayKey: String
    var date: Date
    var sessionType: SessionType?
    var notes: String
    var sets: [SetEntry]

    init(dayKey: String, date: Date, sessionType: SessionType? = nil, notes: String = "", sets: [SetEntry] = []) {
        self.dayKey = dayKey
        self.date = date
        self.sessionType = sessionType
        self.notes = notes
        self.sets = sets
    }
}

struct CalibrationRecord: Identifiable, Equatable, Codable, Sendable {
    var id: String { exerciseID }
    let exerciseID: String
    var testWeight: Double
    var testReps: Int
    var estimatedOneRM: Double
    var suggestedLoad: Double
    var updatedAt: Date
}

/// Datos que llegan desde el texto del atajo de Salud (`FORJA;pasos=...`).
struct HealthMetrics: Equatable, Codable, Sendable {
    var steps: Int?
    var kcal: Int?
    var exMin: Int?
    var rhr: Int?
    var weight: Double?
    var sleep: Double?

    var hasAnyValue: Bool {
        steps != nil || kcal != nil || exMin != nil || rhr != nil || weight != nil || sleep != nil
    }
}

struct HealthSnapshot: Identifiable, Equatable, Codable, Sendable {
    var id: String { dayKey }
    let dayKey: String
    var date: Date
    var steps: Int?
    var kcal: Int?
    var exMin: Int?
    var rhr: Int?
    var weight: Double?
    var sleep: Double?
    var updatedAt: Date

    init(dayKey: String, date: Date, metrics: HealthMetrics, updatedAt: Date = Date()) {
        self.dayKey = dayKey
        self.date = date
        self.steps = metrics.steps
        self.kcal = metrics.kcal
        self.exMin = metrics.exMin
        self.rhr = metrics.rhr
        self.weight = metrics.weight
        self.sleep = metrics.sleep
        self.updatedAt = updatedAt
    }

    var metrics: HealthMetrics {
        HealthMetrics(steps: steps, kcal: kcal, exMin: exMin, rhr: rhr, weight: weight, sleep: sleep)
    }
}
