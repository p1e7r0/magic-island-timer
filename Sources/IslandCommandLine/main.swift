import Foundation
import IslandCore

let applicationBundleIdentifier = "local.magicisland"

func printError(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
}

func enclosingApplicationBundle() -> URL? {
    guard let executable = Bundle.main.executableURL?.resolvingSymlinksInPath() else { return nil }
    let bundle = executable.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    return bundle.pathExtension == "app" ? bundle : nil
}

func launchApplication(applicationArguments: [String]) -> Bool {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
    if let bundle = enclosingApplicationBundle() {
        process.arguments = ["-g", "-a", bundle.path]
    } else {
        process.arguments = ["-g", "-b", applicationBundleIdentifier]
    }
    if !applicationArguments.isEmpty {
        process.arguments?.append(contentsOf: ["--args"] + applicationArguments)
    }
    process.standardError = FileHandle.nullDevice
    do {
        try process.run()
        process.waitUntilExit()
        return process.terminationStatus == 0
    } catch {
        return false
    }
}

let command: IslandCommand
do {
    command = try CommandParser.parse(Array(CommandLine.arguments.dropFirst()))
} catch let error as CommandError {
    printError(error.message)
    exit(64)
} catch {
    printError("\(error)")
    exit(64)
}

let storeFile = StoreFile.standard
var store = storeFile.load()
let outcome = CommandRunner.run(command, on: &store, now: Date())

guard outcome.succeeded else {
    printError(outcome.message)
    exit(1)
}

if outcome.changedStore {
    do {
        try storeFile.save(store)
    } catch {
        printError(localized("Cannot save", "Impossibile salvare") + " \(storeFile.location.path): \(error.localizedDescription)")
        exit(1)
    }
    IslandSignal.storeChanged.post()
}

if outcome.requestsQuit {
    IslandSignal.quitRequested.post()
}

if outcome.requestsSettings {
    IslandSignal.settingsRequested.post()
}

print(outcome.message)

let applicationArguments = outcome.requestsSettings ? ["--settings"] : []
if outcome.needsRunningApplication, !launchApplication(applicationArguments: applicationArguments) {
    printError(localized(
        "Magic Island is not installed: run bin/install.sh in the project",
        "Magic Island non è installata: esegui bin/install.sh nel progetto"
    ))
    exit(1)
}
