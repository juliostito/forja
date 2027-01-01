import SwiftUI
/// Coach con IA (Gemini) basado en un resumen compacto local. Pide confirmación antes del primer envío.
struct AICoachView: View {
    @ObservedObject var forjaStore: ForjaStore
    @ObservedObject var nutritionStore: NutritionStore
    @AppStorage("forja.aiCoach.privacyAccepted") private var privacyAccepted = false
    @State private var questionText = ""
    @State private var messages: [AICoachMessage] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showConsentSheet = false
    @State private var showSettings = false
    @State private var showSummaryPreview = false
    @State private var pendingQuestion: String?
    private let engine = AICoachEngine()
    private let quickPrompts = [
        "¿Cómo ajusto mi entrenamiento esta semana?",
        "¿Estoy comiendo suficiente proteína?",
        "Me estanqué en press en banca, ¿qué hago?"
    ]
    private var currentSummary: CoachContextSummary {
        AICoachEngine.buildCompactSummary(
            phaseLabel: forjaStore.currentPhase.label,
            workoutDays: forjaStore.days,
            nutritionLogs: nutritionStore.logs,
            streak: forjaStore.streak(),
            calendar: forjaStore.calendar
        )
    }
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if !KeychainService.hasGeminiAPIKey {
                            missingKeyCard
                        }
                        summaryPreviewCard
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(quickPrompts, id: \.self) { prompt in
                                    Button(prompt) {
                                        questionText = prompt
                                    }
                                    .buttonStyle(.bordered)
                                    .font(.caption)
                                }
                            }
                        }
                        ForEach(messages) { message in
                            HStack {
                                if message.isUser { Spacer(minLength: 36) }
                                Text(message.text)
                                    .font(.subheadline)
                                    .padding(12)
                                    .background(
                                        message.isUser ? ForjaTheme.accent.opacity(0.18) : ForjaTheme.card,
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    )
                                if !message.isUser { Spacer(minLength: 36) }
                            }
                        }
                        if isLoading {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text("Consultando a Gemini...")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.top, 4)
                        }
                        if let errorMessage {
                            Text(errorMessage)
                                .font(.footnote)
                                .foregroundStyle(ForjaTheme.red)
                                .forjaCard()
                        }
                    }
                    .padding(16)
                }
                Divider()
                HStack(spacing: 10) {
                    TextField("Pregunta libre al coach...", text: $questionText, axis: .vertical)
                        .lineLimit(1...3)
                        .textFieldStyle(.roundedBorder)
                    Button {
                        requestSend(questionText)
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title2)
                    }
                    .disabled(isLoading || questionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .tint(ForjaTheme.accent)
                    .accessibilityLabel("Enviar pregunta")
                }
                .padding(12)
                .background(ForjaTheme.card)
            }
            .background(ForjaTheme.page.ignoresSafeArea())
            .navigationTitle("Coach con IA")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Ajustes de Gemini")
                }
            }
            .sheet(isPresented: $showSettings) {
                GeminiSettingsView(store: nutritionStore)
            }
            .sheet(isPresented: $showConsentSheet) {
                consentSheet
            }
        }
    }
    private var missingKeyCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Falta tu clave de Gemini", systemImage: "key.fill")
                .font(.headline)
                .foregroundStyle(ForjaTheme.accent)
            Text("Pégala en Ajustes de Gemini para guardarla en el Keychain del iPhone.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Button("Abrir Ajustes") { showSettings = true }
                .buttonStyle(.borderedProminent)
                .tint(ForjaTheme.accent)
        }
        .forjaCard()
    }
    private var summaryPreviewCard: some View {
        DisclosureGroup("Ver resumen compacto que se envía (sin datos personales)", isExpanded: $showSummaryPreview) {
            Text(currentSummary.toCompactJSONString())
                .font(.caption2.monospaced())
                .textSelection(.enabled)
                .padding(.top, 6)
        }
        .font(.footnote.weight(.medium))
        .forjaCard()
    }
    private var consentSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Label("Confirmación antes del primer envío", systemImage: "hand.raised.fill")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(ForjaTheme.accent)
                Text("El Coach con IA enviará tu pregunta junto con un resumen numérico compacto de los últimos 14 días:")
                Text("• Fase actual, días entrenados, total de series, racha y mejores marcas por ejercicio.\n• Promedio de proteína y calorías diarias.\n• No se envían nombre, correo, fotos, notas personales ni claves.\n• En el nivel gratuito de la API de Gemini, Google puede usar los datos enviados para mejorar sus productos.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Entendido, enviar pregunta") {
                    privacyAccepted = true
                    showConsentSheet = false
                    if let pending = pendingQuestion {
                        pendingQuestion = nil
                        Task { await send(pending) }
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(ForjaTheme.accent)
                .frame(maxWidth: .infinity)
            }
            .padding(20)
            .navigationTitle("Privacidad del Coach")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        pendingQuestion = nil
                        showConsentSheet = false
                    }
                }
            }
        }
    }
    private func requestSend(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard KeychainService.hasGeminiAPIKey else {
            showSettings = true
            return
        }
        guard privacyAccepted else {
            pendingQuestion = trimmed
            showConsentSheet = true
            return
        }
        Task { await send(trimmed) }
    }
    @MainActor
    private func send(_ prompt: String) async {
        guard let apiKey = KeychainService.loadGeminiAPIKey() else {
            errorMessage = AICoachError.missingAPIKey.localizedDescription
            return
        }
        errorMessage = nil
        questionText = ""
        messages.append(AICoachMessage(isUser: true, text: prompt))
        isLoading = true
        defer { isLoading = false }
        do {
            let reply = try await engine.ask(
                question: prompt,
                summary: currentSummary,
                apiKey: apiKey,
                model: nutritionStore.modelName
            )
            messages.append(AICoachMessage(isUser: false, text: reply))
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
#Preview {
    AICoachView(
        forjaStore: ForjaStore(repository: InMemoryRepository()),
        nutritionStore: NutritionStore(repository: InMemoryNutritionRepository())
    )
}
