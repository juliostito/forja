import SwiftUI
import UIKit

enum ForjaTheme {
    static let accent = Color(red: 0.82, green: 0.45, blue: 0.15)
    static let blue = Color(red: 0.17, green: 0.42, blue: 0.62)
    static let green = Color(red: 0.20, green: 0.55, blue: 0.35)
    static let red = Color(red: 0.75, green: 0.22, blue: 0.20)
    static let page = Color(uiColor: .systemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
}

struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ForjaTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

extension View {
    func forjaCard() -> some View {
        modifier(CardModifier())
    }
}

/// Pequeña etiqueta redondeada para estados y datos sueltos.
struct Pill: View {
    let text: String
    var color: Color = ForjaTheme.accent

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}

struct StatBox: View {
    let title: String
    let value: String
    var detail: String?
    var color: Color = ForjaTheme.accent

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title2.weight(.bold))
                .foregroundStyle(color)
            if let detail {
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .forjaCard()
    }
}
