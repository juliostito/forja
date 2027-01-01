import SwiftUI
import SwiftData

@main
@MainActor
struct ForjaApp: App {
    @StateObject private var store: ForjaStore
    private let container: ModelContainer?

    init() {
        let repository: ForjaRepository
        do {
            let created = try SwiftDataRepository.makeContainer(inMemory: false)
            container = created
            repository = SwiftDataRepository(context: created.mainContext)
        } catch {
            // Si el almacén local no se puede abrir, la app sigue funcionando en memoria
            // para esta sesión en lugar de cerrarse.
            container = nil
            repository = InMemoryRepository()
        }
        _store = StateObject(wrappedValue: ForjaStore(repository: repository))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
        }
    }
}
