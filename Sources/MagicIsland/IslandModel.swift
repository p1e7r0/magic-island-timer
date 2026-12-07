import AppKit
import IslandCore
import Observation

@MainActor
@Observable
final class IslandModel {
    private(set) var store: IslandStore
    private(set) var remainingSeconds = 0
    private(set) var displayName = ""
    private(set) var isRinging = false
    private(set) var isOpen = false
    private(set) var isHovering = false
    private(set) var isCustomizing = false
    private(set) var customSeconds = CustomDuration.defaultSeconds
    var geometry = IslandGeometry.fallback

    @ObservationIgnored var settingsRequestHandler: (@MainActor () -> Void)?

    @ObservationIgnored private let storeFile: StoreFile
    @ObservationIgnored private var tickTimer: Timer?
    @ObservationIgnored private var hoverTask: Task<Void, Never>?
    @ObservationIgnored private var chimeTask: Task<Void, Never>?

    private static let staleFinishedInterval: TimeInterval = 10 * 60
    private static let chimeRepetitionCount = 4

    init(storeFile: StoreFile) {
        self.storeFile = storeFile
        var loadedStore = storeFile.load()
        let now = Date()
        if let timer = loadedStore.activeTimer,
           let endDate = timer.endDate,
           now.timeIntervalSince(endDate) > Self.staleFinishedInterval {
            loadedStore.stop()
            try? storeFile.save(loadedStore)
        }
        store = loadedStore
        refresh()
    }

    var presentation: IslandPresentation {
        guard store.activeTimer != nil else {
            guard isOpen else { return .idle }
            return isCustomizing ? .custom : .picker
        }
        if isRinging { return .finished }
        return isOpen ? .expanded : .compact
    }

    var isPaused: Bool { store.activeTimer?.isPaused ?? false }

    var showsHours: Bool { remainingSeconds >= 3600 }

    var layout: IslandLayout {
        layout(for: presentation, isHovering: isHovering)
    }

    func layout(for presentation: IslandPresentation, isHovering: Bool = false) -> IslandLayout {
        IslandLayout.make(
            presentation: presentation,
            geometry: geometry,
            presetCount: store.presets.count,
            showsHours: showsHours,
            isHovering: isHovering
        )
    }

    func start(_ preset: Preset) {
        setOpen(false)
        mutate { $0.start(preset, at: Date()) }
    }

    func startLast() {
        setOpen(false)
        mutate { $0.startLast(at: Date()) }
    }

    func startPreset(at index: Int) {
        guard store.presets.indices.contains(index) else { return }
        start(store.presets[index])
    }

    func restart() {
        guard let timer = store.activeTimer else { return }
        start(Preset(name: timer.name, seconds: timer.totalSeconds))
    }

    func togglePause() {
        mutate { $0.togglePause(at: Date()) }
    }

    func stop() {
        setOpen(false)
        mutate { $0.stop() }
    }

    func beginCustomTimer() {
        isCustomizing = true
    }

    func adjustCustomTimer(steps: Int) {
        customSeconds = CustomDuration.adjusted(customSeconds, steps: steps)
    }

    func startCustomTimer() {
        start(Preset(name: "Timer", seconds: customSeconds))
    }

    func replacePresets(_ presets: [Preset]) {
        mutate { $0.replacePresets(presets) }
    }

    func openSettings() {
        setOpen(false)
        settingsRequestHandler?()
    }

    func handleIslandTap() {
        switch presentation {
        case .compact:
            setOpen(true)
        case .expanded:
            setOpen(false)
        case .finished:
            stop()
        case .custom:
            isCustomizing = false
        case .idle, .picker:
            break
        }
    }

    func setHovering(_ hovering: Bool) {
        guard hovering != isHovering else { return }
        isHovering = hovering
        hoverTask?.cancel()
        if hovering, presentation == .idle {
            hoverTask = Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(120))
                guard !Task.isCancelled, let self, self.isHovering, self.presentation == .idle else { return }
                self.setOpen(true)
            }
        } else if !hovering, isOpen {
            hoverTask = Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(450))
                guard !Task.isCancelled, let self, !self.isHovering else { return }
                self.setOpen(false)
            }
        }
    }

    func reloadStore() {
        let reloadedStore = storeFile.load()
        guard reloadedStore != store else { return }
        let startedNewTimer = reloadedStore.activeTimer != nil
            && reloadedStore.activeTimer != store.activeTimer
            && reloadedStore.activeTimer?.isPaused == false
        if startedNewTimer || (reloadedStore.activeTimer == nil && store.activeTimer != nil) {
            setOpen(false)
        }
        store = reloadedStore
        refresh()
    }

    private func setOpen(_ open: Bool) {
        isOpen = open
        if !open {
            isCustomizing = false
        }
    }

    private func mutate(_ change: (inout IslandStore) -> Void) {
        var updatedStore = storeFile.load()
        change(&updatedStore)
        store = updatedStore
        try? storeFile.save(updatedStore)
        refresh()
    }

    private func refresh() {
        tickTimer?.invalidate()
        tickTimer = nil
        guard let timer = store.activeTimer else {
            setRinging(false)
            return
        }
        let now = Date()
        let remaining = timer.remainingSeconds(at: now)
        displayName = timer.name
        remainingSeconds = timer.displaySeconds(at: now)
        if timer.isPaused {
            setRinging(false)
        } else if remaining <= 0 {
            setRinging(true)
        } else {
            setRinging(false)
            let untilNextSecond = remaining - (remaining.rounded(.up) - 1)
            scheduleTick(after: untilNextSecond + 0.002)
        }
    }

    private func scheduleTick(after delay: TimeInterval) {
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refresh()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        tickTimer = timer
    }

    private func setRinging(_ ringing: Bool) {
        guard ringing != isRinging else { return }
        isRinging = ringing
        chimeTask?.cancel()
        chimeTask = nil
        guard ringing else { return }
        chimeTask = Task {
            for _ in 0..<Self.chimeRepetitionCount {
                NSSound(named: "Glass")?.play()
                try? await Task.sleep(for: .milliseconds(1500))
                if Task.isCancelled { return }
            }
        }
    }
}
