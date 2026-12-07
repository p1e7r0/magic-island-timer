import Carbon.HIToolbox

final class HotKeyCenter {
    private var handlers: [UInt32: @MainActor () -> Void] = [:]
    private var hotKeyReferences: [EventHotKeyRef] = []
    private var eventHandlerReference: EventHandlerRef?
    private var nextIdentifier: UInt32 = 1

    private static let signature: OSType = 0x4D49_534C

    init() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else { return OSStatus(eventNotHandledErr) }
                var hotKeyIdentifier = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyIdentifier
                )
                guard status == noErr else { return status }
                let center = Unmanaged<HotKeyCenter>.fromOpaque(userData).takeUnretainedValue()
                guard let handler = center.handlers[hotKeyIdentifier.id] else { return OSStatus(eventNotHandledErr) }
                MainActor.assumeIsolated { handler() }
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerReference
        )
    }

    @discardableResult
    func register(keyCode: Int, modifiers: Int, handler: @escaping @MainActor () -> Void) -> Bool {
        let identifier = EventHotKeyID(signature: Self.signature, id: nextIdentifier)
        var reference: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(keyCode),
            UInt32(modifiers),
            identifier,
            GetApplicationEventTarget(),
            0,
            &reference
        )
        guard status == noErr, let reference else { return false }
        handlers[nextIdentifier] = handler
        hotKeyReferences.append(reference)
        nextIdentifier += 1
        return true
    }
}
