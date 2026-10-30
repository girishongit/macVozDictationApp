import AppKit
import AVFoundation
import UserNotifications
import Voz

public class AppDelegate: NSObject, NSApplicationDelegate {
    public var statusItem: NSStatusItem?

    private let engine = TranscriptionEngine()
    private let recorder = AudioRecorder()
    private let checker = FocusChecker()
    private let inserter = TextInserter()
    private let overlay = OverlayWindow()
    private let hotkey = HotkeyMonitor()
    private var engineReady = false

    public override init() { super.init() }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()
        requestPermissions()

        if !Voz.isDownloaded() {
            showOnboarding()
        } else {
            Task {
                try? await engine.prepare()
                engineReady = true
            }
            hotkey.start(onPress: handlePress, onRelease: handleRelease)
        }
    }

    private func handlePress() {
        guard AXIsProcessTrusted() else {
            postNotification(
                title: "VozType needs Accessibility",
                body: "Re-enable in System Settings → Privacy & Security → Accessibility."
            )
            return
        }

        guard checker.hasActiveTextField() else { return }

        let sampleRate = engine.sampleRateSync
        overlay.show()
        recorder.onLevel = { [weak self] rms in
            // Threshold: ~-40dB — above this is voice, below is silence/noise
            self?.overlay.setMicActive(rms > 0.01)
        }
        recorder.startRecording(sampleRate: sampleRate)
    }

    private func handleRelease() {
        let samples = recorder.stopRecording()
        recorder.onLevel = nil
        overlay.setMicActive(false)

        guard !samples.isEmpty else {
            overlay.hide()
            return
        }

        guard engineReady else {
            overlay.hide()
            return
        }

        overlay.showProcessing()
        Task {
            do {
                let text = try await engine.transcribe(samples: samples)
                print("VozType transcribed: '\(text)' (\(samples.count) samples)")
                DispatchQueue.main.async {
                    if !text.trimmingCharacters(in: .whitespaces).isEmpty {
                        self.inserter.insert(text)
                    }
                    // Small delay so user sees the pill before it vanishes
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                        self.overlay.hide()
                    }
                }
            } catch {
                print("VozType transcription error: \(error)")
                DispatchQueue.main.async { self.overlay.hide() }
            }
        }
    }

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "mic.circle", accessibilityDescription: "VozType")
        }
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Quit VozType", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem?.menu = menu
    }

    private func requestPermissions() {
        if !AXIsProcessTrusted() {
            let opts: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
            AXIsProcessTrustedWithOptions(opts)
        }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            if !granted {
                DispatchQueue.main.async {
                    // Open mic privacy pane so user can grant access
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")!)
                }
            } else {
                print("VozType: microphone access granted")
            }
        }
    }

    private func showOnboarding() {
        let win = OnboardingWindow()
        win.show {
            Task {
                try? await self.engine.prepare()
                self.engineReady = true
            }
            self.hotkey.start(onPress: self.handlePress, onRelease: self.handleRelease)
            win.close()
        }
    }

    private func postNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let request = UNNotificationRequest(
            identifier: "voztypedictation.\(title.hashValue)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
