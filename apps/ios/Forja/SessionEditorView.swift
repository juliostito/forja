import SwiftUI

struct SessionEditorView: View {
    @EnvironmentObject private var store: ForjaStore
    @Environment(\.dismiss) private var dismiss

    let sessionType: SessionType
    let dayKey: String
    let date: Date

    @State private var selectedSet: SetRoute?
    @StateObject private var restTimer = RestTimerController()
    @State private var notesDraft = ""
    @State private var notesLoaded = false
    @State private var notesSaved = false

    private var planned: [PlannedExercise] {
        store.plannedExercises(for: sessionType)
    }

    private var totalSets: Int {
        planned.reduce(0) { $0 + $1.plannedSets }
    }

    private var registeredSets: Int {
        planned.reduce(0) { total, item in
            let count = store.sets(dayKey: dayKey, exerciseID: item.exercise.id)
                .filter { $0.setIndex < item.plannedSets }
                .count
            return total + count
        }
    }

    private var animationsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Técnica en animación")
                .font(.headline)
            ForEach(planned) { item in
                if let spec = ExerciseAnimationLibrary.spec(for: item.exercise.id) {
                    DisclosureGroup(item.exercise.name) {
                        ExerciseAnimationView(spec: spec, height: 156)
                            .padding(.top, 6)
                    }
                }
            }
        }
        .forjaCard()
    }

    private var allDone: Bool {
        totalSets > 0 && registeredSets >= totalSets
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerCard
                    animationsCard
                    if restTimer.isRunning && restTimer.remainingSeconds > 0 {
                        restBanner
                    }
                    restButtons
                    ForEach(planned) { item in
                        ExerciseSessionCard(
                            planned: item,
                            sessionType: sessionType,
                            dayKey: dayKey,
                            date: date
                        ) { index, existing in
                            let suggestion = store.suggestedLoad(for: item.exercise, plannedSets: item.plannedSets)
                            selectedSet = SetRoute(
                                exercise: item.exercise,
                                setIndex: index,
                                existing: existing,
                                suggestedLoad: suggestion.load
                            )
                        }
                    }
                    notesCard
                }
                .padding(16)
            }
            .background(ForjaTheme.page.ignoresSafeArea())
            .navigationTitle(sessionType.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") {
                        restTimer.stop()
                        dismiss()
                    }
                }
            }
            .onAppear {
                restTimer.syncWithClock()
                if !notesLoaded {
                    notesDraft = store.record(for: dayKey)?.notes ?? ""
                    notesLoaded = true
                }
            }
            .sheet(item: $selectedSet) { route in
                SetEditorView(
                    exercise: route.exercise,
                    setIndex: route.setIndex,
                    dayKey: dayKey,
                    date: date,
                    sessionType: sessionType,
                    existing: route.existing,
                    suggestedLoad: route.suggestedLoad,
                    onSaved: {
                        restTimer.start(isIsometric: isIsometric(route.exercise))
                    }
                )
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(sessionType.name)
                .font(.title2.weight(.bold))
            Text(sessionType.subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                Pill(text: store.currentPhase.label, color: store.currentPhase.isDeload ? ForjaTheme.blue : ForjaTheme.accent)
            }
            Text("Series registradas: \(registeredSets) de \(totalSets)")
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
            if allDone {
                Label("Sesión completa. Buen trabajo: revisa la sugerencia de la próxima vez.", systemImage: "checkmark.seal.fill")
                    .font(.footnote)
                    .foregroundStyle(ForjaTheme.green)
            }
        }
        .forjaCard()
    }

    private var restBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "timer")
            Text("Descanso: \(Formatting.restTime(restTimer.remainingSeconds))")
                .font(.headline.monospacedDigit())
            Spacer()
            Button("Saltar") { restTimer.stop() }
                .font(.footnote.weight(.semibold))
        }
        .padding(12)
        .background(ForjaTheme.accent.opacity(0.15), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .foregroundStyle(ForjaTheme.accent)
    }

    private var restButtons: some View {
        HStack(spacing: 10) {
            Button {
                restTimer.start(isIsometric: false)
            } label: {
                Label("Descanso \(RestTimerController.standardSeconds) s", systemImage: "timer")
            }
            .buttonStyle(.bordered)

            Button {
                restTimer.start(isIsometric: true)
            } label: {
                Label("\(RestTimerController.isometricSeconds) s isométrico", systemImage: "figure.core.training")
            }
            .buttonStyle(.bordered)
        }
        .font(.footnote)
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Notas del día")
                .font(.headline)
            TextEditor(text: $notesDraft)
                .frame(height: 80)
                .scrollContentBackground(.hidden)
                .padding(6)
                .background(Color(uiColor: .tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))
                .onChange(of: notesDraft) { _, _ in
                    notesSaved = false
                }
            HStack {
                Button("Guardar notas") {
                    if store.updateNotes(dayKey: dayKey, date: date, sessionType: sessionType, notes: notesDraft) {
                        notesSaved = true
                    }
                }
                .buttonStyle(.bordered)
                if notesSaved {
                    Text("Guardado")
                        .font(.caption)
                        .foregroundStyle(ForjaTheme.green)
                }
            }
        }
        .forjaCard()
    }

    private func isIsometric(_ exercise: Exercise) -> Bool {
        exercise.unit == .seconds
    }
}

