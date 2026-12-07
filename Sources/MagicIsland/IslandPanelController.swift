import AppKit
import Observation
import SwiftUI

final class IslandPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
}

final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }
}

@MainActor
final class IslandPanelController {
    private let model: IslandModel
    private let panel: IslandPanel
    private var eventMonitors: [Any] = []
    private var screenObserver: NSObjectProtocol?
    private var accumulatedScroll: CGFloat = 0

    private static let scrollStepDistance: CGFloat = 12

    init(model: IslandModel) {
        self.model = model
        panel = IslandPanel(
            contentRect: NSRect(origin: .zero, size: IslandLayout.maximumFrameSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.isMovable = false
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.acceptsMouseMovedEvents = true
        panel.isReleasedWhenClosed = false

        let hostingView = FirstMouseHostingView(rootView: IslandView(model: model))
        hostingView.sizingOptions = []
        panel.contentView = hostingView

        placeOnScreen()
        panel.orderFrontRegardless()
        installMouseMonitors()
        trackLayoutChanges()

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.placeOnScreen()
            }
        }
    }

    private var targetScreen: NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.screens.first
    }

    private func placeOnScreen() {
        guard let screen = targetScreen else { return }
        model.geometry = Self.geometry(of: screen)
        let size = IslandLayout.maximumFrameSize
        let frame = NSRect(
            x: (screen.frame.midX - size.width / 2).rounded(),
            y: screen.frame.maxY - size.height,
            width: size.width,
            height: size.height
        )
        panel.setFrame(frame, display: true)
        updateMouseState()
    }

    private static func geometry(of screen: NSScreen) -> IslandGeometry {
        let topInset = screen.safeAreaInsets.top
        if topInset > 0,
           let leftArea = screen.auxiliaryTopLeftArea,
           let rightArea = screen.auxiliaryTopRightArea {
            return IslandGeometry(
                notchWidth: screen.frame.width - leftArea.width - rightArea.width,
                barHeight: topInset,
                hasHardwareNotch: true
            )
        }
        let menuBarHeight = screen.frame.maxY - screen.visibleFrame.maxY
        return IslandGeometry(notchWidth: 0, barHeight: max(24, menuBarHeight), hasHardwareNotch: false)
    }

    private var interactiveRect: NSRect {
        let size = model.layout.frameSize
        return NSRect(
            x: panel.frame.midX - size.width / 2,
            y: panel.frame.maxY - size.height,
            width: size.width,
            height: size.height
        )
    }

    private func installMouseMonitors() {
        let eventTypes: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged]
        if let globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: eventTypes, handler: { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateMouseState()
            }
        }) {
            eventMonitors.append(globalMonitor)
        }
        let localEventTypes = eventTypes.union(.scrollWheel)
        if let localMonitor = NSEvent.addLocalMonitorForEvents(matching: localEventTypes, handler: { [weak self] event in
            MainActor.assumeIsolated {
                if event.type == .scrollWheel {
                    self?.handleScroll(event)
                } else {
                    self?.updateMouseState()
                }
            }
            return event
        }) {
            eventMonitors.append(localMonitor)
        }
    }

    private func handleScroll(_ event: NSEvent) {
        guard event.window === panel, model.presentation == .custom else {
            accumulatedScroll = 0
            return
        }
        let delta = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY : event.scrollingDeltaY * Self.scrollStepDistance
        accumulatedScroll += delta
        let steps = Int(accumulatedScroll / Self.scrollStepDistance)
        guard steps != 0 else { return }
        accumulatedScroll -= CGFloat(steps) * Self.scrollStepDistance
        model.adjustCustomTimer(steps: steps)
    }

    private func trackLayoutChanges() {
        withObservationTracking {
            _ = model.layout
            _ = model.presentation
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.updateMouseState()
                self?.trackLayoutChanges()
            }
        }
    }

    private func updateMouseState() {
        let mouseLocation = NSEvent.mouseLocation
        let isInside = interactiveRect.insetBy(dx: -3, dy: -3).contains(mouseLocation)
        model.setHovering(isInside)
        let shouldIgnoreMouse = !isInside || model.presentation == .idle
        if panel.ignoresMouseEvents != shouldIgnoreMouse {
            panel.ignoresMouseEvents = shouldIgnoreMouse
        }
    }
}
