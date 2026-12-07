import Foundation

public enum Language: Sendable {
    case english
    case italian

    public static let current: Language = {
        let preferredLanguage = Locale.preferredLanguages.first ?? "en"
        return preferredLanguage.hasPrefix("it") ? .italian : .english
    }()
}

public func localized(_ english: String, _ italian: String, language: Language = .current) -> String {
    switch language {
    case .english:
        return english
    case .italian:
        return italian
    }
}