struct SetRoute: Identifiable {
    let id = UUID()
    let exercise: Exercise
    let setIndex: Int
    let existing: SetEntry?
    let suggestedLoad: Double?
}

struct ExerciseSessionCard: View {
    @EnvironmentObject private var store: ForjaStore

    let planned: PlannedExercise
    let sessionType: SessionType
    let dayKey: String
    let date: Date
    let onSelect: (Int, SetEntry?) -> Void

    @State private var showDetails = false

    private var exercise: Exercise { planned.exercise }

    private var entries: [SetEntry] {
        store.sets(dayKey: dayKey, exerciseID: exercise.id)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(exercise.name)
                    .font(.headline)
                Spacer()
                Text(targetText)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if exercise.isUnilateral {
                Text("Un lado a la vez; anota el lado más débil.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            suggestionBox

            VStack(spacing: 0) {
                ForEach(0..<planned.plannedSets, id: \.self) { index in
                    setRow(index: index)
                    if index < planned.plannedSets - 1 {
                        Divider()
                    }
                }
            }

            progressionBox
            detailsBox
        }
        .forjaCard()
    }

    private var targetText: String {
        "\(planned.plannedSets) × \(exercise.repLow)-\(exercise.repHigh) \(exercise.unitLabel)"
    }

    private var suggestionBox: some View {
        let suggestion = store.suggestedLoad(for: exercise, plannedSets: planned.plannedSets)
        return VStack(alignment: .leading, spacing: 4) {
            Label("Sugerencia de hoy", systemImage: "lightbulb")
                .font(.caption.weight(.semibold))
                .foregroundStyle(ForjaTheme.accent)
            Text(suggestion.message)
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func setRow(index: Int) -> some View {
        let existing = entries.first { $0.setIndex == index }
        return Button {
            onSelect(index, existing)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: existing == nil ? "circle" : "checkmark.circle.fill")
                    .foregroundStyle(existing == nil ? Color.secondary : ForjaTheme.green)
                if let entry = existing {
                    Text("Serie \(index + 1): \(setSummary(entry))")
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                } else {
                    Text("Serie \(index + 1): registrar")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func setSummary(_ entry: SetEntry) -> String {
        var text: String
        switch exercise.unit {
        case .kg:
            text = "\(Exercise.formatKg(entry.weight)) kg × \(entry.reps) reps"
        case .seconds:
            text = "\(entry.reps) s"
        case .bodyweight:
            text = "\(entry.reps) reps"
        }
        text += " · RPE \(entry.rpe) · lumbar \(entry.lumbarPain)/10"
        if !entry.techniqueGood {
            text += " · técnica a mejorar"
        }
        return text
    }

    private var progressionBox: some View {
        let result = ProgressionEngine.evaluate(
            exercise: exercise,
            sets: entries,
            plannedSets: planned.plannedSets
        )
        let color = progressionColor(result.status)
        let icon = progressionIcon(result.status)
        return HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(result.message)
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func progressionColor(_ status: ProgressionStatus) -> Color {
        switch status {
        case .increase: return ForjaTheme.green
        case .atCap: return ForjaTheme.accent
        case .notWeighted: return ForjaTheme.blue
        case .hold: return Color.secondary
        }
    }

    private func progressionIcon(_ status: ProgressionStatus) -> String {
        switch status {
        case .increase: return "arrow.up.circle.fill"
        case .atCap: return "exclamationmark.triangle.fill"
        case .notWeighted: return "star.fill"
        case .hold: return "info.circle"
        }
    }

    private var detailsBox: some View {
        DisclosureGroup(isExpanded: $showDetails) {
            VStack(alignment: .leading, spacing: 6) {
                detailLine("Tempo", exercise.tempoDisplay, color: .primary)
                detailLine("Pista", exercise.cue, color: .primary)
                detailLine("Alerta lumbar", exercise.lumbarAlert, color: ForjaTheme.red)
                detailLine("Alternativa", exercise.alternative, color: .primary)
                detailLine("Si lo dominas", exercise.progressionNote, color: .secondary)
                detailLine("Carga inicial", exercise.loadLabel, color: .secondary)
            }
            .padding(.top, 6)
        } label: {
            Text("Técnica, alerta y alternativa")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }

    private func detailLine(_ title: String, _ text: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(text)
                .font(.footnote)
                .foregroundStyle(color)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct SetEditorView: View {
    @EnvironmentObject private var store: ForjaStore
    @Environment(\.dismiss) private var dismiss

    let exercise: Exercise
    let setIndex: Int
    let dayKey: String
    let date: Date
    let sessionType: SessionType
    let existing: SetEntry?
    let suggestedLoad: Double?
    let onSaved: () -> Void

    @State private var weightText: String
    @State private var reps: Int
    @State private var rpe: Int
    @State private var lumbar: Int
    @State private var technique: Bool
    @State private var errorMessage: String?

    init(
        exercise: Exercise,
        setIndex: Int,
        dayKey: String,
        date: Date,
        sessionType: SessionType,
        existing: SetEntry?,
        suggestedLoad: Double?,
        onSaved: @escaping () -> Void
    ) {
        self.exercise = exercise
        self.setIndex = setIndex
        self.dayKey = dayKey
        self.date = date
        self.sessionType = sessionType
        self.existing = existing
        self.suggestedLoad = suggestedLoad
        self.onSaved = onSaved

        let initialWeight: Double
        if let existing {
            initialWeight = existing.weight
        } else if let suggestedLoad {
            initialWeight = suggestedLoad
        } else {
            initialWeight = exercise.startWeight ?? 0
        }
        _weightText = State(initialValue: exercise.unit == .kg ? Exercise.formatKg(initialWeight) : "")
        _reps = State(initialValue: existing?.reps ?? exercise.repLow)
        _rpe = State(initialValue: existing?.rpe ?? 8)
        _lumbar = State(initialValue: existing?.lumbarPain ?? 0)
        _technique = State(initialValue: existing?.techniqueGood ?? true)
    }

    private var canDelete: Bool {
        existing != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(exercise.name)
                        .font(.headline)
                    Text("Serie \(setIndex + 1) · objetivo \(exercise.repLow)-\(exercise.repHigh) \(exercise.unitLabel) · tempo \(exercise.tempoDisplay)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Carga y repeticiones") {
                    if exercise.unit == .kg {
                        TextField("Peso en kg (ej. 6,75)", text: $weightText)
                            .keyboardType(.decimalPad)
                        if let suggestedLoad {
                            Button("Usar carga sugerida: \(Exercise.formatKg(suggestedLoad)) kg") {
                                weightText = Exercise.formatKg(suggestedLoad)
                            }
                            .font(.footnote)
                        }
                        weightHint
                    } else {
                        Text(exercise.unit == .seconds
                             ? "Ejercicio de tiempo: anota los segundos que aguantaste."
                             : "Peso corporal: no hace falta carga.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Stepper(value: $reps, in: 0...300) {
                        Text(exercise.unit == .seconds ? "Segundos: \(reps)" : "Reps: \(reps)")
                            .monospacedDigit()
                    }
                }

                Section("Esfuerzo y espalda") {
                    Stepper("RPE: \(rpe)", value: $rpe, in: 1...10)
                    Stepper("Dolor lumbar: \(lumbar)/10", value: $lumbar, in: 0...10)
                    if lumbar > 3 {
                        Text("Más de 3/10: mejor cambia el ejercicio hoy (Coach › Me molesta la espalda). Si el dolor baja por la pierna o hay hormigueo, para y consulta.")
                            .font(.footnote)
                            .foregroundStyle(ForjaTheme.red)
                    }
                    Toggle("Buena técnica", isOn: $technique)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(ForjaTheme.red)
                    }
                }

                Section {
                    Button {
                        save()
                    } label: {
                        Label("Guardar serie", systemImage: "checkmark.circle.fill")
                    }
                    if canDelete {
                        Button(role: .destructive) {
                            delete()
                        } label: {
                            Label("Borrar serie", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle("Serie \(setIndex + 1)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private var weightHint: some View {
        if !weightText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if let value = Formatting.parseDecimal(weightText), value > 0 {
                if exercise.dumbbellKind != .none,
                   let composition = DumbbellAssembly.composition(for: value, kind: exercise.dumbbellKind) {
                    Text("Armado: \(composition.breakdown)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if exercise.dumbbellKind != .none {
                    Text("Con tus discos no se arma exacto. Usa la carga sugerida o redondea.")
                        .font(.caption)
                        .foregroundStyle(ForjaTheme.red)
                }
            } else {
                Text("Escribe un peso válido (coma o punto decimal).")
                    .font(.caption)
                    .foregroundStyle(ForjaTheme.red)
            }
        }
    }

    private func save() {
        let weight: Double
        if exercise.unit == .kg {
            guard let parsed = Formatting.parseDecimal(weightText), parsed >= 0 else {
                errorMessage = "Escribe un peso válido en kg (coma o punto decimal)."
                return
            }
            weight = parsed
        } else {
            weight = 0
        }

        let ok = store.saveSet(
            dayKey: dayKey,
            date: date,
            sessionType: sessionType,
            exerciseID: exercise.id,
            setIndex: setIndex,
            weight: weight,
            reps: reps,
            rpe: rpe,
            lumbarPain: lumbar,
            techniqueGood: technique
        )
        if ok {
            errorMessage = nil
            onSaved()
            dismiss()
        } else {
            errorMessage = store.lastMessage ?? "No se pudo guardar la serie."
        }
    }

    private func delete() {
        if store.deleteSet(dayKey: dayKey, exerciseID: exercise.id, setIndex: setIndex) {
            dismiss()
        } else {
            errorMessage = store.lastMessage ?? "No se pudo borrar la serie."
        }
    }
}
