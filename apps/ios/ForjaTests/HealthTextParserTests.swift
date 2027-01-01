import XCTest
@testable import Forja

final class HealthTextParserTests: XCTestCase {
    func testParsesFullStandardText() {
        let text = "FORJA;pasos=8123;kcal=512;ejercicio=34;fcr=62;peso=103,2;sueno=7,1"
        let h = HealthTextParser.parse(text)
        XCTAssertEqual(h?.steps, 8123)
        XCTAssertEqual(h?.kcal, 512)
        XCTAssertEqual(h?.exMin, 34)
        XCTAssertEqual(h?.rhr, 62)
        XCTAssertEqual(h?.weight ?? 0, 103.2, accuracy: 0.0001)
        XCTAssertEqual(h?.sleep ?? 0, 7.1, accuracy: 0.0001)
        XCTAssertEqual(h, HealthMetrics(steps: 8123, kcal: 512, exMin: 34, rhr: 62, weight: 103.2, sleep: 7.1))
        XCTAssertTrue(h?.hasAnyValue == true)
    }

    func testMissingValuesStayNil() {
        let h = HealthTextParser.parse("FORJA;pasos=5000;peso=80,4")
        XCTAssertEqual(h?.steps, 5000)
        XCTAssertNil(h?.kcal)
        XCTAssertNil(h?.exMin)
        XCTAssertNil(h?.rhr)
        XCTAssertEqual(h?.weight ?? 0, 80.4, accuracy: 0.0001)
        XCTAssertNil(h?.sleep)
    }

    func testRequiresForjaToken() {
        XCTAssertNil(HealthTextParser.parse("pasos=8123;kcal=512"))
        XCTAssertNil(HealthTextParser.parse(""))
        XCTAssertNil(HealthTextParser.parse(nil))
        XCTAssertNil(HealthTextParser.parse("FORJA"))
        XCTAssertNil(HealthTextParser.parse("FORJA;foo=1;bar=2"))
        // La marca no distingue mayúsculas.
        XCTAssertEqual(HealthTextParser.parse("forja;pasos=10")?.steps, 10)
        XCTAssertEqual(HealthTextParser.parse("texto antes Forja;pasos=10")?.steps, 10)
    }

    func testThousandsWithDotsAndDecimalsWithComma() {
        XCTAssertEqual(HealthTextParser.parse("FORJA;pasos=12.345")?.steps, 12345)
        XCTAssertEqual(HealthTextParser.parse("FORJA;kcal=1.234")?.kcal, 1234)
        // Decimal con punto cuando la clave no es entera: 103.2 -> 103,2.
        XCTAssertEqual(HealthTextParser.parse("FORJA;peso=103.2")?.weight ?? 0, 103.2, accuracy: 0.0001)
        // Entero con decimal: Math.round(8123.5) = 8124.
        XCTAssertEqual(HealthTextParser.parse("FORJA;pasos=8123.5")?.steps, 8124)
        // Decimal con coma: 103,25 -> 103,3 (Math.round(1032.5) / 10).
        XCTAssertEqual(HealthTextParser.parse("FORJA;peso=103,25")?.weight ?? 0, 103.3, accuracy: 0.0001)
        // Punto de miles y coma decimal a la vez.
        XCTAssertEqual(HealthTextParser.parse("FORJA;peso=1.234,5")?.weight ?? 0, 1234.5, accuracy: 0.0001)
        XCTAssertEqual(HealthTextParser.parse("FORJA;peso=103,2.5")?.weight ?? 0, 103.3, accuracy: 0.0001)
        // Patrones raros que parseFloat acepta como prefijo.
        XCTAssertEqual(HealthTextParser.parse("FORJA;peso=1.2.3")?.weight ?? 0, 1.2, accuracy: 0.0001)
        XCTAssertEqual(HealthTextParser.parse("FORJA;peso=1,2,3")?.weight ?? 0, 1.2, accuracy: 0.0001)
    }

    func testSleepKeyWithAccentAndPriority() {
        XCTAssertEqual(HealthTextParser.parse("FORJA;sueño=7,5")?.sleep ?? 0, 7.5, accuracy: 0.0001)
        XCTAssertEqual(HealthTextParser.parse("FORJA;SUEÑO=6,5")?.sleep ?? 0, 6.5, accuracy: 0.0001)
        // Igual que la PWA: "sueno" tiene prioridad sobre "sueño".
        XCTAssertEqual(HealthTextParser.parse("FORJA;sueno=6;sueño=8")?.sleep ?? 0, 6.0, accuracy: 0.0001)
        XCTAssertEqual(HealthTextParser.parse("FORJA;sueño=8;sueno=6")?.sleep ?? 0, 6.0, accuracy: 0.0001)
    }

