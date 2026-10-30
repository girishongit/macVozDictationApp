import AppKit
import Voz

public class OnboardingWindow: NSWindow {
    private var onCompleteCallback: (() -> Void)?
    private let progressBar = NSProgressIndicator()
    private let statusLabel = NSTextField(labelWithString: "Downloading model (337 MB)…")
    private let percentLabel = NSTextField(labelWithString: "0%")

    public override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: contentRect, styleMask: style, backing: backingStoreType, defer: flag)
    }

    public convenience init() {
        self.init(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 140),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        title = "VozType — First Launch"
        isReleasedWhenClosed = false
        center()
        setupUI()
    }

    private func setupUI() {
        guard let contentView else { return }

        statusLabel.frame = NSRect(x: 20, y: 95, width: 340, height: 20)
        statusLabel.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        statusLabel.alignment = .center
        contentView.addSubview(statusLabel)

        progressBar.frame = NSRect(x: 20, y: 65, width: 340, height: 16)
        progressBar.style = .bar
        progressBar.minValue = 0
        progressBar.maxValue = 1
        progressBar.doubleValue = 0
        progressBar.isIndeterminate = false
        contentView.addSubview(progressBar)

        percentLabel.frame = NSRect(x: 20, y: 35, width: 340, height: 20)
        percentLabel.alignment = .center
        percentLabel.textColor = .secondaryLabelColor
        contentView.addSubview(percentLabel)
    }

    public func show(onComplete: @escaping () -> Void) {
        onCompleteCallback = onComplete
        makeKeyAndOrderFront(nil)
        Task { await startDownload() }
    }

    private func startDownload() async {
        if !Voz.isDownloaded() {
            do {
                try await Voz.download { [weak self] progress in
                    DispatchQueue.main.async {
                        self?.updateProgress(progress.fraction, phase: "Downloading model (337 MB)…")
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    self.statusLabel.stringValue = "Download failed: \(error.localizedDescription)"
                }
                return
            }
        }

        // Close the window immediately after download — don't block on CoreML compilation.
        // engine.prepare() in AppDelegate handles compilation asynchronously.
        DispatchQueue.main.async {
            self.onCompleteCallback?()
        }
    }

    private func updateProgress(_ fraction: Double, phase: String) {
        statusLabel.stringValue = phase
        progressBar.doubleValue = fraction
        percentLabel.stringValue = "\(Int(fraction * 100))%"
    }
}
