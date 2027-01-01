import Foundation
import UIKit
enum GeminiVisionError: Error, LocalizedError {
    case missingAPIKey
    case invalidModelName
    case invalidURL
    case imageEncodingFailed
    case httpError(statusCode: Int, message: String)
    case emptyResponse
    case parserError(GeminiNutritionParserError)
    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Falta tu clave de la API de Gemini. Configúrala en Ajustes de Gemini."
        case .invalidModelName:
            return "El nombre del modelo de Gemini no es válido."
        case .invalidURL:
            return "No se pudo construir la URL del servicio de Gemini."
        case .imageEncodingFailed:
            return "No se pudo preparar la imagen para enviarla."
        case .httpError(let code, let message):
            return "Gemini devolvió un error (\(code)): \(message)"
        case .emptyResponse:
            return "Gemini no devolvió texto analizable."
        case .parserError(let error):
            return error.localizedDescription
        }
    }
}
/// Cliente REST para analizar fotos de platos o etiquetas con Gemini Vision.
final class GeminiVisionClient {
    static let defaultModel = "gemini-2.5-flash"
    static let maxImageSide: CGFloat = 1280
    static let jpegQuality: CGFloat = 0.82
    private let session: URLSession
    init(session: URLSession = .shared) {
        self.session = session
    }
    static func prepareJPEGData(from image: UIImage, maxSide: CGFloat = maxImageSide) -> Data? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let longest = max(size.width, size.height)
        let scale = min(1.0, maxSide / longest)
        let targetSize = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        return resized.jpegData(compressionQuality: jpegQuality)
    }
    func analyzeMealPhoto(
        jpegData: Data,
        apiKey: String,
        model: String = GeminiVisionClient.defaultModel
    ) async throws -> GeminiMealAnalysis {
        let cleanKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanKey.isEmpty else {
            throw GeminiVisionError.missingAPIKey
        }
        let cleanModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanModel.isEmpty, cleanModel.range(of: "^[A-Za-z0-9._-]+$", options: .regularExpression) != nil else {
            throw GeminiVisionError.invalidModelName
        }
        guard var components = URLComponents(
            string: "https://generativelanguage.googleapis.com/v1beta/models/\(cleanModel):generateContent"
        ) else {
            throw GeminiVisionError.invalidURL
        }
        components.queryItems = [URLQueryItem(name: "key", value: cleanKey)]
        guard let url = components.url else {
            throw GeminiVisionError.invalidURL
        }
        let prompt = """
        Analiza esta foto de comida o etiqueta nutricional.
        Responde SOLO con un objeto JSON válido (sin markdown ni texto extra) usando exactamente estas claves:
        {
          "nombre": string en español,
          "porción_g": número > 0,
          "kcal": número entre 1 y 5000,
          "proteína_g": número >= 0,
          "carbohidratos_g": número >= 0,
          "grasa_g": número >= 0,
          "fibra_g": número >= 0,
          "confianza": número entre 0 y 1
        }
        Si la foto es borrosa, incompleta o ambigua, baja "confianza" por debajo de 0.6.
        """
        let payload: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt],
                        [
                            "inline_data": [
                                "mime_type": "image/jpeg",
                                "data": jpegData.base64EncodedString()
                            ]
                        ]
                    ]
                ]
            ],
            "generationConfig": [
                "temperature": 0.1,
                "responseMimeType": "application/json"
            ]
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GeminiVisionError.emptyResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            let apiMessage = Self.extractErrorMessage(from: data) ?? "Error de red"
            throw GeminiVisionError.httpError(statusCode: http.statusCode, message: apiMessage)
        }
        guard let rawText = Self.extractText(from: data) else {
            throw GeminiVisionError.emptyResponse
        }
        do {
            return try GeminiNutritionParser.parse(rawText)
        } catch let error as GeminiNutritionParserError {
            throw GeminiVisionError.parserError(error)
        }
    }
    private static func extractText(from data: Data) -> String? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = root["candidates"] as? [[String: Any]],
              let first = candidates.first,
              let content = first["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]] else {
            return nil
        }
        return parts.compactMap { $0["text"] as? String }.first
    }
    private static func extractErrorMessage(from data: Data) -> String? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let error = root["error"] as? [String: Any],
              let message = error["message"] as? String else {
            return nil
        }
        return message
    }
}
