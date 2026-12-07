import Foundation

public struct Preset: Codable, Equatable, Identifiable, Sendable {
    public var name: String
    public var seconds: Int

    public var id: String { name.lowercased() }

    public init(name: String, seconds: Int) {
        self.name = name
        self.seconds = seconds
    }

    public init?(name: String, durationText: String) {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty, let seconds = DurationParser.seconds(from: durationText) else { return nil }
        self.init(name: trimmedName, seconds: seconds)
    }
}

public struct ActiveTimer: Codable, Equatable, Sendable {
    public var name: String
    public var totalSeconds: Int
    public var endDate: Date?
    public var pausedRemainingSeconds: Double?

    public init(name: String, totalSeconds: Int, endDate: Date?, pausedRemainingSeconds: Double? = nil) {
        self.name = name
        self.totalSeconds = totalSeconds
        self.endDate = endDate
        self.pausedRemainingSeconds = pausedRemainingSeconds
    }

    public var isPaused: Bool { pausedRemainingSeconds != nil }

    public func remainingSeconds(at now: Date) -> Double {
        if let pausedRemainingSeconds { return pausedRemainingSeconds }
        guard let endDate else { return 0 }
        return max(0, endDate.timeIntervalSince(now))
    }

    public func displaySeconds(at now: Date) -> Int {
        Int(remainingSeconds(at: now).rounded(.up))
    }

    public func isFinished(at now: Date) -> Bool {
        !isPaused && remainingSeconds(at: now) <= 0
    }
}

public struct IslandStore: Codable, Equatable, Sendable {
    public var presets: [Preset]
    public var lastTimer: Preset?
    public var activeTimer: ActiveTimer?

    public init(presets: [Preset], lastTimer: Preset? = nil, activeTimer: ActiveTimer? = nil) {
        self.presets = presets
        self.lastTimer = lastTimer
        self.activeTimer = activeTimer
    }

    public static var initial: IslandStore { defaults(language: .current) }

    public static func defaults(language: Language) -> IslandStore {
        IslandStore(presets: [
            Preset(name: "Focus", seconds: 25 * 60),
            Preset(name: localized("Break", "Pausa", language: language), seconds: 5 * 60),
            Preset(name: localized("Tea", "Tè", language: language), seconds: 3 * 60),
            Preset(name: localized("Long", "Lungo", language: language), seconds: 50 * 60),
        ])
    }

    @discardableResult
    public mutating func start(_ preset: Preset, at now: Date) -> ActiveTimer {
        let timer = ActiveTimer(
            name: preset.name,
            totalSeconds: preset.seconds,
            endDate: now.addingTimeInterval(Double(preset.seconds))
        )
        activeTimer = timer
        lastTimer = preset
        return timer
    }

    @discardableResult
    public mutating func startLast(at now: Date) -> ActiveTimer? {
        guard let preset = lastTimer ?? presets.first else { return nil }
        return start(preset, at: now)
    }

    @discardableResult
    public mutating func togglePause(at now: Date) -> ActiveTimer? {
        guard var timer = activeTimer else { return nil }
        if let pausedRemainingSeconds = timer.pausedRemainingSeconds {
            timer.endDate = now.addingTimeInterval(pausedRemainingSeconds)
            timer.pausedRemainingSeconds = nil
        } else if !timer.isFinished(at: now) {
            timer.pausedRemainingSeconds = timer.remainingSeconds(at: now)
            timer.endDate = nil
        }
        activeTimer = timer
        return timer
    }

    @discardableResult
    public mutating func stop() -> Bool {
        guard activeTimer != nil else { return false }
        activeTimer = nil
        return true
    }

    public mutating func savePreset(_ preset: Preset) {
        if let index = presets.firstIndex(where: { $0.id == preset.id }) {
            presets[index] = preset
        } else {
            presets.append(preset)
        }
    }

    public mutating func replacePresets(_ newPresets: [Preset]) {
        var seenIdentifiers = Set<String>()
        presets = newPresets.filter { seenIdentifiers.insert($0.id).inserted }
    }

    @discardableResult
    public mutating func removePreset(matching query: String) -> Preset? {
        guard let preset = preset(matching: query) else { return nil }
        presets.removeAll { $0.id == preset.id }
        return preset
    }

    public func preset(matching query: String) -> Preset? {
        let normalizedQuery = Self.normalized(query)
        guard !normalizedQuery.isEmpty else { return nil }
        if let exactMatch = presets.first(where: { Self.normalized($0.name) == normalizedQuery }) {
            return exactMatch
        }
        let prefixMatches = presets.filter { Self.normalized($0.name).hasPrefix(normalizedQuery) }
        return prefixMatches.count == 1 ? prefixMatches[0] : nil
    }

    private static func normalized(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespaces)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }
}
