import Foundation
enum GeminiNutritionParserError: Error, Equatable, LocalizedError {
    case invalidEncoding
    case invalidJSON
    case missingField(String)
    case invalidName
    case invalidPortion(Double)
    case invalidKcal(Double)
    case negativeMacro(String, Double)
    case invalidConfidence(Double)
    var errorDescription: String? {
        switch self {
        case .invalidEncoding:
            return "La respuesta no tiene codificación UTF-8 válida."
        case .invalidJSON:
            return "La respuesta de Gemini no es un JSON válido."
        case .missingField(let field):
            return "Falta el campo obligatorio «\(field)» en la respuesta."
        case .invalidName:
            return "El nombre del plato o producto está vacío."
        case .invalidPortion(let value):
            return "Porción fuera de rango (\(value) g)."
        case .invalidKcal(let value):
            return "Calorías fuera del rango creíble 1–5000 kcal (\(value))."
        case .negativeMacro(let field, let value):
            return "Valor inválido en «\(field)» (\(value))."
        case .invalidConfidence(let value):
            return "Confianza fuera de rango 0–1 (\(value))."
        }
    }
}
/// Parsea y valida el JSON estricto devuelto por Gemini:
/// `{nombre, porción_g, kcal, proteína_g, carbohidratos_g, grasa_g, fibra_g, confianza}`.
enum GeminiNutritionParser {
    static let minKcal: Double = 1
    static let maxKcal: Double = 5000
    static let maxPortionG: Double = 10000
    static func parse(_ rawText: String) throws -> GeminiMealAnalysis {
        let cleaned = stripMarkdownFences(rawText)
        guard let data = cleaned.data(using: .utf8) else {
            throw GeminiNutritionParserError.invalidEncoding
        }
        return try parse(data: data)
    }
    static func parse(data: Data) throws -> GeminiMealAnalysis {
        let object: Any
        do {
            object = try JSONSerialization.jsonObject(with: data, options: [])
        } catch {
            throw GeminiNutritionParserError.invalidJSON
        }
        guard let dict = object as? [String: Any] else {
            throw GeminiNutritionParserError.invalidJSON
        }
        guard let rawName = dict["nombre"] as? String else {
            throw GeminiNutritionParserError.missingField("nombre")
        }
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            throw GeminiNutritionParserError.invalidName
        }
        let portionG = try requireNumber(in: dict, keys: ["porción_g", "porcion_g"], label: "porción_g")
        guard portionG.isFinite, portionG > 0, portionG <= maxPortionG else {
            throw GeminiNutritionParserError.invalidPortion(portionG)
        }
        let kcal = try requireNumber(in: dict, keys: ["kcal"], label: "kcal")
        guard kcal.isFinite, kcal >= minKcal, kcal <= maxKcal else {
            throw GeminiNutritionParserError.invalidKcal(kcal)
        }
        let proteinG = try requireNumber(in: dict, keys: ["proteína_g", "proteina_g"], label: "proteína_g")
        guard proteinG.isFinite, proteinG >= 0 else {
            throw GeminiNutritionParserError.negativeMacro("proteína_g", proteinG)
        }
        let carbsG = try requireNumber(in: dict, keys: ["carbohidratos_g"], label: "carbohidratos_g")
        guard carbsG.isFinite, carbsG >= 0 else {
            throw GeminiNutritionParserError.negativeMacro("carbohidratos_g", carbsG)
        }
        let fatG = try requireNumber(in: dict, keys: ["grasa_g"], label: "grasa_g")
        guard fatG.isFinite, fatG >= 0 else {
            throw GeminiNutritionParserError.negativeMacro("grasa_g", fatG)
        }
        let fiberG = try requireNumber(in: dict, keys: ["fibra_g"], label: "fibra_g")
        guard fiberG.isFinite, fiberG >= 0 else {
            throw GeminiNutritionParserError.negativeMacro("fibra_g", fiberG)
        }
        let confidence = try requireNumber(in: dict, keys: ["confianza"], label: "confianza")
        guard confidence.isFinite, confidence >= 0, confidence <= 1 else {
            throw GeminiNutritionParserError.invalidConfidence(confidence)
        }
        return GeminiMealAnalysis(
            name: name,
            portionG: round1(portionG),
            kcal: round1(kcal),
            proteinG: round1(proteinG),
            carbsG: round1(carbsG),
            fatG: round1(fatG),
            fiberG: round1(fiberG),
            confidence: (confidence * 100.0).rounded() / 100.0
        )
    }
    static func stripMarkdownFences(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("```") {
            if let firstNewline = text.firstIndex(of: "\n") {
                text = String(text[text.index(after: firstNewline)...])
            }
            if let endRange = text.range(of: "```", options: .backwards) {
                text = String(text[..<endRange.lowerBound])
            }
            text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}"), start <= end {
            return String(text[start...end])
        }
        return text
    }
    private static func requireNumber(in dict: [String: Any], keys: [String], label: String) throws -> Double {
        for key in keys {
            guard let raw = dict[key] else { continue }
            if let number = raw as? NSNumber {
                if CFGetTypeID(number) == CFBooleanGetTypeID() {
                    throw GeminiNutritionParserError.missingField(label)
                }
                return number.doubleValue
            }
            if let string = raw as? String,
               let parsed = Double(string.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")) {
                return parsed
            }
            throw GeminiNutritionParserError.missingField(label)
        }
        throw GeminiNutritionParserError.missingField(label)
    }
    private static func round1(_ value: Double) -> Double {
        (value * 10.0).rounded() / 10.0
    }
}
