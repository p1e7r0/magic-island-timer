import Foundation
import Testing

@testable import IslandCore

private let referenceDate = Date(timeIntervalSince1970: 1_800_000_000)
private let italianDefaults = IslandStore.defaults(language: .italian)

@Suite struct DurationParsing {
    @Test(arguments: [
        ("25", 1500),
        ("1.5", 90),
        ("90s", 90),
        ("25m", 1500),
        ("1h", 3600),
        ("1h30m", 5400),
        ("1h30", 5400),
        ("2m30s", 150),
        ("2:30", 150),
        ("1:00:00", 3600),
    ])
    func acceptsCommonNotations(text: String, expectedSeconds: Int) {
        #expect(DurationParser.seconds(from: text) == expectedSeconds)
    }

    @Test(arguments: ["", "focus", "tè", "0", "m", "1:2:3:4", "5x"])
    func rejectsTextThatIsNotADuration(text: String) {
        #expect(DurationParser.seconds(from: text) == nil)
    }
}

@Suite struct ClockFormatting {
    @Test func showsMinutesAndSecondsBelowOneHour() {
        #expect(ClockFormatter.clock(seconds: 1499) == "24:59")
        #expect(ClockFormatter.clock(seconds: 5) == "0:05")
    }

    @Test func showsHoursFromOneHour() {
        #expect(ClockFormatter.clock(seconds: 3723) == "1:02:03")
    }

    @Test func describesDurationsCompactly() {
        #expect(ClockFormatter.compact(seconds: 1500) == "25m")
        #expect(ClockFormatter.compact(seconds: 5400) == "1h 30m")
        #expect(ClockFormatter.compact(seconds: 45) == "45s")
    }
}

@Suite struct TimerLifecycle {
    @Test func aStartedTimerCountsDownToZero() {
        var store = italianDefaults
        store.start(Preset(name: "Focus", seconds: 1500), at: referenceDate)

        #expect(store.activeTimer?.displaySeconds(at: referenceDate) == 1500)
        #expect(store.activeTimer?.displaySeconds(at: referenceDate.addingTimeInterval(60.5)) == 1440)
        #expect(store.activeTimer?.isFinished(at: referenceDate.addingTimeInterval(1499)) == false)
        #expect(store.activeTimer?.isFinished(at: referenceDate.addingTimeInterval(1500)) == true)
    }

    @Test func aPausedTimerKeepsItsRemainingTimeUntilResumed() {
        var store = italianDefaults
        store.start(Preset(name: "Focus", seconds: 600), at: referenceDate)
        store.togglePause(at: referenceDate.addingTimeInterval(100))

        let muchLater = referenceDate.addingTimeInterval(5000)
        #expect(store.activeTimer?.isPaused == true)
        #expect(store.activeTimer?.displaySeconds(at: muchLater) == 500)
        #expect(store.activeTimer?.isFinished(at: muchLater) == false)

        store.togglePause(at: muchLater)
        #expect(store.activeTimer?.isPaused == false)
        #expect(store.activeTimer?.displaySeconds(at: muchLater.addingTimeInterval(100)) == 400)
    }

    @Test func startingWithoutArgumentsRepeatsTheLastTimer() {
        var store = italianDefaults
        store.start(Preset(name: "Pasta", seconds: 480), at: referenceDate)
        store.stop()

        let restarted = store.startLast(at: referenceDate.addingTimeInterval(1000))

        #expect(restarted?.name == "Pasta")
        #expect(restarted?.totalSeconds == 480)
    }

    @Test func theFirstPresetIsUsedWhenNoTimerWasEverStarted() {
        var store = italianDefaults
        #expect(store.startLast(at: referenceDate)?.name == "Focus")
    }

    @Test func nothingStartsWithoutPresetsOrHistory() {
        var store = IslandStore(presets: [])
        #expect(store.startLast(at: referenceDate) == nil)
        #expect(store.activeTimer == nil)
    }
}

@Suite struct PresetLookup {
    @Test func matchesIgnoringCaseAndAccents() {
        #expect(italianDefaults.preset(matching: "te")?.name == "Tè")
        #expect(italianDefaults.preset(matching: "FOCUS")?.name == "Focus")
    }

    @Test func matchesAnUnambiguousPrefix() {
        #expect(italianDefaults.preset(matching: "fo")?.name == "Focus")
    }

    @Test func refusesAnAmbiguousPrefix() {
        let store = IslandStore(presets: [
            Preset(name: "Pausa", seconds: 300),
            Preset(name: "Pasta", seconds: 480),
        ])
        #expect(store.preset(matching: "pa") == nil)
    }

    @Test func savingAnExistingNameReplacesItsDuration() {
        var store = italianDefaults
        store.savePreset(Preset(name: "focus", seconds: 1800))

        #expect(store.presets.count == italianDefaults.presets.count)
        #expect(store.preset(matching: "focus")?.seconds == 1800)
    }
}

@Suite struct Favorites {
    @Test func aFavoriteNeedsANameAndAReadableDuration() {
        #expect(Preset(name: "  Lettura ", durationText: "45m") == Preset(name: "Lettura", seconds: 2700))
        #expect(Preset(name: "", durationText: "45m") == nil)
        #expect(Preset(name: "Lettura", durationText: "tanto") == nil)
    }

    @Test func replacingFavoritesKeepsTheirOrderAndDropsRepeatedNames() {
        var store = italianDefaults
        store.replacePresets([
            Preset(name: "Lettura", seconds: 2700),
            Preset(name: "Focus", seconds: 1500),
            Preset(name: "lettura", seconds: 60),
        ])

        #expect(store.presets == [Preset(name: "Lettura", seconds: 2700), Preset(name: "Focus", seconds: 1500)])
    }