    func testSeparatorsWhitespaceAndColon() {
        let text = "FORJA\npasos: 9.000 | fcr : 58\n  peso = 82,5  ; ejercicio=40\nsueno=7"
        let h = HealthTextParser.parse(text)
        XCTAssertEqual(h?.steps, 9000)
        XCTAssertEqual(h?.rhr, 58)
        XCTAssertEqual(h?.weight ?? 0, 82.5, accuracy: 0.0001)
        XCTAssertEqual(h?.exMin, 40)
        XCTAssertEqual(h?.sleep ?? 0, 7, accuracy: 0.0001)
    }

    func testCarriageReturnInsideValueRejectedLikePWARegex() {
        // La PWA separa por ; \n |, así que un \r\n deja el \r dentro del valor y
        // /(.+)$/ (sin flag m) no lo acepta; el campo se pierde, los demás siguen.
        let h = HealthTextParser.parse("FORJA\r\npasos=9000\r\nfcr=58\r\npeso=82,5")
        XCTAssertNil(h?.steps)
        XCTAssertNil(h?.rhr)
        // El último campo no lleva \r final, así que sí se conserva.
        XCTAssertEqual(h?.weight ?? 0, 82.5, accuracy: 0.0001)
        // En cambio el \r junto al separador sí lo consume \s*.
        XCTAssertEqual(HealthTextParser.parse("FORJA;fcr=\r58")?.rhr, 58)
        XCTAssertEqual(HealthTextParser.parse("FORJA;\rpasos=10")?.steps, 10)
    }

    func testKeysAreCaseInsensitiveAndOnlyLetters() {
        let h = HealthTextParser.parse("FORJA;PASOS=5000;Peso=80,4;Kcal=100")
        XCTAssertEqual(h?.steps, 5000)
        XCTAssertEqual(h?.weight ?? 0, 80.4, accuracy: 0.0001)
        XCTAssertEqual(h?.kcal, 100)
        // Clave con dígito no coincide con el patrón de la PWA.
        XCTAssertNil(HealthTextParser.parse("FORJA;pasos2=5000"))
        XCTAssertNil(HealthTextParser.parse("FORJA;pasos x=5000"))
    }

    func testUnitsAndGarbageAreStrippedLikeHnum() {
        XCTAssertEqual(HealthTextParser.parse("FORJA;pasos=8.123 pasos")?.steps, 8123)
        XCTAssertEqual(HealthTextParser.parse("FORJA;peso=103,2 kg")?.weight ?? 0, 103.2, accuracy: 0.0001)
        XCTAssertEqual(HealthTextParser.parse("FORJA;fcr=62 lpm")?.rhr, 62)
        // Signos y letras se eliminan antes de parsear (la PWA no maneja negativos).
        XCTAssertEqual(HealthTextParser.parse("FORJA;peso=-5")?.weight ?? 0, 5.0, accuracy: 0.0001)
        XCTAssertNil(HealthTextParser.parse("FORJA;kcal=abc;pasos=10")?.kcal)
        XCTAssertEqual(HealthTextParser.parse("FORJA;kcal=abc;pasos=10")?.steps, 10)
    }

    func testMultipleValuesOnlyCountsNonNull() {
        let h = HealthTextParser.parse("FORJA;pasos=;kcal=;peso=;sueno=;fcr=abc")
        XCTAssertNil(h)
        XCTAssertFalse(HealthMetrics().hasAnyValue)
        XCTAssertTrue(HealthMetrics(steps: 0).hasAnyValue)
    }

    func testOutOfRangeIntegerDoesNotCrash() {
        XCTAssertNil(HealthTextParser.parse("FORJA;pasos=999999999999999999999999999999")?.steps)
    }

    func testHealthMetricsCodableRoundTrip() throws {
        let metrics = HealthMetrics(steps: 8123, kcal: 512, exMin: 34, rhr: 62, weight: 103.2, sleep: 7.1)
        let data = try JSONEncoder().encode(metrics)
        let decoded = try JSONDecoder().decode(HealthMetrics.self, from: data)
        XCTAssertEqual(decoded, metrics)
    }
}
