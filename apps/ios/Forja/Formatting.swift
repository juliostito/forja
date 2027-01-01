import Foundation

enum Formatting {
    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_CL")
        formatter.dateFormat = "EEE d MMM"
        return formatter
    }()

    private static let fullDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_CL")
        formatter.dateFormat = "EEEE d 'de' MMMM"
        return formatter
    }()

    /// "lun 5 ene" a partir de una clave `yyyy-MM-dd`.
    static func dayTitle(_ key: String, calendar: Calendar = .current) -> String {
        guard let date = DayKey.date(from: key, calendar: calendar) else { return key }
        return dayFormatter.string(from: date).replacingOccurrences(of: ".", with: "")
    }

    static func fullDayTitle(_ key: String, calendar: Calendar = .current) -> String {
        guard let date = DayKey.date(from: key, calendar: calendar) else { return key }
        return fullDayFormatter.string(from: date).capitalizedFirst
    }

    static func dayTitle(for date: Date) -> String {
        dayFormatter.string(from: date).replacingOccurrences(of: ".", with: "")
    }

    static func kg(_ value: Double) -> String {
        "\(Exercise.formatKg(value)) kg"
    }

    static func oneDecimal(_ value: Double) -> String {
        String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",")
    }

    /// Acepta coma o punto decimal; cualquier otra cosa devuelve nil.
    static func parseDecimal(_ text: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let normalized = trimmed.replacingOccurrences(of: ",", with: ".")
        guard let value = Double(normalized), value.isFinite else { return nil }
        return value
    }

    static func parseInt(_ text: String) -> Int? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let value = Int(trimmed) else { return nil }
        return value
    }

    /// Segundos como "1:30" o "45 s".
    static func restTime(_ seconds: Int) -> String {
        if seconds >= 60 {
            return String(format: "%d:%02d", seconds / 60, seconds % 60)
        }
        return "\(seconds) s"
    }

    /// Hora "HH:mm" válida (00:00 a 23:59).
    static func isValidTime(_ text: String) -> Bool {
        let parts = text.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2,
              parts[0].count == 2, parts[1].count == 2,
              let hour = Int(parts[0]), let minute = Int(parts[1]),
              hour >= 0, hour < 24, minute >= 0, minute < 60 else { return false }
        return true
    }
}

private extension String {
    var capitalizedFirst: String {
        guard let first else { return self }
        return first.uppercased() + dropFirst()
    }
}
