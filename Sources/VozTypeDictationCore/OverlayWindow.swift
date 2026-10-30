import AppKit
import QuartzCore

// Waveform bar view using Core Animation — no SwiftUI macros needed
class WaveformView: NSView {
    private var barLayers: [CALayer] = []
    private var animationTimer: Timer?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        setupBars()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setupBars() {
        let barWidth: CGFloat = 3
        let spacing: CGFloat = 3
        let totalWidth = 5 * barWidth + 4 * spacing
        let startX = (bounds.width - totalWidth) / 2

        for i in 0..<5 {
            let layer = CALayer()
            layer.backgroundColor = NSColor.white.cgColor
            layer.cornerRadius = barWidth / 2
            let x = startX + CGFloat(i) * (barWidth + spacing)
            layer.frame = CGRect(x: x, y: bounds.midY - 3, width: barWidth, height: 6)
            self.layer?.addSublayer(layer)
            barLayers.append(layer)
        }
    }

    func startAnimating() {
        animationTimer = Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { [weak self] _ in
            self?.animateBars()
        }
    }

    func stopAnimating() {
        animationTimer?.invalidate()
        animationTimer = nil
    }

    private func animateBars() {
        let midY = bounds.midY
        for layer in barLayers {
            let height = CGFloat.random(in: 4...16)
            CATransaction.begin()
            CATransaction.setAnimationDuration(0.12)
            layer.frame = CGRect(
                x: layer.frame.origin.x,
                y: midY - height / 2,
                width: layer.frame.width,
                height: height
            )
            CATransaction.commit()
        }
    }
}

public class OverlayWindowView: NSView {
    private let micImage: NSImageView
    private let waveform: WaveformView
    private let spinner: NSProgressIndicator

    public override init(frame: NSRect) {
        micImage = NSImageView(frame: NSRect(x: 14, y: (frame.height - 18) / 2, width: 18, height: 18))
        waveform = WaveformView(frame: NSRect(x: 40, y: 0, width: 80, height: frame.height))
        spinner = NSProgressIndicator(frame: NSRect(x: 48, y: (frame.height - 20) / 2, width: 20, height: 20))
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.82).cgColor
        layer?.cornerRadius = frame.height / 2
        layer?.masksToBounds = true

        if let micSymbol = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "Mic") {
            micSymbol.isTemplate = true
            micImage.image = micSymbol
            micImage.contentTintColor = .white
        }
        spinner.style = .spinning
        spinner.controlSize = .small
        spinner.appearance = NSAppearance(named: .vibrantDark)
        spinner.isIndeterminate = true
        spinner.isHidden = true

        addSubview(micImage)
        addSubview(waveform)
        addSubview(spinner)
    }

    required init?(coder: NSCoder) { fatalError() }

    func showRecording() {
        spinner.isHidden = true
        spinner.stopAnimation(nil)
        waveform.isHidden = false
        waveform.startAnimating()
        micImage.contentTintColor = .systemGray  // gray until sound detected
    }

    func setMicActive(_ active: Bool) {
        micImage.contentTintColor = active ? .systemGreen : .systemGray
    }

    func showProcessing() {
        waveform.isHidden = true
        waveform.stopAnimating()
        spinner.isHidden = false
        spinner.startAnimation(nil)
    }

    func stopAll() {
        waveform.stopAnimating()
        spinner.stopAnimation(nil)
    }
}

public class OverlayWindow: NSPanel {
    private static let windowWidth: CGFloat = 150
    private static let windowHeight: CGFloat = 44
    private let overlayView: OverlayWindowView

    public override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        overlayView = OverlayWindowView(frame: NSRect(x: 0, y: 0, width: contentRect.width, height: contentRect.height))
        super.init(contentRect: contentRect, styleMask: style, backing: backingStoreType, defer: flag)
    }

    public convenience init() {
        self.init(
            contentRect: NSRect(x: 0, y: 0, width: OverlayWindow.windowWidth, height: OverlayWindow.windowHeight),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        level = .screenSaver
        isOpaque = false
        backgroundColor = .clear
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        ignoresMouseEvents = true
        hasShadow = false
        contentView = overlayView
    }

    public func show() {
        DispatchQueue.main.async {
            self.overlayView.showRecording()
            self.positionAtTopCenter()
            self.makeKeyAndOrderFront(nil)
        }
    }

    public func showProcessing() {
        DispatchQueue.main.async {
            self.overlayView.showProcessing()
        }
    }

    public func setMicActive(_ active: Bool) {
        DispatchQueue.main.async {
            self.overlayView.setMicActive(active)
        }
    }

    public func hide() {
        DispatchQueue.main.async {
            self.overlayView.stopAll()
            self.orderOut(nil)
        }
    }

    private func positionAtTopCenter() {
        guard let screen = NSScreen.main else { return }
        let x = screen.frame.midX - OverlayWindow.windowWidth / 2
        let y = screen.frame.maxY - OverlayWindow.windowHeight - 60
        setFrameOrigin(NSPoint(x: x, y: y))
    }
}
