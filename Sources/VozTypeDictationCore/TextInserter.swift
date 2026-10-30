import AppKit

public class TextInserter {
    public init() {}

    public func insert(_ text: String) {
        guard !text.isEmpty else { return }
        let source = CGEventSource(stateID: .hidSystemState)
        for scalar in text.unicodeScalars {
            let char = UniChar(scalar.value & 0xFFFF)
            if let down = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
               let up   = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false) {
                down.keyboardSetUnicodeString(stringLength: 1, unicodeString: [char])
                up.keyboardSetUnicodeString(stringLength: 1, unicodeString: [char])
                down.post(tap: .cgAnnotatedSessionEventTap)
                up.post(tap: .cgAnnotatedSessionEventTap)
            }
        }
    }
}
