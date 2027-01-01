import Foundation

struct CoachTopic: Identifiable, Equatable, Sendable {
    var id: String { question }
    let question: String
    let answer: String
}

/// Textos fijos del Coach de la PWA (`TOPICS` de `src/extras.js`). En esta fase no hay IA:
/// la pestaña Coach solo muestra estas respuestas y la revisión semanal local.
enum CoachContent {
    static let disclaimer = "Respuestas fijas de Forja. Sin IA ni conexión en esta fase."

    static func topics(why: String, proteinTarget: Int, stepsGoal: Int) -> [CoachTopic] {
        let whyText = why.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "escríbelo en el contrato"
            : why.trimmingCharacters(in: .whitespacesAndNewlines)
        return [
            CoachTopic(
                question: "Hoy no tengo ganas",
                answer: """
                Pacto de 2 minutos: ponte las zapatillas y haz solo el calentamiento. Si después de eso quieres parar, para. Casi nunca pasa.

                Si el día está difícil, haz la versión mínima de 15 min: cuenta para la racha.

                Tu porqué: “\(whyText)”.

                No entrenas porque tengas ganas. Entrenas porque eres alguien que entrena. Las ganas llegan a los 5 minutos.
                """
            ),
            CoachTopic(
                question: "Me molesta la espalda",
                answer: """
                Semáforo: 0–3/10 que no empeora al día siguiente → sigue. Más de 3 → cambia el ejercicio hoy:
                • Peso muerto rumano → Hip thrust o puente de glúteo.
                • Sentadilla split / búlgara → Sentadilla isométrica en la pared.
                • Sentadilla goblet → misma, pero a una banca más alta (cojín encima) y sin peso.
                • Press de hombro → Floor press.
                • Remo a una mano → Remo con pecho apoyado.
                Haz el Big 3 de McGill todos los días y camina 20–30 min.
                Consulta a un médico si el dolor baja por la pierna, hay hormigueo, debilidad, o no mejora en 2 semanas.
                """
            ),
            CoachTopic(
                question: "No bajo de peso",
                answer: """
                1) Mira el promedio de 2 semanas, no un día (el agua mueve 1–2 kg).
                2) ¿Llegas a \(proteinTarget) g de proteína y \(spanishNumber(stepsGoal)) pasos?
                3) Calorías líquidas: bebidas, jugos, alcohol, café con azúcar.
                4) Fines de semana: suelen borrar el déficit de la semana.
                5) Si todo eso está bien y 2 semanas no baja: quita ~150 kcal al día (una marraqueta o una cucharada de aceite menos).
                6) Duerme 7+ h: dormir poco sube el hambre.
                """
            ),
            CoachTopic(
                question: "Tengo hambre todo el día",
                answer: """
                • Proteína en cada comida (2 palmas).
                • Medio plato de verduras en almuerzo y cena: volumen con pocas calorías.
                • Agua: un vaso antes de cada comida.
                • Fibra: legumbres 2–3 veces por semana, avena, fruta entera (no jugo).
                • Come despacio, 15–20 min por plato.
                • Colaciones con proteína: yogur proteico, huevo duro, quesillo.
                """
            ),
            CoachTopic(
                question: "Voy a comer fuera / carrete",
                answer: """
                • Elige primero la proteína (pollo, carne, pescado) y pide ensalada de acompañamiento.
                • Un solo carbohidrato: o pan, o papas, o postre.
                • Alcohol: máximo 2 tragos, intercala con agua, evita bebidas azucaradas como mezcla.
                • Al día siguiente no compenses dejando de comer: vuelve al plan normal y camina.
                • Un mal día no es un mal mes.
                """
            ),
            CoachTopic(
                question: "Estoy de viaje / sin equipo",
                answer: """
                Circuito de 20 min, 4 vueltas, 45 s trabajo / 15 s pausa:
                1. Flexiones inclinadas (cama o mesa)
                2. Sentadilla a una silla
                3. Remo con mochila con libros
                4. Puente de glúteo
                5. Bird dog
                Y camina todo lo que puedas: el viaje no es excusa para la racha.
                """
            ),
            CoachTopic(
                question: "Me estanqué en un ejercicio",
                answer: """
                Con mancuernas livianas, el peso no es la única palanca:
                • Baja en 4 s y haz pausa de 2 s abajo.
                • Reps 1½ (baja, sube media, baja, sube completo).
                • Versión a una pierna o un brazo.
                • Acorta el descanso a 60 s.
                • Si llevas 3 sesiones sin mejorar nada, revisa el sueño y la comida; en la semana de descarga se recupera la fuerza.
                """
            ),
            CoachTopic(
                question: "Me duele todo (agujetas)",
                answer: """
                Es normal las primeras 2–3 semanas y baja rápido.
                • Entrena igual, con menos series o menos peso: el movimiento las alivia.
                • Camina 20–30 min y toma agua.
                • Duerme bien y come tu proteína.
                • Agujetas ≠ lesión: un dolor agudo, localizado o en la articulación sí es para parar.
                """
            )
        ]
    }

    /// Separador de miles con punto, como `toLocaleString("es-CL")` (6000 -> "6.000").
    static func spanishNumber(_ value: Int) -> String {
        let sign = value < 0 ? "-" : ""
        let digits = Array(String(abs(value)))
        var result = ""
        for (index, digit) in digits.enumerated() {
            if index > 0 && (digits.count - index) % 3 == 0 { result.append(".") }
            result.append(digit)
        }
        return sign + result
    }
}
