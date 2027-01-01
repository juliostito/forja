import Foundation
/// Resumen compacto y sin datos personales que se envía al Coach con IA (Gemini).
struct CoachContextSummary: Equatable, Codable, Sendable {
    struct ExerciseDigest: Equatable, Codable, Sendable {
        let exerciseID: String
        let setsLogged: Int
        let bestWeightKg: Double
        let bestReps: Int
    }
    let phaseLabel: String
    let windowDays: Int
    let workoutDays: Int
    let totalSets: Int
    let averageProteinG: Double?
    let proteinLoggedDays: Int
    let averageDailyKcal: Double?
    let streak: Int
    let topExercises: [ExerciseDigest]
    func toCompactJSONString() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(self),
              let string = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return string
    }
}
enum AICoachError: Error, Equatable, LocalizedError {
    case emptyQuestion
    case missingAPIKey
    case invalidModelName
    case invalidURL
    case httpError(statusCode: Int, message: String)
    case emptyResponse
    var errorDescription: String? {
        switch self {
        case .emptyQuestion:
            return "Escribe una pregunta antes de consultar al coach."
        case .missingAPIKey:
            return "Falta tu clave de la API de Gemini. Configúrala en Ajustes."
        case .invalidModelName:
            return "El nombre del modelo de Gemini no es válido."
        case .invalidURL:
            return "No se pudo construir la URL de Gemini."
        case .httpError(let code, let message):
            return "Gemini devolvió un error (\(code)): \(message)"
        case .emptyResponse:
            return "Gemini no devolvió una respuesta válida."
        }
    }
}
struct AICoachMessage: Identifiable, Equatable, Sendable {
    let id = UUID()
    let isUser: Bool
    let text: String
    let createdAt = Date()
}
final class AICoachEngine {
    static let defaultModel = GeminiVisionClient.defaultModel
    private let session: URLSession
    init(session: URLSession = .shared) {
        self.session = session
    }
    static func buildCompactSummary(
        phaseLabel: String,
        workoutDays: [String: WorkoutDayRecord],
        nutritionLogs: [String: DailyNutritionLog],
        streak: Int,
        now: Date = Date(),
        windowDays: Int = 14,
        calendar: Calendar = .current
    ) -> CoachContextSummary {
        let safeWindow = max(1, windowDays)
        let today = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .day, value: -(safeWindow - 1), to: today) ?? today
        let startKey = DayKey.string(from: start, calendar: calendar)
        let endKey = DayKey.string(from: today, calendar: calendar)
        var daysWithSets = 0
        var totalSets = 0
        var byExercise: [String: (sets: Int, bestWeight: Double, bestReps: Int)] = [:]
        for (key, record) in workoutDays where key >= startKey && key <= endKey {
            guard !record.sets.isEmpty else { continue }
            daysWithSets += 1
            totalSets += record.sets.count
            for set in record.sets {
                var current = byExercise[set.exerciseID] ?? (0, 0, 0)
                current.sets += 1
                if set.weight > current.bestWeight || (set.weight == current.bestWeight && set.reps > current.bestReps) {
                    current.bestWeight = set.weight
                    current.bestReps = set.reps
                }
                byExercise[set.exerciseID] = current
            }
        }
        let topExercises = byExercise
            .map { key, value in
                CoachContextSummary.ExerciseDigest(
                    exerciseID: key,
                    setsLogged: value.sets,
                    bestWeightKg: (value.bestWeight * 10.0).rounded() / 10.0,
                    bestReps: value.bestReps
                )
            }
            .sorted { ($0.setsLogged, $0.exerciseID) > ($1.setsLogged, $1.exerciseID) }
            .prefix(8)
        var proteinDays = 0
        var proteinSum = 0.0
        var kcalSum = 0.0
        for (key, log) in nutritionLogs where key >= startKey && key <= endKey {
            guard !log.meals.isEmpty else { continue }
            let summary = log.summary()
            proteinDays += 1
            proteinSum += summary.proteinG
            kcalSum += summary.kcal
        }
        let avgProtein = proteinDays > 0 ? ((proteinSum / Double(proteinDays)) * 10.0).rounded() / 10.0 : nil
        let avgKcal = proteinDays > 0 ? ((kcalSum / Double(proteinDays)) * 10.0).rounded() / 10.0 : nil
        return CoachContextSummary(
            phaseLabel: phaseLabel,
            windowDays: safeWindow,
            workoutDays: daysWithSets,
            totalSets: totalSets,
            averageProteinG: avgProtein,
            proteinLoggedDays: proteinDays,
            averageDailyKcal: avgKcal,
            streak: streak,
            topExercises: Array(topExercises)
        )
    }
    func ask(
        question: String,
        summary: CoachContextSummary,
        apiKey: String,
        model: String = AICoachEngine.defaultModel
    ) async throws -> String {
        let cleanQuestion = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanQuestion.isEmpty else {
            throw AICoachError.emptyQuestion
        }
        let cleanKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanKey.isEmpty else {
            throw AICoachError.missingAPIKey
        }
        let cleanModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanModel.isEmpty, cleanModel.range(of: "^[A-Za-z0-9._-]+$", options: .regularExpression) != nil else {
            throw AICoachError.invalidModelName
        }
        guard var components = URLComponents(
            string: "https://generativelanguage.googleapis.com/v1beta/models/\(cleanModel):generateContent"
        ) else {
            throw AICoachError.invalidURL
        }
        components.queryItems = [URLQueryItem(name: "key", value: cleanKey)]
        guard let url = components.url else {
            throw AICoachError.invalidURL
        }
        let systemPrompt = """
        Eres el coach de fuerza y salud de Forja. Responde en español claro, directo y accionable (máx. 180 palabras).
        Prioriza seguridad lumbar (si hay dolor > 3/10 sugiere alternativa o descanso) y progresión gradual con mancuernas.
        Usa únicamente este resumen agregado (sin datos personales):
        \(summary.toCompactJSONString())
        """
        let payload: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": systemPrompt + "\n\nPregunta del usuario:\n" + cleanQuestion]
                    ]
                ]
            ],
            "generationConfig": [
                "temperature": 0.4
            ]
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw AICoachError.emptyResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            let errObj = root?["error"] as? [String: Any]
            let msg = (errObj?["message"] as? String) ?? "Error de red"
            throw AICoachError.httpError(statusCode: http.statusCode, message: msg)
        }
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = root["candidates"] as? [[String: Any]],
              let content = candidates.first?["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let reply = parts.compactMap({ $0["text"] as? String }).first,
              !reply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AICoachError.emptyResponse
        }
        return reply.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
