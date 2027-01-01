import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: ForjaStore
    @StateObject private var nutritionStore = NutritionStore(repository: FileNutritionRepository())
    @State private var showMessage = false

    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Hoy", systemImage: "sun.max.fill") }
            PlanView()
                .tabItem { Label("Plan", systemImage: "list.bullet.rectangle") }
            ProgressTabView()
                .tabItem { Label("Progreso", systemImage: "chart.line.uptrend.xyaxis") }
            CoachView()
                .tabItem { Label("Coach", systemImage: "bubble.left.and.bubble.right") }
            MealPhotoView(store: nutritionStore)
                .tabItem { Label("Comida", systemImage: "fork.knife") }
        }
        .tint(ForjaTheme.accent)
        .environmentObject(nutritionStore)
        .alert("Forja", isPresented: $showMessage) {
            Button("OK", role: .cancel) {
                store.clearMessage()
            }
        } message: {
            Text(store.lastMessage ?? "")
        }
        .onReceive(store.$lastMessage) { message in
            showMessage = message != nil
        }
    }
}

#Preview {
    RootView()
        .environmentObject(ForjaStore(repository: InMemoryRepository()))
}
