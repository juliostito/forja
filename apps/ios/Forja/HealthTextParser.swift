import Foundation

/// Parser del texto que copia el atajo "Forja Salud" de la PWA.
/// Formato: `FORJA;pasos=8123;kcal=512;ejercicio=34;fcr=62;peso=103,2;sueno=7,1`
/// Replica `parseHealth` y `hnum` de `src/extras.js` (coma decimal, miles con punto, etc.).
enum HealthTextParser {
    private static let allowedKeyCharacters = Set("abcdefghijklmnopqrstuvwxyzñáéíóú")

    static func parse(_ text: String?) -> HealthMetrics? {
        guard let text, text.range(of: "FORJA", options: .caseInsensitive) != nil else { return nil }
        var values: [String: String] = [:]
        let parts = text.components(separatedBy: CharacterSet(charactersIn: ";\n|"))
        for part in parts {
            // Equivalente a /^\s*([a-záéíóúñ]+)\s*[=:]\s*(.+)$/i de la PWA:
            // `\s*` consume espacios (incluido \r) al principio y junto al separador,
            // pero `(.+)` no acepta caracteres de salto de línea dentro del valor.
            let trimmed = String(part.drop(while: { $0.isWhitespace }))
            guard !trimmed.isEmpty, let separator = firstSeparator(in: trimmed) else { continue }
            let rawKey = trimmed[..<separator].trimmingCharacters(in: .whitespacesAndNewlines)
            let rest = trimmed[trimmed.index(after: separator)...]
            let remainder = rest.drop(while: { $0.isWhitespace })
            let value: String
            if remainder.isEmpty {
                // Si tras el separador solo hay espacios horizontales, `\s*` retrocede
                // para que `(.+)` case con el último espacio y la clave queda vacía
                // (la PWA devuelve null para esa clave). Si no hay nada o termina en
                // salto de línea, el patrón no casa y no se toca el valor anterior.
                guard let last = rest.last, !isLineTerminator(last) else { continue }
                value = ""
            } else {
                guard !remainder.contains(where: isLineTerminator) else { continue }
                value = String(remainder)
            }
            guard !rawKey.isEmpty else { continue }
            let key = rawKey.lowercased()
            guard key.allSatisfy({ allowedKeyCharacters.contains($0) }) else { continue }
            values[key] = value
        }

        let metrics = HealthMetrics(
            steps: parseInteger(values["pasos"]),
            kcal: parseInteger(values["kcal"]),
            exMin: parseInteger(values["ejercicio"]),
            rhr: parseInteger(values["fcr"]),
            weight: parseDecimal(values["peso"]),
            // La PWA prioriza "sueno" y solo usa "sueño" si no aparece la primera.
            sleep: parseDecimal(values["sueno"] ?? values["sueño"])
        )
        return metrics.hasAnyValue ? metrics : nil
    }

    private static func firstSeparator(in text: String) -> String.Index? {
        let equals = text.firstIndex(of: "=")
        let colon = text.firstIndex(of: ":")
        switch (equals, colon) {
        case let (e?, c?): return min(e, c)
        case let (e?, nil): return e
        case let (nil, c?): return c
        default: return nil
        }
    }

    private static func isLineTerminator(_ character: Character) -> Bool {
        character == "\r" || character == "\n" || character == "\u{2028}" || character == "\u{2029}"
    }

    private static func parseInteger(_ raw: String?) -> Int? {
        guard let value = parseNumber(raw, integer: true), let integer = Int(exactly: value) else { return nil }
        return integer
    }

    private static func parseDecimal(_ raw: String?) -> Double? {
        parseNumber(raw, integer: false)
    }

    /// Equivalente a `hnum(v, int)` de la PWA.
    private static func parseNumber(_ raw: String?, integer: Bool) -> Double? {
        guard let raw else { return nil }
        var filtered = ""
        for scalar in raw.unicodeScalars {
            if scalar.value >= 48 && scalar.value <= 57 { filtered.unicodeScalars.append(scalar) }
            else if scalar == "." || scalar == "," { filtered.unicodeScalars.append(scalar) }
        }
        guard !filtered.isEmpty else { return nil }
        var x = filtered
        if x.contains(",") && x.contains(".") {
            x = x.replacingOccurrences(of: ".", with: "")
            replaceFirstComma(in: &x)
        } else if x.contains(",") {
            replaceFirstComma(in: &x)
        } else if integer && isThousandsGrouped(x) {
            x = x.replacingOccurrences(of: ".", with: "")
        }
        guard let number = parseLeadingNumber(x), number.isFinite else { return nil }
        if integer {
            return number.rounded()
        }
        return (number * 10).rounded() / 10
    }

    /// `^\\d{1,3}(\\.\\d{3})+$`
    private static func isThousandsGrouped(_ text: String) -> Bool {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count >= 2 else { return false }
        guard (1...3).contains(parts[0].count) else { return false }
        for part in parts.dropFirst() {
            guard part.count == 3 else { return false }
            guard part.allSatisfy({ $0.isASCII && $0.isNumber }) else { return false }
        }
        return parts[0].allSatisfy({ $0.isASCII && $0.isNumber })
    }

    /// Como `x.replace(",", ".")` de JavaScript: solo reemplaza la primera coma.
    private static func replaceFirstComma(in text: inout String) {
        guard let comma = text.firstIndex(of: ",") else { return }
        let next = text.index(after: comma)
        text.replaceSubrange(comma..<next, with: ".")
    }

    /// `parseFloat` de JavaScript: toma el prefijo numérico más largo y devuelve nil si no hay dígitos.
    private static func parseLeadingNumber(_ text: String) -> Double? {
        var result = ""
        var seenDot = false
        var seenDigit = false
        for character in text {
            if character.isASCII && character.isNumber {
                result.append(character)
                seenDigit = true
            } else if character == ".", !seenDot {
                if !seenDigit {
                    // parseFloat(".5") es válido; se conserva el punto inicial.
                    result.append(character)
                    seenDot = true
                } else {
                    result.append(character)
                    seenDot = true
                }
            } else {
                break
            }
        }
        guard seenDigit, let number = Double(result) else { return nil }
        return number
    }
}
