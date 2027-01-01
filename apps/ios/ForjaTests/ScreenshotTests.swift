import XCTest
import SwiftUI
@testable import Forja

/// Renderiza las pantallas principales a PNG para revisarlas sin abrir la app.
/// Las imágenes se escriben en FORJA_SHOTS_DIR (o en el directorio temporal si no está).
@MainActor
final class ScreenshotTests: XCTestCase {
    private func render<V: View>(_ name: String, _ view: V) throws {
        let framed = view
            .frame(width: 390, height: 844)
            .background(Color(uiColor: .systemGroupedBackground))
        let renderer = ImageRenderer(content: framed)
        renderer.scale = 2
        guard let image = renderer.uiImage, let png = image.pngData() else {
            XCTFail("No se pudo renderizar \(name)")
            return
        }
        let dir = ProcessInfo.processInfo.environment["FORJA_SHOTS_DIR"] ?? NSTemporaryDirectory()
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        try png.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        XCTAssertGreaterThan(png.count, 1000, "Captura vacía: \(name)")
    }

    func testRenderMainScreens() throws {
        let start = Calendar.current.startOfDay(for: Date())
        let profile = UserProfile(startDate: start)
        let store = ForjaStore(repository: InMemoryRepository(profile: profile))
        let nutrition = NutritionStore(repository: InMemoryNutritionRepository())

        try render("01-hoy", TodayView()
            .environmentObject(store)
            .environmentObject(nutrition))
        try render("02-plan", PlanView()
            .environmentObject(store))
        try render("03-progreso", ProgressTabView()
            .environmentObject(store)
            .environmentObject(nutrition))
        try render("04-coach", CoachView()
            .environmentObject(store)
            .environmentObject(nutrition))
        try render("05-comida", MealPhotoView(store: nutrition))
    }
}
