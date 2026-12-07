import Foundation

public enum IslandCommand: Equatable, Sendable {
    case startLast
    case start(words: [String])
    case stop
    case togglePause
    case status
    case list
    case savePreset(name: String, durationText: String)
    case removePreset(name: String)
    case settings
    case quit
    case help
}

public struct CommandError: Error, Equatable, Sendable {
    public var message: String
}

public enum CommandParser {
    public static func parse(_ arguments: [String], language: Language = .current) throws -> IslandCommand {
        guard let keyword = arguments.first?.lowercased() else { return .startLast }
        let rest = Array(arguments.dropFirst())
        switch keyword {
        case "stop":
            return .stop
        case "pause", "resume":
            return .togglePause
        case "status":
            return .status
        case "list", "ls":
            return .list
        case "settings":
            return .settings
        case "quit":
            return .quit
        case "help", "-h", "--help":
            return .help
        case "save":
            guard rest.count >= 2, let durationText = rest.last else {
                throw CommandError(message: localized(
                    "Usage: island save <name> <duration>",
                    "Uso: island save <nome> <durata>",
                    language: language
                ))
            }
            return .savePreset(name: rest.dropLast().joined(separator: " "), durationText: durationText)
        case "rm":
            guard !rest.isEmpty else {
                throw CommandError(message: localized(
                    "Usage: island rm <name>",
                    "Uso: island rm <nome>",
                    language: language
                ))
            }
            return .removePreset(name: rest.joined(separator: " "))
        default:
            return .start(words: arguments)
        }
    }
}

public struct CommandOutcome: Equatable, Sendable {
    public var message: String
    public var succeeded = true
    public var changedStore = false
    public var needsRunningApplication = false
    public var requestsQuit = false
    public var requestsSettings = false

    static func failure(_ message: String) -> CommandOutcome {
        CommandOutcome(message: message, succeeded: false)
    }
}

public enum CommandRunner {
    public static func usage(language: Language = .current) -> String {
        localized(
            """
            island                  start the last timer
            island 25               25 minutes (also 90s, 1h30m, 2:30)
            island 10 pasta         timer with a name
            island focus            start a favorite by name
            island pause            pause / resume
            island stop             stop the timer
            island status           remaining time
            island list             list the favorites
            island save tea 3m      save a favorite
            island rm tea           delete a favorite
            island settings         open the settings
            island quit             quit the island
            """,
            """
            island                  avvia l'ultimo timer
            island 25               25 minuti (anche 90s, 1h30m, 2:30)
            island 10 pasta         timer con un nome
            island focus            avvia un preferito per nome
            island pause            pausa / riprendi
            island stop             ferma il timer
            island status           tempo rimanente
            island list             elenco dei preferiti
            island save tè 3m       salva un preferito
            island rm tè            elimina un preferito
            island settings         apre le impostazioni
            island quit             chiude l'isola
            """,
            language: language
        )
    }

    public static func run(
        _ command: IslandCommand,
        on store: inout IslandStore,
        now: Date,
        language: Language = .current
    ) -> CommandOutcome {
        func text(_ english: String, _ italian: String) -> String {
            localized(english, italian, language: language)
        }
        let noActiveTimer = text("No active timer", "Nessun timer attivo")

        switch command {
        case .startLast:
            guard let timer = store.startLast(at: now) else {
                return .failure(text("No timer to start. Try: island 25", "Nessun timer da avviare. Prova: island 25"))
            }
            return started(timer)
        case .start(let words):
            if let first = words.first, let seconds = DurationParser.seconds(from: first) {
                let name = words.dropFirst().joined(separator: " ")
                return started(store.start(Preset(name: name.isEmpty ? "Timer" : name, seconds: seconds), at: now))
            }
            let query = words.joined(separator: " ")
            guard let preset = store.preset(matching: query) else {
                let available = store.presets.map(\.name).joined(separator: ", ")
                return .failure(text(
                    "No favorite “\(query)”. Available: \(available)",
                    "Nessun preferito «\(query)». Disponibili: \(available)"
                ))
            }
            return started(store.start(preset, at: now))
        case .stop:
            guard store.stop() else { return CommandOutcome(message: noActiveTimer) }
            return CommandOutcome(message: text("■ Timer stopped", "■ Timer fermato"), changedStore: true)
        case .togglePause:
            guard let timer = store.togglePause(at: now) else { return CommandOutcome(message: noActiveTimer) }
            let clock = ClockFormatter.clock(seconds: timer.displaySeconds(at: now))
            let message = timer.isPaused
                ? text("⏸ Paused · \(clock)", "⏸ In pausa · \(clock)")
                : text("▶ Resumed · \(clock)", "▶ Ripreso · \(clock)")
            return CommandOutcome(message: message, changedStore: true, needsRunningApplication: true)
        case .status:
            guard let timer = store.activeTimer else { return CommandOutcome(message: noActiveTimer) }
            if timer.isFinished(at: now) {
                return CommandOutcome(message: "\(timer.name) · \(text("finished", "terminato"))")
            }
            let clock = ClockFormatter.clock(seconds: timer.displaySeconds(at: now))
            let message = timer.isPaused
                ? "\(timer.name) · \(text("paused", "in pausa")) · \(clock)"
                : "\(timer.name) · \(clock)"
            return CommandOutcome(message: message)
        case .list:
            guard !store.presets.isEmpty else {
                return CommandOutcome(message: text(
                    "No favorites. Try: island save focus 25m",
                    "Nessun preferito. Prova: island save focus 25m"
                ))
            }
            return CommandOutcome(message: list(of: store))
        case .savePreset(let name, let durationText):
            guard let preset = Preset(name: name, durationText: durationText) else {
                return .failure(text("Invalid duration: \(durationText)", "Durata non valida: \(durationText)"))
            }
            store.savePreset(preset)
            let duration = ClockFormatter.compact(seconds: preset.seconds)
            return CommandOutcome(
                message: text("Saved \(preset.name) · \(duration)", "Salvato \(preset.name) · \(duration)"),
                changedStore: true
            )
        case .removePreset(let name):
            guard let removed = store.removePreset(matching: name) else {
                return .failure(text("No favorite “\(name)”", "Nessun preferito «\(name)»"))
            }
            return CommandOutcome(
                message: text("Deleted \(removed.name)", "Eliminato \(removed.name)"),
                changedStore: true
            )
        case .settings:
            return CommandOutcome(
                message: text("Settings opened", "Impostazioni aperte"),
                needsRunningApplication: true,
                requestsSettings: true
            )
        case .quit:
            return CommandOutcome(message: text("Island closed", "Isola chiusa"), requestsQuit: true)
        case .help:
            return CommandOutcome(message: usage(language: language))
        }
    }

    private static func started(_ timer: ActiveTimer) -> CommandOutcome {
        CommandOutcome(
            message: "▶ \(timer.name) · \(ClockFormatter.clock(seconds: timer.totalSeconds))",
            changedStore: true,
            needsRunningApplication: true
        )
    }

    private static func list(of store: IslandStore) -> String {
        let width = store.presets.map(\.name.count).max() ?? 0
        return store.presets.enumerated().map { index, preset in
            let paddedName = preset.name.padding(toLength: width, withPad: " ", startingAt: 0)
            return "\(index + 1)  \(paddedName)  \(ClockFormatter.compact(seconds: preset.seconds))"
        }.joined(separator: "\n")
    }
}
