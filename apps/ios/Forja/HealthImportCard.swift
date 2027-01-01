import SwiftUI
import UIKit

/// Importa los datos de Salud pegando el texto del atajo de iOS. No usa HealthKit.
struct HealthImportCard: View {
    @EnvironmentObject private var store: ForjaStore
    @State private var manualText = ""
    @State private var showManual = false
    @State private var localMessage: String?
    @State private var localIsError = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Salud", systemImage: "heart.text.square")
                    .font(.headline)
                Spacer()
                if let snapshot = store.healthSnapshot(for: store.todayKey) {
                    Pill(
                        text: "Hoy \(timeText(snapshot.updatedAt))",
                        color: ForjaTheme.green
                    )
                }
            }

            Text("Copia el texto del atajo de Salud y pégalo aquí. Debe empezar con FORJA y traer pasos=, kcal=, ejercicio=, fcr=, peso= o sueno=. No se usa HealthKit.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            metricsGrid

            HStack(spacing: 10) {
                Button {
                    pasteFromClipboard()
                } label: {
                    Label("Pegar de Salud", systemImage: "doc.on.clipboard")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(ForjaTheme.accent)

                Button {
                    withAnimation { showManual.toggle() }
                } label: {
                    Label("Pegar a mano", systemImage: "square.and.pencil")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            if showManual {
                TextEditor(text: $manualText)
                    .frame(height: 80)
                    .font(.footnote.monospaced())
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .scrollContentBackground(.hidden)
                    .padding(6)
                    .background(Color(uiColor: .tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                    )
                    .overlay(alignment: .topLeading) {
                        if manualText.isEmpty {
                            Text("FORJA;pasos=8123;kcal=512;ejercicio=34;fcr=62;peso=103,2;sueno=7,1")
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)
                                .padding(12)
                                .allowsHitTesting(false)
                        }
                    }
                Button("Importar texto") {
                    importText(manualText)
                }
                .buttonStyle(.bordered)
            }

            if let localMessage {
                Text(localMessage)
                    .font(.footnote)
                    .foregroundStyle(localIsError ? ForjaTheme.red : ForjaTheme.green)
            }
        }
        .forjaCard()
    }

    private var metricsGrid: some View {
        let snapshot = store.healthSnapshot(for: store.todayKey)
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 8) {
            metricCell("Pasos", snapshot?.steps.map { "\($0) / \(store.stepsGoal)" })
            metricCell("Kcal activas", snapshot?.kcal.map { "\($0)" })
            metricCell("Ejercicio", snapshot?.exMin.map { "\($0) min" })
            metricCell("FC reposo", snapshot?.rhr.map { "\($0) lpm" })
            metricCell("Peso", snapshot?.weight.map { Exercise.formatKg($0) + " kg" })
            metricCell("Sueño", snapshot?.sleep.map { Formatting.oneDecimal($0) + " h" })
        }
    }

    private func metricCell(_ title: String, _ value: String?) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value ?? "—")
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(value == nil ? .secondary : .primary)
        }
    }

    private func pasteFromClipboard() {
        guard let text = UIPasteboard.general.string, !text.isEmpty else {
            localIsError = true
            localMessage = "El portapapeles está vacío. Copia primero el texto del atajo de Salud."
            return
        }
        manualText = text
        importText(text)
    }

    private func importText(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            localIsError = true
            localMessage = "Pega primero el texto del atajo de Salud."
            return
        }
        if let metrics = store.importHealth(from: text) {
            localIsError = false
            var parts: [String] = []
            if let steps = metrics.steps { parts.append("\(steps) pasos") }
            if let kcal = metrics.kcal { parts.append("\(kcal) kcal") }
            if let ex = metrics.exMin { parts.append("\(ex) min de ejercicio") }
            if let rhr = metrics.rhr { parts.append("FC \(rhr)") }
            if let weight = metrics.weight { parts.append("peso \(Exercise.formatKg(weight)) kg") }
            if let sleep = metrics.sleep { parts.append("sueño \(Formatting.oneDecimal(sleep)) h") }
            localMessage = "Guardado: " + parts.joined(separator: ", ") + "."
        } else {
            localIsError = true
            localMessage = "No reconozco ese texto. Debe empezar con FORJA y traer algún valor como pasos=, kcal=, ejercicio=, fcr=, peso= o sueno=."
        }
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_CL")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

#Preview {
    ScrollView {
        HealthImportCard()
            .padding()
    }
    .environmentObject(ForjaStore(repository: InMemoryRepository()))
}
