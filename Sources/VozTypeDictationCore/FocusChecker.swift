import AppKit

public class FocusChecker {
    private let textRoles: Set<String> = [
        kAXTextFieldRole as String,
        kAXTextAreaRole as String,
        kAXComboBoxRole as String,
        "AXSearchField",
        "AXWebArea",
        "AXTextField",
        "AXTextArea",
    ]

    public init() {}

    public func hasActiveTextField() -> Bool {
        guard AXIsProcessTrusted() else { return false }
        guard let app = NSWorkspace.shared.frontmostApplication else { return false }
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        var focused: AnyObject?
        let result = AXUIElementCopyAttributeValue(axApp, kAXFocusedUIElementAttribute as CFString, &focused)
        guard result == .success, let element = focused else {
            // In browsers the focused element may live in a subprocess — fall through to bundle check
            return isBrowserOrTextApp(app)
        }
        let axElement = element as! AXUIElement
        var role: AnyObject?
        AXUIElementCopyAttributeValue(axElement, kAXRoleAttribute as CFString, &role)
        let roleStr = (role as? String) ?? ""

        if textRoles.contains(roleStr) { return true }

        // Browsers embed web content in a child process; the top-level focused element
        // is often AXScrollArea or AXGroup — walk up one level via AXParent to find a text role.
        if roleStr == "AXScrollArea" || roleStr == "AXGroup" || roleStr.isEmpty {
            var parent: AnyObject?
            AXUIElementCopyAttributeValue(axElement, kAXParentAttribute as CFString, &parent)
            if let p = parent {
                var parentRole: AnyObject?
                AXUIElementCopyAttributeValue(p as! AXUIElement, kAXRoleAttribute as CFString, &parentRole)
                if textRoles.contains((parentRole as? String) ?? "") { return true }
            }
            // If still unclear and we're in a browser, trust the user clicked a text field
            return isBrowserOrTextApp(app)
        }

        return false
    }

    private func isBrowserOrTextApp(_ app: NSRunningApplication) -> Bool {
        let browsers: Set<String> = [
            "com.apple.Safari",
            "com.google.Chrome",
            "com.google.Chrome.beta",
            "com.google.Chrome.canary",
            "org.mozilla.firefox",
            "com.microsoft.edgemac",
            "com.brave.Browser",
            "com.operasoftware.Opera",
            "com.vivaldi.Vivaldi",
        ]
        let editors: Set<String> = [
            "com.apple.dt.Xcode",
            "com.microsoft.VSCode",
            "com.jetbrains.intellij",
            "com.jetbrains.goland",
            "com.jetbrains.rubymine",
            "com.jetbrains.webstorm",
            "com.jetbrains.pycharm",
            "com.sublimetext.4",
            "com.sublimetext.3",
            "com.apple.Terminal",
            "com.googlecode.iterm2",
            "io.alacritty",
            "com.github.wez.wezterm",
            "com.apple.mail",
            "com.microsoft.Outlook",
            "com.apple.Notes",
            "com.apple.TextEdit",
            "notion.id",
            "com.linear.app",
        ]
        let bundleId = app.bundleIdentifier ?? ""
        return browsers.contains(bundleId) || editors.contains(bundleId)
    }
}
