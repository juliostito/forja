import XCTest
@testable import Forja

final class CoachContentTests: XCTestCase {
    private let questions = [
        "Hoy no tengo ganas",
        "Me molesta la espalda",
        "No bajo de peso",
        "Tengo hambre todo el día",
        "Voy a comer fuera / carrete",
        "Estoy de viaje / sin equipo",
        "Me estanqué en un ejercicio",
        "Me duele todo (agujetas)"
    ]

    func testHasTheEightFixedTopicsInOrder() {
        let topics = CoachContent.topics(why: "", proteinTarget: 145, stepsGoal: 6000)
        XCTAssertEqual(topics.map(\.question), questions)
        XCTAssertEqual(topics.count, 8)
        for topic in topics {
            XCTAssertFalse(topic.answer.isEmpty, topic.question)
            XCTAssertEqual(topic.id, topic.question)
        }
        XCTAssertFalse(CoachContent.disclaimer.isEmpty)
        // No debe quedar ningún marcador sin sustituir.
        for topic in topics {
            XCTAssertFalse(topic.answer.contains("\\("), topic.question)
        }
    }

    func testWhyIsInterpolatedOrFallsBackToContractText() {
        let withoutWhy = CoachContent.topics(why: "   ", proteinTarget: 145, stepsGoal: 6000)
        XCTAssertTrue(withoutWhy[0].answer.contains("Tu porqué: “escríbelo en el contrato”."))

        let withWhy = CoachContent.topics(why: "subir escaleras sin ahogarme", proteinTarget: 145, stepsGoal: 6000)
        XCTAssertTrue(withWhy[0].answer.contains("Tu porqué: “subir escaleras sin ahogarme”."))
        XCTAssertFalse(withWhy[0].answer.contains("escríbelo en el contrato"))
        XCTAssertTrue(withWhy[0].answer.contains("No entrenas porque tengas ganas."))
    }

    func testProteinAndStepsAreInterpolatedInWeightTopic() {
        let low = CoachContent.topics(why: "", proteinTarget: 145, stepsGoal: 6000)
        XCTAssertTrue(low[2].answer.contains("¿Llegas a 145 g de proteína y 6.000 pasos?"))
        XCTAssertTrue(low[2].answer.contains("Mira el promedio de 2 semanas"))

        let high = CoachContent.topics(why: "", proteinTarget: 160, stepsGoal: 10000)
        XCTAssertTrue(high[2].answer.contains("¿Llegas a 160 g de proteína y 10.000 pasos?"))
        // Otros temas no dependen de esos números.
        XCTAssertTrue(high[1].answer.contains("Semáforo: 0–3/10"))
        XCTAssertTrue(high[5].answer.contains("Circuito de 20 min"))
    }

    func testSpanishNumberGrouping() {
        XCTAssertEqual(CoachContent.spanishNumber(0), "0")
        XCTAssertEqual(CoachContent.spanishNumber(999), "999")
        XCTAssertEqual(CoachContent.spanishNumber(1000), "1.000")
        XCTAssertEqual(CoachContent.spanishNumber(6000), "6.000")
        XCTAssertEqual(CoachContent.spanishNumber(10000), "10.000")
        XCTAssertEqual(CoachContent.spanishNumber(1234567), "1.234.567")
        XCTAssertEqual(CoachContent.spanishNumber(-1234), "-1.234")
    }
}
