import AppKit
import IslandCore

@MainActor
final class ApplicationDelegate: NSObject, NSApplicationDelegate {
    private var model: IslandModel?
    private var panelController: IslandPanelController?
    private var settingsWindowController: SettingsWindowController?
    private var signalObservations: [SignalObservation] = []
    private let hotKeyCenter = HotKeyCenter()

    private static let settingsArgument = "--settings"

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !isAnotherInstanceRunning else {
            NSApp.terminate(nil)
            return
        }
        let model = IslandModel(storeFile: .standard)
        let settingsWindowController = SettingsWindowController(model: model)
        model.settingsRequestHandler = { settingsWindowController.show() }
        self.model = model
        self.settingsWindowController = settingsWindowController
        panelController = IslandPanelController(model: model)
        NSApp.mainMenu = makeMainMenu()
        registerHotKeys(for: model)
        signalObservations = [
            IslandSignal.storeChanged.observe {
                MainActor.assumeIsolated { model.reloadStore() }
            },
            IslandSignal.settingsRequested.observe {
                MainActor.assumeIsolated { model.openSettings() }
            },
            IslandSignal.quitRequested.observe {
                MainActor.assumeIsolated { NSApp.terminate(nil) }
            },
        ]
        if CommandLine.arguments.contains(Self.settingsArgument) {
            model.openSettings()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private var isAnotherInstanceRunning: Bool {
        guard let bundleIdentifier = Bundle.main.bundleIdentifier else { return false }
        return NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier)
            .contains { $0 != NSRunningApplication.current }
    }

    private func registerHotKeys(for model: IslandModel) {
        for shortcut in IslandShortcut.all {
            hotKeyCenter.register(keyCode: shortcut.keyCode, modifiers: IslandShortcut.modifiers) {
                switch shortcut.action {
                case .startLast:
                    model.startLast()
                case .startPreset(let index):
                    model.startPreset(at: index)
                case .togglePause:
                    model.togglePause()
                case .stop:
                    model.stop()
                case .openSettings:
                    model.openSettings()
                }
            }
        }
    }

    private func makeMainMenu() -> NSMenu {
        let mainMenu = NSMenu()

        let applicationMenu = NSMenu()
        applicationMenu.addItem(
            withTitle: localized("Close Window", "Chiudi finestra"),
            action: #selector(NSWindow.performClose(_:)),
            keyEquivalent: "w"
        )
        applicationMenu.addItem(
            withTitle: localized("Quit Magic Island", "Esci da Magic Island"),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        let applicationItem = NSMenuItem()
        applicationItem.submenu = applicationMenu
        mainMenu.addItem(applicationItem)

        let editMenu = NSMenu(title: localized("Edit", "Modifica"))
        editMenu.addItem(withTitle: localized("Undo", "Annulla"), action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: localized("Cut", "Taglia"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: localized("Copy", "Copia"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: localized("Paste", "Incolla"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(
            withTitle: localized("Select All", "Seleziona tutto"),
            action: #selector(NSText.selectAll(_:)),
            keyEquivalent: "a"
        )
        let editItem = NSMenuItem()
        editItem.submenu = editMenu
        mainMenu.addItem(editItem)

        return mainMenu
    }
}

MainActor.assumeIsolated {
    let application = NSApplication.shared
    let applicationDelegate = ApplicationDelegate()
    application.delegate = applicationDelegate
    application.setActivationPolicy(.accessory)
    application.run()
}
