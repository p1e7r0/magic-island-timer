import Foundation
import notify

public enum IslandSignal: String, Sendable {
    case storeChanged = "local.magicisland.store-changed"
    case quitRequested = "local.magicisland.quit-requested"
    case settingsRequested = "local.magicisland.settings-requested"

    public func post() {
        notify_post(rawValue)
    }

    public func observe(handler: @escaping @Sendable () -> Void) -> SignalObservation {
        var token: Int32 = 0
        notify_register_dispatch(rawValue, &token, DispatchQueue.main) { _ in handler() }
        return SignalObservation(token: token)
    }
}

public final class SignalObservation: Sendable {
    private let token: Int32

    init(token: Int32) {
        self.token = token
    }

    deinit {
        notify_cancel(token)
    }
}
