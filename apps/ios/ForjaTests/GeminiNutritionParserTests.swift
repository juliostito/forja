import XCTest
@testable import Forja

final class GeminiNutritionParserTests: XCTestCase {
    func testParseValidJSONWithMarkdownFences() throws {
        let raw = """
        ```json
        {
          "nombre": "Huevos revueltos",
          "porción_g": 180,
          "kcal": 260,
          "proteína_g": 18.5,
          "carbohidratos_g": 2.0,
          "grasa_g": 19.0,
          "fibra_g": 0.0,
          "confianza": 0.88
        }
        ```
        """
        let result = try GeminiNutritionParser.parse(raw)
        XCTAssertEqual(result.name, "Huevos revueltos")
        XCTAssertEqual(result.portionG, 180, accuracy: 0.0001)
        XCTAssertEqual(result.kcal, 260, accuracy: 0.0001)
        XCTAssertEqual(result.proteinG, 18.5, accuracy: 0.0001)
        XCTAssertEqual(result.confidence, 0.88, accuracy: 0.0001)
    }

    func testParseRejectsInvalidConfidence() {
        let raw = """
        {"nombre":"Avena","porción_g":80,"kcal":300,"proteína_g":10,"carbohidratos_g":50,"grasa_g":5,"fibra_g":6,"confianza":1.5}
        """
        XCTAssertThrowsError(try GeminiNutritionParser.parse(raw))
    }
}
