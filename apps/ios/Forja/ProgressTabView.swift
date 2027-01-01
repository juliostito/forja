import SwiftUI
import UIKit

struct ProgressTabView: View {
    @EnvironmentObject private var store: ForjaStore
    @EnvironmentObject private var nutrition: NutritionStore
    @State private var weightText = ""
    @State private var weightMessage: String?
    @State private var weightError = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    reportLinks
                    statsGrid
                    weightCard
                    targetsCard
                    CalibrationCard()
                    milestonesCard
                    recordsCard
                    historyCard
                }
                .padding(16)
            }
            .background(ForjaTheme.page.ignoresSafeArea())
            .navigationTitle("Progreso")
        }
    }

    private var reportLinks: some View {
        VStack(alignment: .leading, spacing: 10) {
            NavigationLink {
                WeeklySummaryView(forjaStore: store, nutritionStore: nutrition)
            } label: {
                Label("Resumen semanal: volumen, peso y proteína", systemImage: "calendar.badge.clock")
            }
            NavigationLink {
                RecalibrationView(store: store)
            } label: {
                Label("Recalibración cada 4 semanas", systemImage: "gauge.with.dots.needle.33percent")
            }
        }
        .font(.subheadline.weight(.semibold))
        .forjaCard()
    }

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatBox(title: "Racha", value: "\(store.streak())", detail: "días seguidos de entreno", color: ForjaTheme.green)
            StatBox(title: "Esta semana", value: "\(store.weekCount())/4", detail: "sesiones de lunes a domingo", color: ForjaTheme.blue)
            StatBox(title: "Sesiones", value: "\(store.sessionsDone)", detail: "días con registro")
            StatBox(title: "Peso actual", value: Formatting.kg(store.latestWeight()), detail: "último peso guardado")
        }
    }

    private var weightCard: some View {
        let entries = store.sortedWeights
        return VStack(alignment: .leading, spacing: 12) {
            Text("Peso corporal")
                .font(.headline)
            HStack(spacing: 10) {
                TextField("Nuevo peso (kg), ej. 103,2", text: $weightText)
                    .keyboardType(.decimalPad)
                    .padding(10)
                    .background(Color(uiColor: .tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                Button("Guardar") {
                    saveWeightFromField()
                }
                .buttonStyle(.borderedProminent)
                .tint(ForjaTheme.accent)
            }
            if let weightMessage {
                Text(weightMessage)
                    .font(.footnote)
                    .foregroundStyle(weightError ? ForjaTheme.red : ForjaTheme.green)
            }
            if entries.count >= 2 {
                WeightSparkline(values: entries.map(\.kg))
                trendText(entries)
            }
            if entries.isEmpty {
                Text("Aún no registras tu peso. Guarda uno al día, en lo posible a la misma hora (en ayunas).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(entries.reversed().prefix(14))) { entry in
                        HStack {
                            Text(Formatting.dayTitle(entry.dayKey, calendar: store.calendar))
                                .font(.subheadline)
                            Spacer()
                            Text(Formatting.kg(entry.kg))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                            Button(role: .destructive) {
                                store.deleteWeight(dayKey: entry.dayKey)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.footnote)
                            }
                            .buttonStyle(.borderless)
                        }
                        .padding(.vertical, 6)
                        Divider()
                    }
                }
            }
        }
        .forjaCard()
    }

    private func trendText(_ entries: [WeightEntry]) -> some View {
        guard let first = entries.first, let last = entries.last else { return Text("") }
        let delta = last.kg - first.kg
        let sign = delta > 0 ? "+" : ""
        let deltaText = "\(sign)\(Formatting.oneDecimal(delta)) kg"
        return Text("Desde el \(Formatting.dayTitle(first.dayKey, calendar: store.calendar)) (\(Exercise.formatKg(first.kg)) kg): \(deltaText). Lo que importa es el promedio de 2 semanas.")
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    private var targetsCard: some View {
        let t = store.targets
        return VStack(alignment: .leading, spacing: 10) {
            Text("Objetivos diarios")
                .font(.headline)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 10) {
                targetCell("Calorías", "\(t.kcal) kcal")
                targetCell("Proteína", "\(t.prot) g")
                targetCell("Grasas", "\(t.fat) g")
                targetCell("Carbohidratos", "\(t.carbs) g")
                targetCell("Agua", "\(t.water) L")
                targetCell("Fibra", "\(t.fiber) g")
                targetCell("Pasos", CoachContent.spanishNumber(store.stepsGoal))
                targetCell("Gasto estimado", "\(t.tdee) kcal")
            }
            Text("Calculados con Mifflin-St Jeor según tu perfil y tu último peso (metabolismo basal ~\(t.bmr) kcal).")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .forjaCard()
    }

    private func targetCell(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
    }

    private var milestones: [Milestone] {
        [
            Milestone(count: 1, title: "Primera sesión", icon: "flag.checkered"),
            Milestone(count: 5, title: "Constancia", icon: "flame.fill"),
            Milestone(count: 10, title: "Diez sesiones", icon: "bolt.fill"),
            Milestone(count: 25, title: "Veinticinco", icon: "medal.fill"),
            Milestone(count: 50, title: "Cincuenta", icon: "trophy.fill"),
            Milestone(count: 100, title: "Leyenda", icon: "crown.fill")
        ]
    }

    private var milestonesCard: some View {
        let done = store.sessionsDone
        return VStack(alignment: .leading, spacing: 10) {
            Text("Medallas")
                .font(.headline)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(milestones) { milestone in
                    let achieved = done >= milestone.count
                    VStack(spacing: 4) {
                        Image(systemName: milestone.icon)
                            .font(.title2)
                            .foregroundStyle(achieved ? ForjaTheme.accent : Color.secondary.opacity(0.5))
                        Text(milestone.title)
                            .font(.caption2.weight(.semibold))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(achieved ? .primary : .secondary)
                        Text("\(milestone.count) sesiones")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        (achieved ? ForjaTheme.accent.opacity(0.12) : Color(uiColor: .tertiarySystemGroupedBackground)),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                }
            }
        }
        .forjaCard()
    }

    private var recordsCard: some View {
        let prs = store.personalRecords
        return VStack(alignment: .leading, spacing: 10) {
            Text("Mejores marcas")
                .font(.headline)
            if prs.isEmpty {
                Text("Cuando registres series aparecerán aquí tus mejores marcas por ejercicio.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(prs) { record in
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(record.exercise.name)
                                    .font(.subheadline)
                                Text(Formatting.dayTitle(record.dayKey, calendar: store.calendar))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(recordValue(record))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                        }
                        .padding(.vertical, 6)
                        Divider()
                    }
                }
            }
        }
        .forjaCard()
    }

    private func recordValue(_ record: PersonalRecord) -> String {
        switch record.exercise.unit {
        case .kg:
            return "\(Exercise.formatKg(record.weight)) kg × \(record.reps)"
        case .seconds:
            return "\(record.reps) s"
        case .bodyweight:
            return "\(record.reps) reps"
        }
    }

    private var historyCard: some View {
        let keys = store.days.keys.sorted(by: >)
        return VStack(alignment: .leading, spacing: 10) {
            Text("Historial")
                .font(.headline)
            if keys.isEmpty {
                Text("Todavía no hay días con series registradas.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(keys.prefix(30)), id: \.self) { key in
                        NavigationLink {
                            HistoryDayView(dayKey: key)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(Formatting.dayTitle(key, calendar: store.calendar))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text(store.record(for: key)?.sessionType?.name ?? "Entreno")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(store.record(for: key)?.sets.count ?? 0) series")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 8)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
                }
                if keys.count > 30 {
                    Text("Mostrando los últimos 30 días.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .forjaCard()
    }

    private func saveWeightFromField() {
        guard let value = Formatting.parseDecimal(weightText), value > 30, value < 300 else {
            weightError = true
            weightMessage = "Escribe un peso válido en kg (entre 30 y 300), por ejemplo 103,2."
            return
        }
        if store.saveWeight(kg: value) {
            weightError = false
            weightMessage = "Peso guardado para hoy: \(Formatting.kg(store.latestWeight()))."
            weightText = ""
        } else {
            weightError = true
            weightMessage = store.lastMessage ?? "No se pudo guardar el peso."
        }
    }
}

struct Milestone: Identifiable {
    var id: Int { count }
    let count: Int
    let title: String
    let icon: String
}

struct WeightSparkline: View {
    let values: [Double]

    var body: some View {
        GeometryReader { geo in
            sparkline(size: geo.size)
        }
        .frame(height: 90)
    }

    private func sparkline(size: CGSize) -> AnyView {
        guard values.count >= 2, let minV = values.min(), let maxV = values.max() else {
            return AnyView(EmptyView())
        }
        let span = max(maxV - minV, 0.1)
        let stepX = size.width / CGFloat(max(1, values.count - 1))
        var path = Path()
        for (index, value) in values.enumerated() {
            let x = CGFloat(index) * stepX
            let y = size.height * (1 - CGFloat((value - minV) / span))
            if index == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        return AnyView(
            path.stroke(ForjaTheme.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        )
    }
}

struct CalibrationCard: View {
    @EnvironmentObject private var store: ForjaStore
    @State private var exerciseID = "press"
    @State private var weightText = ""
    @State private var reps = 10
    @State private var resultText: String?
    @State private var resultError = false
    @State private var loaded = false

    private var selectedExercise: Exercise {
        ExerciseCatalog.exercise(exerciseID) ?? ExerciseCatalog.require("press")
    }

    private var savedCalibrations: [CalibrationRecord] {
        store.calibrations.values.sorted { $0.exerciseID < $1.exerciseID }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Calibración de fuerza (1RM)")
                .font(.headline)
            Text("Haz una serie hasta el fallo con una carga de prueba. Con Epley estimamos tu 1RM y te damos una carga sugerida para el tope de tu rango, ya redondeada a tus discos.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Picker("Ejercicio", selection: $exerciseID) {
                ForEach(store.calibratedExercises) { exercise in
                    Text(exercise.name).tag(exercise.id)
                }
            }
            .pickerStyle(.menu)

            Text("Objetivo de \(selectedExercise.name): \(selectedExercise.sets) × \(selectedExercise.repLow)-\(selectedExercise.repHigh) reps. La carga sugerida apunta a \(selectedExercise.repHigh) reps.")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                TextField("Carga de prueba (kg)", text: $weightText)
                    .keyboardType(.decimalPad)
                    .padding(10)
                    .background(Color(uiColor: .tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                Button("Calibrar 1RM") {
                    calibrate()
                }
                .buttonStyle(.borderedProminent)
                .tint(ForjaTheme.accent)
            }

            Stepper("Reps al fallo: \(reps)", value: $reps, in: 1...30)
                .monospacedDigit()

            if let resultText {
                Text(resultText)
                    .font(.footnote)
                    .foregroundStyle(resultError ? ForjaTheme.red : ForjaTheme.green)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !savedCalibrations.isEmpty {
                Divider()
                Text("Tus calibraciones")
                    .font(.subheadline.weight(.semibold))
                ForEach(savedCalibrations) { record in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ExerciseCatalog.exercise(record.exerciseID)?.name ?? record.exerciseID)
                            .font(.footnote.weight(.semibold))
                        Text("Prueba \(Formatting.kg(record.testWeight)) × \(record.testReps) → 1RM ~\(Formatting.kg(record.estimatedOneRM)) · carga \(Formatting.kg(record.suggestedLoad))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Actualizado \(Formatting.dayTitle(for: record.updatedAt))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .forjaCard()
        .onAppear {
            guard !loaded else { return }
            weightText = selectedExercise.startWeight.map(Exercise.formatKg) ?? ""
            loaded = true
        }
        .onChange(of: exerciseID) { _, newValue in
            let exercise = ExerciseCatalog.exercise(newValue)
            weightText = exercise?.startWeight.map(Exercise.formatKg) ?? ""
            resultText = nil
            resultError = false
        }
    }

    private func calibrate() {
        guard let weight = Formatting.parseDecimal(weightText), weight > 0 else {
            resultError = true
            resultText = "Escribe una carga de prueba válida en kg (por ejemplo 10 o 10,5)."
            return
        }
        if let result = store.saveCalibration(exerciseID: exerciseID, testWeight: weight, testReps: reps) {
            resultError = false
            var text = "1RM estimado: \(Exercise.formatKg(result.estimatedOneRM)) kg\nCarga sugerida para \(result.targetReps) reps: \(Exercise.formatKg(result.suggestedLoad)) kg"
            if let composition = DumbbellAssembly.composition(for: result.suggestedLoad, kind: result.kind) {
                text += "\nArmado: \(composition.breakdown)"
            }
            resultText = text
        } else {
            resultError = true
            resultText = "No se pudo calibrar: elige un ejercicio con mancuernas y al menos 1 repetición."
        }
    }
}

struct HistoryDayView: View {
    @EnvironmentObject private var store: ForjaStore
    let dayKey: String

    private var record: WorkoutDayRecord? {
        store.record(for: dayKey)
    }

    private var exerciseIDs: [String] {
        guard let record else { return [] }
        var seen = Set<String>()
        var order: [String] = []
        let sorted = record.sets.sorted { ($0.exerciseID, $0.setIndex) < ($1.exerciseID, $1.setIndex) }
        for set in sorted {
            if seen.insert(set.exerciseID).inserted {
                order.append(set.exerciseID)
            }
        }
        return order
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let record {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(Formatting.fullDayTitle(dayKey, calendar: store.calendar))
                            .font(.title3.weight(.bold))
                        Text("\(record.sessionType?.name ?? "Entreno") · \(record.sets.count) series")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        if !record.notes.isEmpty {
                            Text(record.notes)
                                .font(.footnote)
                        }
                    }
                    .forjaCard()

                    ForEach(exerciseIDs, id: \.self) { id in
                        exerciseCard(id: id)
                    }
                } else {
                    Text("Este día ya no tiene series registradas.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .forjaCard()
                }
            }
            .padding(16)
        }
        .background(ForjaTheme.page.ignoresSafeArea())
        .navigationTitle(Formatting.dayTitle(dayKey, calendar: store.calendar))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func exerciseCard(id: String) -> some View {
        let exercise = ExerciseCatalog.exercise(id)
        let sets = store.sets(dayKey: dayKey, exerciseID: id)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(exercise?.name ?? id)
                    .font(.headline)
                Spacer()
                Text("\(sets.count) series")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ForEach(sets) { entry in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entrySummary(entry, exercise: exercise))
                            .font(.subheadline)
                            .monospacedDigit()
                        Text("RPE \(entry.rpe) · lumbar \(entry.lumbarPain)/10 · \(entry.techniqueGood ? "buena técnica" : "técnica a mejorar")")
                            .font(.caption)
                            .foregroundStyle(entry.lumbarPain > 3 ? ForjaTheme.red : .secondary)
                    }
                    Spacer()
                    Button(role: .destructive) {
                        store.deleteSet(dayKey: dayKey, exerciseID: id, setIndex: entry.setIndex)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
        .forjaCard()
    }

    private func entrySummary(_ entry: SetEntry, exercise: Exercise?) -> String {
        let unit = exercise?.unit ?? .kg
        let prefix = "Serie \(entry.setIndex + 1): "
        switch unit {
        case .kg:
            return prefix + "\(Exercise.formatKg(entry.weight)) kg × \(entry.reps) reps"
        case .seconds:
            return prefix + "\(entry.reps) s"
        case .bodyweight:
            return prefix + "\(entry.reps) reps"
        }
    }
}

#Preview {
    ProgressTabView()
        .environmentObject(ForjaStore(repository: InMemoryRepository()))
}
