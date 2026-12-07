import Foundation

public enum DurationParser {
    private static let secondsPerUnit: [Character: Double] = ["h": 3600, "m": 60, "s": 1]
    private static let maximumSeconds = 99 * 3600

    public static func seconds(from text: String) -> Int? {
        let normalized = text.trimmingCharacters(in: .whitespaces).lowercased()
        guard !normalized.isEmpty else { return nil }
        if normalized.contains(":") {
            return clockSeconds(from: normalized)
        }
        if let minutes = Double(normalized.replacingOccurrences(of: ",", with: ".")) {
            return validated(minutes * 60)
        }
        return unitSeconds(from: normalized)
    }

    private static func clockSeconds(from text: String) -> Int? {
        let components = text.split(separator: ":", omittingEmptySubsequences: false).map { Int($0) }
        guard (2...3).contains(components.count), !components.contains(nil) else { return nil }
        let total = components.compactMap { $0 }.reduce(0) { $0 * 60 + $1 }
        return validated(Double(total))
    }

    private static func unitSeconds(from text: String) -> Int? {
        var total = 0.0
        var numberText = ""
        var previousUnitSeconds: Double?
        for character in text {
            if character.isNumber || character == "." || character == "," {
                numberText.append(character == "," ? "." : character)
            } else if let unitSeconds = secondsPerUnit[character] {
                guard let value = Double(numberText) else { return nil }
                total += value * unitSeconds
                numberText = ""
                previousUnitSeconds = unitSeconds
            } else if character != " " {
                return nil
            }
        }
        if !numberText.isEmpty {
            guard let value = Double(numberText), let previousUnitSeconds, previousUnitSeconds > 1 else { return nil }
            total += value * previousUnitSeconds / 60
        }
        return validated(total)
    }

    private static func validated(_ seconds: Double) -> Int? {
        let rounded = Int(seconds.rounded())
        guard rounded >= 1, rounded <= maximumSeconds else { return nil }
        return rounded
    }
}
