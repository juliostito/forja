import SwiftUI
import PhotosUI
import UIKit
/// Foto de plato o producto → análisis con Gemini → corrección de porción → diario del día.
struct MealPhotoView: View {
    @ObservedObject var store: NutritionStore
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var preparedJPEG: Data?
    @State private var showCamera = false
    @State private var showSettings = false
    @State private var showPrivacySheet = false
    @State private var pendingAnalyzeAfterConsent = false
    @State private var isAnalyzing = false
    @State private var errorMessage: String?
    @State private var draftAnalysis: GeminiMealAnalysis?
    @State private var originalAnalysis: GeminiMealAnalysis?
    @State private var portionText = ""
    @State private var userConfirmedLowConfidence = false
    @State private var wasManuallyEdited = false
    private let client = GeminiVisionClient()
    private var summary: DailyNutritionSummary {
        store.summary(for: store.todayKey)
    }
    private var todayLog: DailyNutritionLog {
        store.log(for: store.todayKey)
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if !KeychainService.hasGeminiAPIKey {
                        missingKeyBanner
                    }
                    dailySummaryCard
                    waterCard
                    captureCard
                    if let draft = draftAnalysis {
                        reviewCard(draft: draft)
                    }
                    if let errorMessage {
                        errorBanner(errorMessage)
                    }
                    mealsListCard
                }
                .padding(16)
            }
            .background(ForjaTheme.page.ignoresSafeArea())
            .navigationTitle("Foto y diario")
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
            .onAppear {
                if !KeychainService.hasGeminiAPIKey {
                    showSettings = true
                }
            }
            .sheet(isPresented: $showSettings) {
                GeminiSettingsView(store: store)
            }
            .sheet(isPresented: $showCamera) {
                CameraImagePicker(sourceType: .camera) { image in
                    handlePickedImage(image)
                }
            }
            .sheet(isPresented: $showPrivacySheet) {
                privacyConsentSheet
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        handlePickedImage(image)
                    }
                }
            }
        }
    }
    private var missingKeyBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Configura tu clave de Gemini", systemImage: "key.fill")
                .font(.headline)
                .foregroundStyle(ForjaTheme.accent)
            Text("Para analizar fotos necesitas pegar tu clave gratuita de Google AI Studio. Se guarda solo en el Keychain del iPhone.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Button("Abrir ajustes de Gemini") {
                showSettings = true
            }
            .buttonStyle(.borderedProminent)
            .tint(ForjaTheme.accent)
        }
        .forjaCard()
    }
    private func errorBanner(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.footnote)
            .foregroundStyle(ForjaTheme.red)
            .forjaCard()
    }
    private var dailySummaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Hoy")
                    .font(.headline)
                Spacer()
                Text("Metas de Julio")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            GoalProgressRow(
                label: "Calorías",
                valueText: "\(Int(summary.kcal.rounded())) / \(Int(summary.goals.kcal.rounded())) kcal",
                progress: summary.kcalProgress,
                color: ForjaTheme.accent
            )
            GoalProgressRow(
                label: "Proteína",
                valueText: "\(Formatting.oneDecimal(summary.proteinG)) / \(Int(summary.goals.proteinG.rounded())) g",
                progress: summary.proteinProgress,
                color: ForjaTheme.green
            )
            GoalProgressRow(
                label: "Grasa",
                valueText: "\(Formatting.oneDecimal(summary.fatG)) / \(Int(summary.goals.fatG.rounded())) g",
                progress: summary.fatProgress,
                color: ForjaTheme.blue
            )
            GoalProgressRow(
                label: "Fibra",
                valueText: "\(Formatting.oneDecimal(summary.fiberG)) / \(Int(summary.goals.fiberG.rounded())) g",
                progress: summary.fiberProgress,
                color: .purple
            )
            GoalProgressRow(
                label: "Agua",
                valueText: "\(Formatting.oneDecimal(summary.waterLiters)) / \(Formatting.oneDecimal(summary.goals.waterLiters)) L",
                progress: summary.waterProgress,
                color: .cyan
            )
            HStack {
                Text("Carbohidratos acumulados:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Formatting.oneDecimal(summary.carbsG)) g")
                    .font(.caption.weight(.semibold).monospacedDigit())
            }
        }
        .forjaCard()
    }
    private var waterCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Agua rápida")
                .font(.subheadline.weight(.semibold))
            HStack(spacing: 10) {
                Button("+250 ml") { store.addWater(ml: 250) }
                    .buttonStyle(.bordered)
                Button("+500 ml") { store.addWater(ml: 500) }
                    .buttonStyle(.bordered)
                Spacer()
                if summary.waterMl > 0 {
                    Button("-250 ml") { store.addWater(ml: -250) }
                        .buttonStyle(.bordered)
                        .tint(ForjaTheme.red)
                }
            }
        }
        .forjaCard()
    }
    private var captureCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Analizar plato o producto")
                .font(.headline)
            Text("Toma una foto o elígela de tu galería. La imagen se redimensiona a ≤1280 px antes de enviarse a Gemini.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            if let selectedImage {
                Image(uiImage: selectedImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 220)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            HStack(spacing: 12) {
                if CameraImagePicker.isCameraAvailable {
                    Button {
                        showCamera = true
                    } label: {
                        Label("Cámara", systemImage: "camera.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label("Galería", systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            if preparedJPEG != nil {
                Button {
                    requestAnalyze()
                } label: {
                    if isAnalyzing {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Analizando con Gemini...")
                        }
                        .frame(maxWidth: .infinity)
                    } else {
                        Label("Analizar nutrición", systemImage: "sparkles")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(ForjaTheme.accent)
                .disabled(isAnalyzing)
            }
        }
        .forjaCard()
    }
    private func reviewCard(draft: GeminiMealAnalysis) -> some View {
        let lowConfidence = draft.requiresCorrection
        let canSave = !lowConfidence || userConfirmedLowConfidence || wasManuallyEdited
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(draft.name)
                    .font(.headline)
                Spacer()
                Pill(
                    text: "Confianza \(Int((draft.confidence * 100).rounded()))%",
                    color: lowConfidence ? ForjaTheme.red : ForjaTheme.green
                )
            }
            if lowConfidence {
                VStack(alignment: .leading, spacing: 6) {
                    Label(
                        "Confianza menor al 60%: revisa o corrige la porción antes de guardar.",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(ForjaTheme.red)
                    Toggle("Revisé los valores y quiero guardarlos", isOn: $userConfirmedLowConfidence)
                        .font(.footnote)
                }
                .padding(10)
                .background(ForjaTheme.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            HStack {
                Text("Porción (g)")
                    .font(.subheadline)
                Spacer()
                TextField("g", text: $portionText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 90)
                    .textFieldStyle(.roundedBorder)
                Button("Aplicar") {
                    applyPortionScaling()
                }
                .buttonStyle(.bordered)
            }
            VStack(spacing: 6) {
                MacroValueRow(label: "Calorías", value: "\(Int(draft.kcal.rounded())) kcal")
                MacroValueRow(label: "Proteína", value: "\(Formatting.oneDecimal(draft.proteinG)) g")
                MacroValueRow(label: "Carbohidratos", value: "\(Formatting.oneDecimal(draft.carbsG)) g")
                MacroValueRow(label: "Grasa", value: "\(Formatting.oneDecimal(draft.fatG)) g")
                MacroValueRow(label: "Fibra", value: "\(Formatting.oneDecimal(draft.fiberG)) g")
            }
            HStack(spacing: 12) {
                Button("Descartar", role: .destructive) {
                    clearDraft()
                }
                .buttonStyle(.bordered)
                Button("Guardar en el diario") {
                    saveDraft(draft)
                }
                .buttonStyle(.borderedProminent)
                .tint(ForjaTheme.green)
                .disabled(!canSave)
                .frame(maxWidth: .infinity)
            }
        }
        .forjaCard()
    }
    private var mealsListCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Comidas de hoy (\(todayLog.meals.count))")
                .font(.headline)
            if todayLog.meals.isEmpty {
                Text("Todavía no hay comidas registradas hoy.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(todayLog.meals) { meal in
                    HStack(alignment: .top, spacing: 10) {
                        if let filename = meal.photoFilename, let img = MealPhotoStorage.loadImage(filename: filename) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 48, height: 48)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(meal.name)
                                .font(.subheadline.weight(.semibold))
                            Text("\(Int(meal.portionG.rounded())) g · \(Int(meal.kcal.rounded())) kcal · P \(Formatting.oneDecimal(meal.proteinG)) · C \(Formatting.oneDecimal(meal.carbsG)) · G \(Formatting.oneDecimal(meal.fatG)) · F \(Formatting.oneDecimal(meal.fiberG))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button(role: .destructive) {
                            store.deleteMeal(id: meal.id)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .accessibilityLabel("Borrar comida")
                    }
                    Divider()
                }
            }
        }
        .forjaCard()
    }
    private var privacyConsentSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Label("Antes de enviar tu foto", systemImage: "hand.raised.fill")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(ForjaTheme.accent)
                Text("Para estimar calorías y macronutrientes, Forja envía esta foto a la API de Google Gemini.")
                Text("• En el nivel gratuito de Gemini, Google puede usar las imágenes y respuestas para mejorar sus productos.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("• Las fotos no se guardan en el repositorio de código. Si activas el guardado local en Ajustes, viven solo en la carpeta privada de la app con opción de borrado.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Entendido, analizar foto") {
                    store.hasAcceptedPrivacyNotice = true
                    showPrivacySheet = false
                    if pendingAnalyzeAfterConsent {
                        pendingAnalyzeAfterConsent = false
                        Task { await runAnalysis() }
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(ForjaTheme.accent)
                .frame(maxWidth: .infinity)
            }
            .padding(20)
            .navigationTitle("Privacidad")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        pendingAnalyzeAfterConsent = false
                        showPrivacySheet = false
                    }
                }
            }
        }
    }
    private func handlePickedImage(_ image: UIImage) {
        selectedImage = image
        preparedJPEG = GeminiVisionClient.prepareJPEGData(from: image)
        errorMessage = nil
        draftAnalysis = nil
        originalAnalysis = nil
        userConfirmedLowConfidence = false
        wasManuallyEdited = false
    }
    private func requestAnalyze() {
        guard KeychainService.hasGeminiAPIKey else {
            showSettings = true
            return
        }
        guard store.hasAcceptedPrivacyNotice else {
            pendingAnalyzeAfterConsent = true
            showPrivacySheet = true
            return
        }
        Task { await runAnalysis() }
    }
    @MainActor
    private func runAnalysis() async {
        guard let jpeg = preparedJPEG, let apiKey = KeychainService.loadGeminiAPIKey() else {
            errorMessage = "Falta la imagen o la clave de Gemini."
            return
        }
        isAnalyzing = true
        errorMessage = nil
        defer { isAnalyzing = false }
        do {
            let result = try await client.analyzeMealPhoto(
                jpegData: jpeg,
                apiKey: apiKey,
                model: store.modelName
            )
            originalAnalysis = result
            draftAnalysis = result
            portionText = Formatting.oneDecimal(result.portionG)
            userConfirmedLowConfidence = false
            wasManuallyEdited = false
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    private func applyPortionScaling() {
        guard let base = originalAnalysis,
              let newPortion = Formatting.parseDecimal(portionText),
              newPortion > 0 else {
            errorMessage = "Ingresa una porción válida en gramos."
            return
        }
        errorMessage = nil
        draftAnalysis = base.scaled(toPortionG: newPortion)
        wasManuallyEdited = true
    }
    private func saveDraft(_ draft: GeminiMealAnalysis) {
        var savedFilename: String?
        if store.savePhotosLocally, let jpeg = preparedJPEG {
            savedFilename = try? MealPhotoStorage.save(jpegData: jpeg)
        }
        store.addMeal(
            analysis: draft,
            wasCorrected: wasManuallyEdited || userConfirmedLowConfidence,
            photoFilename: savedFilename
        )
        clearDraft()
        selectedImage = nil
        preparedJPEG = nil
        selectedPhotoItem = nil
    }
    private func clearDraft() {
        draftAnalysis = nil
        originalAnalysis = nil
        portionText = ""
        userConfirmedLowConfidence = false
        wasManuallyEdited = false
    }
}
private struct GoalProgressRow: View {
    let label: String
    let valueText: String
    let progress: Double
    let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.subheadline)
                Spacer()
                Text(valueText)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: progress)
                .tint(color)
        }
    }
}
private struct MacroValueRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold).monospacedDigit())
        }
    }
}
#Preview {
    MealPhotoView(store: NutritionStore(repository: InMemoryNutritionRepository()))
}