    @Test func defaultFavoritesAreNamedInTheRequestedLanguage() {
        #expect(IslandStore.defaults(language: .english).presets.map(\.name) == ["Focus", "Break", "Tea", "Long"])
        #expect(IslandStore.defaults(language: .italian).presets.map(\.name) == ["Focus", "Pausa", "Tè", "Lungo"])
    }
}

@Suite struct CustomTimerSteps {
    @Test func shortDurationsMoveByOneMinute() {
        #expect(CustomDuration.adjusted(600, steps: 1) == 660)
        #expect(CustomDuration.adjusted(600, steps: -3) == 420)
    }

    @Test func longDurationsMoveByFiveMinutes() {
        #expect(CustomDuration.adjusted(1800, steps: 1) == 2100)
        #expect(CustomDuration.adjusted(2100, steps: -1) == 1800)
        #expect(CustomDuration.adjusted(1800, steps: -1) == 1740)
    }

    @Test func theDurationStaysWithinItsLimits() {
        #expect(CustomDuration.adjusted(60, steps: -5) == CustomDuration.minimumSeconds)
        #expect(CustomDuration.adjusted(CustomDuration.maximumSeconds, steps: 5) == CustomDuration.maximumSeconds)
    }
}

@Suite struct Commands {
    @Test func noArgumentsMeansStartTheLastTimer() throws {
        #expect(try CommandParser.parse([]) == .startLast)
    }

    @Test func aNumberStartsATimerOfThatManyMinutes() throws {
        var store = italianDefaults
        let outcome = CommandRunner.run(try CommandParser.parse(["10", "pasta"]), on: &store, now: referenceDate)

        #expect(outcome.succeeded)
        #expect(outcome.needsRunningApplication)
        #expect(store.activeTimer?.name == "pasta")
        #expect(store.activeTimer?.totalSeconds == 600)
        #expect(store.lastTimer == Preset(name: "pasta", seconds: 600))
    }

    @Test func aNameStartsTheMatchingPreset() throws {
        var store = italianDefaults
        let outcome = CommandRunner.run(try CommandParser.parse(["pausa"]), on: &store, now: referenceDate)

        #expect(outcome.succeeded)
        #expect(store.activeTimer?.totalSeconds == 300)
    }

    @Test func anUnknownNameFailsAndStartsNothing() throws {
        var store = italianDefaults
        let outcome = CommandRunner.run(try CommandParser.parse(["sconosciuto"]), on: &store, now: referenceDate)

        #expect(!outcome.succeeded)
        #expect(store == italianDefaults)
    }

    @Test func stopClearsTheRunningTimer() throws {
        var store = italianDefaults
        store.startLast(at: referenceDate)
        let outcome = CommandRunner.run(try CommandParser.parse(["stop"]), on: &store, now: referenceDate)

        #expect(outcome.changedStore)
        #expect(store.activeTimer == nil)
    }

    @Test func statusReportsTheRemainingTime() throws {
        var store = italianDefaults
        store.start(Preset(name: "Focus", seconds: 1500), at: referenceDate)
        let outcome = CommandRunner.run(.status, on: &store, now: referenceDate.addingTimeInterval(61))

        #expect(outcome.message == "Focus · 23:59")
        #expect(!outcome.changedStore)
    }

    @Test func messagesFollowTheRequestedLanguage() {
        var store = italianDefaults
        let english = CommandRunner.run(.status, on: &store, now: referenceDate, language: .english)
        let italian = CommandRunner.run(.status, on: &store, now: referenceDate, language: .italian)

        #expect(english.message == "No active timer")
        #expect(italian.message == "Nessun timer attivo")
    }

    @Test func settingsAsksTheApplicationToOpenItsSettings() throws {
        var store = italianDefaults
        let outcome = CommandRunner.run(try CommandParser.parse(["settings"]), on: &store, now: referenceDate)

        #expect(outcome.requestsSettings)
        #expect(outcome.needsRunningApplication)
        #expect(store == italianDefaults)
    }

    @Test func savedPresetsCanBeStartedAndRemoved() throws {
        var store = italianDefaults
        _ = CommandRunner.run(try CommandParser.parse(["save", "uovo", "sodo", "9m"]), on: &store, now: referenceDate)
        #expect(store.preset(matching: "uovo sodo")?.seconds == 540)

        _ = CommandRunner.run(try CommandParser.parse(["rm", "uovo"]), on: &store, now: referenceDate)
        #expect(store.preset(matching: "uovo sodo") == nil)
    }

    @Test func saveWithoutADurationIsAUsageError() {
        #expect(throws: CommandError.self) {
            try CommandParser.parse(["save", "focus"])
        }
    }
}

@Suite struct Persistence {
    @Test func aSavedStoreIsReadBackUnchanged() throws {
        let location = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("store.json")
        let storeFile = StoreFile(location: location)
        var store = italianDefaults
        store.start(Preset(name: "Focus", seconds: 1500), at: referenceDate.addingTimeInterval(0.25))

        try storeFile.save(store)

        #expect(storeFile.load() == store)
    }

    @Test func aMissingFileYieldsTheDefaultPresets() {
        let storeFile = StoreFile(location: URL(fileURLWithPath: "/nonexistent/\(UUID().uuidString).json"))
        #expect(storeFile.load() == IslandStore.initial)
    }
}
