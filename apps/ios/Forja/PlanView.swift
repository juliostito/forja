import SwiftUI
import UIKit

struct PlanView: View {
    @EnvironmentObject private var store: ForjaStore

    private let weekRows: [(day: String, session: String, detail: String)] = [
        ("Lunes", "Upper A", "Empuje + tirón horizontal"),
        ("Martes", "Lower A", "Sentadilla + bisagra de cadera"),
        ("Miércoles", "Descanso activo", "Caminar 20–30 min + Big 3 de McGill"),
        ("Jueves", "Upper B", "Hombros + espalda"),
        ("Viernes", "Lower B", "Unilateral + core McGill"),
        ("Sábado", "Descanso activo", "Caminar y movilidad"),
        ("Domingo", "Descanso + revisión", "Peso promedio de 2 semanas y marcas")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    phaseCard
                    weekCard
                    ForEach(SessionType.allCases, id: \.self) { type in
                        PlanSessionCard(type: type)
                    }
                    progressionCard
                    lumbarCard
                    ProfileEditorCard()
                    footerCard
                }
                .padding(16)
            }
            .background(ForjaTheme.page.ignoresSafeArea())
            .navigationTitle("Plan")
        }
    }

    private var phaseCard: some View {
        let phase = store.currentPhase
        let startTitle = Formatting.dayTitle(DayKey.string(from: store.profile.startDate, calendar: store.calendar), calendar: store.calendar)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Tu plan ahora")
                .font(.headline)
            Text(phase.label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(phase.isDeload ? ForjaTheme.blue : ForjaTheme.accent)
            Text("Semana \(phase.totalWeek) del plan · empezó el \(startTitle) · esta semana \(store.weekCount())/4 sesiones.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("Fase 1 (semanas 1–8): base, mismas variantes. Semana 9: descarga. Fase 2 (semanas 10–17): variantes más exigentes; semana 18: descarga. Después se repiten bloques de 8 semanas + 1 de descarga.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("Referencia de ciclo de 12 semanas (no activo en PlanEngine aún): descargas en semanas 6 y 12; pruebas de fuerza en semanas 4, 8 y 12.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .forjaCard()
    }

    private var weekCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Semana tipo")
                .font(.headline)
            ForEach(0..<weekRows.count, id: \.self) { index in
                let row = weekRows[index]
                let isRest = row.session.contains("Descanso")
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(row.day)
                        .font(.caption.weight(.semibold))
                        .frame(width: 82, alignment: .leading)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(row.session)
                            .font(.subheadline.weight(isRest ? .regular : .semibold))
                            .foregroundStyle(isRest ? Color.secondary : Color.primary)
                        Text(row.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .forjaCard()
    }

    private var progressionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Progresión y equipo")
                .font(.headline)
            bullet("Doble progresión: cuando completas todas las series planificadas en el tope del rango con buena técnica, subes +1,25 kg (redondeado a tus discos). Si no, repites el peso y buscas +1 repetición en al menos una serie.")
            bullet("En la semana de descarga haces la mitad de las series (mínimo 1) con la misma técnica.")
            bullet("Sin subida posible: progresa con tempo de 4 s, pausa de 2 s abajo, reps 1½ o variante unilateral.")
            bullet("Tus mancuernas: mango de 1,5 kg; discos 4×2,5 kg, 6×2 kg y 6×1,25 kg; máximo 8 discos por mango. Cargas armables: hasta \(Exercise.formatKg(DumbbellAssembly.maxWeight(for: .pair))) kg por mancuerna en par y \(Exercise.formatKg(DumbbellAssembly.maxWeight(for: .single))) kg con una.")
            bullet("Calibración: una serie al fallo con carga de prueba; 1RM por Epley (peso × (1 + reps/30)) y carga sugerida al tope de tu rango, redondeada al armado.")
        }
        .forjaCard()
    }

    private var lumbarCard: some View {
        let text = CoachContent.topics(
            why: store.profile.why,
            proteinTarget: store.targets.prot,
            stepsGoal: store.stepsGoal
        ).first { $0.question == "Me molesta la espalda" }?.answer ?? ""
        return VStack(alignment: .leading, spacing: 8) {
            Text("Reglas lumbares")
                .font(.headline)
            Text(text)
                .font(.footnote)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Regla de oro: el dolor lumbar de una serie se anota de 0 a 10. Hasta 3/10 que no empeora al día siguiente es aceptable; más de 3 es señal de cambio.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .forjaCard()
    }

    private var footerCard: some View {
        Text("Los recordatorios y avisos diarios siguen funcionando en la PWA. Esta app nativa no envía notificaciones push y no lee HealthKit: los datos de Salud se pegan desde el atajo.")
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("•")
                .foregroundStyle(ForjaTheme.accent)
            Text(text)
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct PlanSessionCard: View {
    @EnvironmentObject private var store: ForjaStore
    let type: SessionType
    @State private var expanded = false

    private var planned: [PlannedExercise] {
        store.plannedExercises(for: type)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(type.name)
                        .font(.headline)
                    Text(type.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("~\(type.minutes) min")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            DisclosureGroup(isExpanded: $expanded) {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(planned) { item in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(item.exercise.name)
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                Text("\(item.plannedSets) × \(item.exercise.repLow)-\(item.exercise.repHigh) \(item.exercise.unitLabel)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            Text("Tempo \(item.exercise.tempoDisplay) · inicio \(item.exercise.loadLabel)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(item.exercise.cue)
                                .font(.caption)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Alerta lumbar: \(item.exercise.lumbarAlert)")
                                .font(.caption)
                                .foregroundStyle(ForjaTheme.red)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Alternativa: \(item.exercise.alternative)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Divider()
                    }
                }
                .padding(.top, 8)
            } label: {
                Text(expanded ? "Ocultar ejercicios" : "Ver ejercicios (\(planned.count))")
                    .font(.caption.weight(.semibold))
            }

            if type == .minimal {
                Text("Para días difíciles: cuenta para la racha y no cambia de variante en Fase 2.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .forjaCard()
    }
}

struct ProfileEditorCard: View {
    @EnvironmentObject private var store: ForjaStore

    @State private var loaded = false
    @State private var ageText = ""
    @State private var heightText = ""
    @State private var weightText = ""
    @State private var sex = "m"
    @State private var timeText = "07:00"
    @State private var why = ""
    @State private var penalty = ""
    @State private var message: String?
    @State private var isError = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ajustes del perfil")
                .font(.headline)
            Text("Estos datos calculan calorías, proteína, pasos y la fecha de inicio de tus fases.")
                .font(.caption)
                .foregroundStyle(.secondary)

            field("Edad", text: $ageText, keyboard: .numberPad)
            field("Estatura (cm)", text: $heightText, keyboard: .decimalPad)
            field("Peso inicial (kg)", text: $weightText, keyboard: .decimalPad)

            VStack(alignment: .leading, spacing: 4) {
                Text("Sexo para el cálculo")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker("Sexo", selection: $sex) {
                    Text("Hombre").tag("m")
                    Text("Mujer").tag("f")
                }
                .pickerStyle(.segmented)
            }

            field("Hora de entreno (HH:mm)", text: $timeText, keyboard: .numbersAndPunctuation)
            field("Tu porqué", text: $why, keyboard: .default)
            field("Si fallas, ¿qué pasa?", text: $penalty, keyboard: .default)

            Button {
                save()
            } label: {
                Label("Guardar perfil", systemImage: "checkmark.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(ForjaTheme.accent)

            if let message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(isError ? ForjaTheme.red : ForjaTheme.green)
            }

            Text("Inicio del plan: \(Formatting.dayTitle(DayKey.string(from: store.profile.startDate, calendar: store.calendar), calendar: store.calendar)). Para reiniciar el plan se edita la fecha de inicio si hiciera falta.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .forjaCard()
        .onAppear {
            guard !loaded else { return }
            ageText = String(store.profile.age)
            heightText = Exercise.formatKg(store.profile.height)
            weightText = Exercise.formatKg(store.profile.startWeight)
            sex = store.profile.sex
            timeText = store.profile.trainTime
            why = store.profile.why
            penalty = store.profile.penalty
            loaded = true
        }
    }

    private func field(_ title: String, text: Binding<String>, keyboard: UIKeyboardType) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField(title, text: text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .default ? .sentences : .never)
                .autocorrectionDisabled(keyboard != .default)
                .padding(10)
                .background(Color(uiColor: .tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private func save() {
        guard let age = Formatting.parseInt(ageText), (14...100).contains(age) else {
            isError = true
            message = "Escribe una edad entre 14 y 100."
            return
        }
        guard let height = Formatting.parseDecimal(heightText), height >= 120, height <= 230 else {
            isError = true
            message = "Escribe una estatura entre 120 y 230 cm."
            return
        }
        guard let weight = Formatting.parseDecimal(weightText), weight > 30, weight < 300 else {
            isError = true
            message = "Escribe un peso inicial entre 30 y 300 kg."
            return
        }
        guard Formatting.isValidTime(timeText) else {
            isError = true
            message = "La hora debe tener formato HH:mm, por ejemplo 07:00."
            return
        }
        var updated = store.profile
        updated.age = age
        updated.height = height
        updated.startWeight = weight
        updated.sex = sex
        updated.trainTime = timeText
        updated.why = why.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.penalty = penalty.trimmingCharacters(in: .whitespacesAndNewlines)
        if store.saveProfile(updated) {
            isError = false
            message = "Perfil guardado."
        } else {
            isError = true
            message = store.lastMessage ?? "No se pudo guardar el perfil."
        }
    }
}

#Preview {
    PlanView()
        .environmentObject(ForjaStore(repository: InMemoryRepository()))
}
