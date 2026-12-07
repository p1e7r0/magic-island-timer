import Carbon.HIToolbox
import IslandCore

struct IslandShortcut: Identifiable {
    enum Action {
        case startLast
        case startPreset(index: Int)
        case togglePause
        case stop
        case openSettings
    }

    let keyCode: Int
    let keyLabel: String
    let action: Action

    var id: Int { keyCode }

    static let modifiers = controlKey | optionKey | cmdKey
    static let modifierLabels = ["⌃", "⌥", "⌘"]

    private static let presetKeyCodes = [
        kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
        kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9,
    ]

    static let all: [IslandShortcut] = [
        IslandShortcut(keyCode: kVK_ANSI_T, keyLabel: "T", action: .startLast),
    ] + presetKeyCodes.enumerated().map { index, keyCode in
        IslandShortcut(keyCode: keyCode, keyLabel: "\(index + 1)", action: .startPreset(index: index))
    } + [
        IslandShortcut(keyCode: kVK_ANSI_P, keyLabel: "P", action: .togglePause),
        IslandShortcut(keyCode: kVK_ANSI_X, keyLabel: "X", action: .stop),
        IslandShortcut(keyCode: kVK_ANSI_Comma, keyLabel: ",", action: .openSettings),
    ]

    struct Description: Identifiable {
        let title: String
        let keyLabel: String

        var id: String { keyLabel }
    }

    static var descriptions: [Description] {
        [
            Description(title: localized("Start the last timer", "Avvia l'ultimo timer"), keyLabel: "T"),
            Description(title: localized("Start a favorite by position", "Avvia un preferito per posizione"), keyLabel: "1…9"),
            Description(title: localized("Pause / resume", "Pausa / riprendi"), keyLabel: "P"),
            Description(title: localized("Stop the timer", "Ferma il timer"), keyLabel: "X"),
            Description(title: localized("Open the settings", "Apri le impostazioni"), keyLabel: ","),
        ]
    }
}
