import SwiftUI

/// Coach de esta fase: solo los 8 textos fijos de `TOPICS` de la PWA. Sin IA ni reseña dinámica.
struct CoachView: View {
    @EnvironmentObject private var store: ForjaStore
    @EnvironmentObject private var nutrition: NutritionStore

    private var topics: [CoachTopic] {
        CoachContent.topics(
            why: store.profile.why,
            proteinTarget: store.targets.prot,
            stepsGoal: store.stepsGoal
        )
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Temas frecuentes", systemImage: "text.bubble.fill")
                            .font(.headline)
                            .foregroundStyle(ForjaTheme.accent)
                        Text(CoachContent.disclaimer)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Text("Toca un tema para leer la respuesta. Es la misma guía de la PWA; la IA conversacional llegará en otra fase.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Elige un tema") {
                    ForEach(topics) { topic in
                        DisclosureGroup {
                            Text(topic.answer)
                                .font(.callout)
                                .foregroundStyle(.primary)
                                .textSelection(.enabled)
                                .padding(.vertical, 4)
                        } label: {
                            Text(topic.question)
                                .font(.headline)
                                .padding(.vertical, 2)
                        }
                    }
                }

                Section {
                    NavigationLink {
                        AICoachView(forjaStore: store, nutritionStore: nutrition)
                    } label: {
                        Label("Coach con IA (Gemini, opcional)", systemImage: "sparkles")
                    }
                } footer: {
                    Text("Envía solo un resumen numérico sin datos personales. Requiere tu clave de Gemini en Ajustes.")
                }

                Section {
                    Text("Recuerda: dolor lumbar de 0 a 10 en cada serie. Más de 3/10 que no cede o que baja por la pierna es para parar y consultar.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Coach")
        }
    }
}

#Preview {
    CoachView()
        .environmentObject(ForjaStore(repository: InMemoryRepository()))
}
