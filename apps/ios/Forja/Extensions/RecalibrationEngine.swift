import SwiftUI
struct RecalibrationComparison: Equatable, Sendable {
    let exerciseID: String
    let exerciseName: String
    let testWeight: Double
    let testReps: Int
    let previousOneRM: Double?
    let newOneRM: Double
    let oneRMDelta: Double?
    let oneRMDeltaPercent: Double?
    let previousSuggestedLoad: Double?
    let newSuggestedLoad: Double
    let loadDelta: Double?
    let recommendation: String
}
enum RecalibrationEngine {
    static let intervalDays = 28
    static func isDue(
        lastCalibrationDate: Date?,
        now: Date = Date(),
        calendar: Calendar = .current,
        intervalDays: Int = RecalibrationEngine.intervalDays
    ) -> Bool {
        guard let last = lastCalibrationDate else { return true }
        let start = calendar.startOfDay(for: last)
        let end = calendar.startOfDay(for: now)
        let days = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        return days >= intervalDays
    }
    static func daysUntilNext(
        lastCalibrationDate: Date?,
        now: Date = Date(),
        calendar: Calendar = .current,
        intervalDays: Int = RecalibrationEngine.intervalDays
    ) -> Int {
        guard let last = lastCalibrationDate else { return 0 }
        let start = calendar.startOfDay(for: last)
        let end = calendar.startOfDay(for: now)
        let elapsed = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        return max(0, intervalDays - elapsed)
    }
    static func compareAndSuggest(
        exercise: Exercise,
        previous: CalibrationRecord?,
        testWeight: Double,
        testReps: Int
    ) -> RecalibrationComparison? {
        guard let result = CalibrationEngine.suggest(for: exercise, testWeight: testWeight, reps: testReps) else {
            return nil
        }
        let new1RM = round1(result.estimatedOneRM)
        let prev1RM = previous.map { round1($0.estimatedOneRM) }
        let prevLoad = previous?.suggestedLoad
        let oneRMDelta = prev1RM.map { round1(new1RM - $0) }
        let oneRMPercent: Double? = {
            guard let prev1RM, prev1RM > 0 else { return nil }
            return round1(((new1RM - prev1RM) / prev1RM) * 100.0)
        }()
        let loadDelta = prevLoad.map { round2(result.suggestedLoad - $0) }
        let recommendation: String
        if let loadDelta {
            if loadDelta > 0.01 {
                recommendation = "¡Progresaste! Sube la carga sugerida a \(Exercise.formatKg(result.suggestedLoad)) kg (+\(Exercise.formatKg(loadDelta)) kg)."
            } else if loadDelta < -0.01 {
                recommendation = "Baja temporalmente a \(Exercise.formatKg(result.suggestedLoad)) kg (\(Exercise.formatKg(loadDelta)) kg) y enfócate en técnica y descanso."
            } else {
                recommendation = "Mantén \(Exercise.formatKg(result.suggestedLoad)) kg. Busca +1 rep o un tempo más controlado."
            }
        } else {
            recommendation = "Línea base registrada: empieza con ~\(Exercise.formatKg(result.suggestedLoad)) kg para \(exercise.repHigh) reps."
        }
        return RecalibrationComparison(
            exerciseID: exercise.id,
            exerciseName: exercise.name,
            testWeight: testWeight,
            testReps: testReps,
            previousOneRM: prev1RM,
            newOneRM: new1RM,
            oneRMDelta: oneRMDelta,
            oneRMDeltaPercent: oneRMPercent,
            previousSuggestedLoad: prevLoad,
            newSuggestedLoad: result.suggestedLoad,
            loadDelta: loadDelta,
            recommendation: recommendation
        )
    }
    private static func round1(_ value: Double) -> Double {
        (value * 10.0).rounded() / 10.0
    }
    private static func round2(_ value: Double) -> Double {
        (value * 100.0).rounded() / 100.0
    }
}
struct RecalibrationView: View {
    @ObservedObject var store: ForjaStore
    @State private var selectedExerciseID: String = "press"
    @State private var weightText = ""
    @State private var repsText = ""
    @State private var comparison: RecalibrationComparison?
    @State private var savedBanner: String?
    private var lastGlobalDate: Date? {
        store.calibrations.values.map(\.updatedAt).max()
    }
    private var selectedExercise: Exercise? {
        ExerciseCatalog.exercise(selectedExerciseID)
    }
    private var previousRecord: CalibrationRecord? {
        store.calibration(for: selectedExerciseID)
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                dueStatusCard
                testFormCard
                if let comparison {
                    comparisonCard(comparison)
                }
                if let savedBanner {
                    Label(savedBanner, systemImage: "checkmark.circle.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(ForjaTheme.green)
                        .forjaCard()
                }
            }
            .padding(16)
        }
        .background(ForjaTheme.page.ignoresSafeArea())
        .navigationTitle("Recalibración 4 sem.")
    }
    private var dueStatusCard: some View {
        let isDue = RecalibrationEngine.isDue(lastCalibrationDate: lastGlobalDate, calendar: store.calendar)
        let remaining = RecalibrationEngine.daysUntilNext(lastCalibrationDate: lastGlobalDate, calendar: store.calendar)
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Prueba de fuerza · cada 4 semanas")
                    .font(.headline)
                Spacer()
                Pill(
                    text: isDue ? "Toca recalibrar" : "En \(remaining) días",
                    color: isDue ? ForjaTheme.accent : ForjaTheme.green
                )
            }
            Text("Registra una serie exigente con buena técnica. Se compara con tu calibración anterior y se calcula la nueva carga armable con tus discos.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .forjaCard()
    }
    private var testFormCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Ejercicio", selection: $selectedExerciseID) {
                ForEach(store.calibratedExercises) { exercise in
                    Text(exercise.name).tag(exercise.id)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: selectedExerciseID) { _, _ in
                comparison = nil
                savedBanner = nil
            }
            if let prev = previousRecord {
                Text("Calibración previa: 1RM ~\(Formatting.kg(prev.estimatedOneRM)) · carga sugerida \(Formatting.kg(prev.suggestedLoad))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 12) {
                TextField("Peso (kg)", text: $weightText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                TextField("Reps", text: $repsText)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
            }
            Button("Calcular y comparar") {
                calculateComparison()
            }
            .buttonStyle(.borderedProminent)
            .tint(ForjaTheme.accent)
            .frame(maxWidth: .infinity)
        }
        .forjaCard()
    }
    private func comparisonCard(_ comp: RecalibrationComparison) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(comp.exerciseName)
                .font(.headline)
            HStack {
                Text("Nuevo 1RM estimado")
                Spacer()
                Text(Formatting.kg(comp.newOneRM))
                    .fontWeight(.semibold)
                    .monospacedDigit()
            }
            if let delta = comp.oneRMDelta {
                let sign = delta > 0 ? "+" : ""
                HStack {
                    Text("Cambio vs calibración previa")
                    Spacer()
                    Text("\(sign)\(Formatting.kg(delta))")
                        .foregroundStyle(delta >= 0 ? ForjaTheme.green : ForjaTheme.red)
                        .monospacedDigit()
                }
            }
            HStack {
                Text("Nueva carga sugerida")
                Spacer()
                Text(Formatting.kg(comp.newSuggestedLoad))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(ForjaTheme.accent)
                    .monospacedDigit()
            }
            Text(comp.recommendation)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Button("Guardar nueva calibración") {
                if store.saveCalibration(
                    exerciseID: comp.exerciseID,
                    testWeight: comp.testWeight,
                    testReps: comp.testReps
                ) != nil {
                    savedBanner = "Calibración guardada para \(comp.exerciseName): \(Formatting.kg(comp.newSuggestedLoad))."
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(ForjaTheme.green)
            .frame(maxWidth: .infinity)
        }
        .forjaCard()
    }
    private func calculateComparison() {
        savedBanner = nil
        guard let exercise = selectedExercise,
              let weight = Formatting.parseDecimal(weightText),
              let reps = Formatting.parseInt(repsText),
              weight > 0, reps >= 1 else {
            comparison = nil
            return
        }
        comparison = RecalibrationEngine.compareAndSuggest(
            exercise: exercise,
            previous: previousRecord,
            testWeight: weight,
            testReps: reps
        )
    }
}
#Preview {
    NavigationStack {
        RecalibrationView(store: ForjaStore(repository: InMemoryRepository()))
    }
}
