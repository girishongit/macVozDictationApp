import AppKit
import UserNotifications

public class HotkeyMonitor {
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var onPress: (() -> Void)?
    private var onRelease: (() -> Void)?
    private var isHeld = false

    // Cmd+Option held together (no key press — pure modifier combo)
    // Detected via flagsChanged: both bits set = press, either cleared = release

    public init() {}

    public func start(onPress: @escaping () -> Void, onRelease: @escaping () -> Void) {
        self.onPress = onPress
        self.onRelease = onRelease

        let eventMask: CGEventMask = (1 << CGEventType.flagsChanged.rawValue)

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: { proxy, type, event, refcon -> Unmanaged<CGEvent>? in
                guard let refcon else { return Unmanaged.passRetained(event) }
                let monitor = Unmanaged<HotkeyMonitor>.fromOpaque(refcon).takeUnretainedValue()
                return monitor.handle(proxy: proxy, type: type, event: event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            notifyAccessibilityRequired()
            return
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    private func handle(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        let flags = event.flags
        let isOption  = flags.contains(.maskAlternate)
        let isCommand = flags.contains(.maskCommand)
        let bothHeld  = isOption && isCommand
        print("VozType flagsChanged: raw=\(flags.rawValue) cmd=\(isCommand) opt=\(isOption) bothHeld=\(bothHeld) isHeld=\(isHeld)")

        if bothHeld && !isHeld {
            isHeld = true
            print("VozType: PRESS fired")
            onPress?()
        } else if !bothHeld && isHeld {
            isHeld = false
            print("VozType: RELEASE fired")
            onRelease?()
        }

        return Unmanaged.passRetained(event)
    }

    public func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let src = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), src, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
    }

    private func notifyAccessibilityRequired() {
        let content = UNMutableNotificationContent()
        content.title = "VozType needs Accessibility access"
        content.body = "Open System Settings → Privacy & Security → Accessibility and enable VozType, then relaunch."
        let request = UNNotificationRequest(
            identifier: "voztypedictation.accessibility-required",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
