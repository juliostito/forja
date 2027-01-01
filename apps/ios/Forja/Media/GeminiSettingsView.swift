import SwiftUI
/// Ajustes de la API de Gemini y privacidad de fotos. La clave se guarda solo en Keychain.
struct GeminiSettingsView: View {
    @ObservedObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss
    @State private var apiKeyInput = ""
    @State private var hasStoredKey = KeychainService.hasGeminiAPIKey
    @State private var modelDraft = ""
    @State private var statusMessage: String?
    @State private var savedPhotosCount = MealPhotoStorage.savedCount()
    @State private var confirmDeletePhotos = false
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Estado de la clave")
                        Spacer()
                        Pill(
                            text: hasStoredKey ? "Guardada en Keychain" : "Sin configurar",
                            color: hasStoredKey ? ForjaTheme.green : ForjaTheme.red
                        )
                    }
                    SecureField("Pega tu clave de Google AI Studio", text: $apiKeyInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button("Guardar clave en Keychain") {
                        saveKey()
                    }
                    .disabled(apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if hasStoredKey {
                        Button("Eliminar clave guardada", role: .destructive) {
                            deleteKey()
                        }
                    }
                } header: {
                    Text("Clave de la API de Gemini")
                } footer: {
                    Text("Tu clave vive únicamente en el Keychain cifrado del iPhone. Nunca se sube a GitHub ni se incluye en el código.")
                }
                Section {
                    TextField("gemini-2.5-flash", text: $modelDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button("Guardar modelo") {
                        let trimmed = modelDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                        store.modelName = trimmed.isEmpty ? GeminiVisionClient.defaultModel : trimmed
                        statusMessage = "Modelo actualizado a \(store.modelName)."
                    }
                    Button("Restaurar modelo por defecto") {
                        store.modelName = GeminiVisionClient.defaultModel
                        modelDraft = GeminiVisionClient.defaultModel
                        statusMessage = "Modelo restaurado."
                    }
                } header: {
                    Text("Modelo de visión")
                } footer: {
                    Text("Por defecto usa \(GeminiVisionClient.defaultModel). Si Google cambia el nombre del modelo gratuito, actualízalo aquí sin recompilar.")
                }
                Section {
                    Toggle("Guardar fotos en este teléfono", isOn: $store.savePhotosLocally)
                    HStack {
                        Text("Fotos guardadas en la app")
                        Spacer()
                        Text("\(savedPhotosCount)")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    if savedPhotosCount > 0 {
                        Button("Borrar todas las fotos locales", role: .destructive) {
                            confirmDeletePhotos = true
                        }
                    }
                    Toggle("Aviso de privacidad aceptado", isOn: $store.hasAcceptedPrivacyNotice)
                } header: {
                    Text("Privacidad y almacenamiento")
                } footer: {
                    Text("Al analizar una comida, la imagen se envía a la API de Gemini. En el nivel gratuito Google puede usar los envíos para mejorar sus productos. Si activas el guardado local, las fotos se almacenan solo en la carpeta privada de Forja.")
                }
                if let statusMessage {
                    Section {
                        Text(statusMessage)
                            .font(.footnote)
                            .foregroundStyle(ForjaTheme.green)
                    }
                }
            }
            .navigationTitle("Ajustes de Gemini")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
            .onAppear {
                modelDraft = store.modelName
                hasStoredKey = KeychainService.hasGeminiAPIKey
                savedPhotosCount = MealPhotoStorage.savedCount()
            }
            .alert("¿Borrar todas las fotos?", isPresented: $confirmDeletePhotos) {
                Button("Cancelar", role: .cancel) {}
                Button("Borrar", role: .destructive) {
                    store.deleteAllSavedPhotos()
                    savedPhotosCount = MealPhotoStorage.savedCount()
                    statusMessage = "Fotos locales borradas."
                }
            } message: {
                Text("Se eliminarán las fotos guardadas en el teléfono. Los totales de calorías y macros permanecerán en tu diario.")
            }
        }
    }
    private func saveKey() {
        do {
            try KeychainService.saveGeminiAPIKey(apiKeyInput)
            apiKeyInput = ""
            hasStoredKey = KeychainService.hasGeminiAPIKey
            statusMessage = "Clave guardada de forma segura en el Keychain."
        } catch {
            statusMessage = error.localizedDescription
        }
    }
    private func deleteKey() {
        do {
            try KeychainService.deleteGeminiAPIKey()
            hasStoredKey = false
            statusMessage = "Clave eliminada del Keychain."
        } catch {
            statusMessage = error.localizedDescription
        }
    }
}
#Preview {
    GeminiSettingsView(store: NutritionStore(repository: InMemoryNutritionRepository()))
}
