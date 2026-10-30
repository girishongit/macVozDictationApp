import AVFoundation
import CoreAudio

public class AudioRecorder {
    private var engine: AVAudioEngine?
    private var samples: [Float] = []
    private let sampleQueue = DispatchQueue(label: "com.voztypedictation.samples")
    public private(set) var isRecording = false
    // Called on background thread with RMS level [0..1] ~8x/sec
    public var onLevel: ((Float) -> Void)?

    public init() {}

    public func startRecording(sampleRate: Double) {
        if isRecording { stopEngine() }

        sampleQueue.sync { self.samples = [] }
        isRecording = true

        let engine = AVAudioEngine()
        self.engine = engine

        // Pin the input node to the system default input device so that
        // connecting a headset as output only (e.g. Jabra) doesn't
        // silently switch the mic to the headset's low-quality HFP input.
        if let defaultInput = AVCaptureDevice.default(for: .audio) {
            let uid = defaultInput.uniqueID
            let audioUnit = engine.inputNode.audioUnit!
            var deviceID: AudioDeviceID = kAudioObjectUnknown
            if let id = deviceIDForUID(uid) {
                deviceID = id
                AudioUnitSetProperty(
                    audioUnit,
                    kAudioOutputUnitProperty_CurrentDevice,
                    kAudioUnitScope_Global,
                    0,
                    &deviceID,
                    UInt32(MemoryLayout<AudioDeviceID>.size)
                )
            }
        }

        let input = engine.inputNode
        let hwFormat = input.inputFormat(forBus: 0)
        let targetFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate,
            channels: 1,
            interleaved: false
        )!

        if hwFormat.sampleRate == sampleRate {
            input.installTap(onBus: 0, bufferSize: 1024, format: targetFormat) { [weak self] buffer, _ in
                self?.appendBuffer(buffer)
            }
        } else {
            let converter = AVAudioConverter(from: hwFormat, to: targetFormat)!
            input.installTap(onBus: 0, bufferSize: 1024, format: hwFormat) { [weak self] buffer, _ in
                self?.convertAndAppend(buffer: buffer, converter: converter, targetFormat: targetFormat)
            }
        }
        try? engine.start()
    }

    private func deviceIDForUID(_ uid: String) -> AudioDeviceID? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDeviceForUID,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var deviceID: AudioDeviceID = kAudioObjectUnknown
        var cfUID = uid as CFString
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = withUnsafeMutablePointer(to: &cfUID) { ptr in
            AudioObjectGetPropertyData(
                AudioObjectID(kAudioObjectSystemObject),
                &address,
                UInt32(MemoryLayout<CFString?>.size),
                ptr,
                &size,
                &deviceID
            )
        }
        return status == noErr && deviceID != kAudioObjectUnknown ? deviceID : nil
    }

    public func stopRecording() -> [Float] {
        guard isRecording else { return [] }
        stopEngine()
        return sampleQueue.sync {
            let result = self.samples
            self.samples = []
            return result
        }
    }

    private func stopEngine() {
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
        isRecording = false
    }

    private func appendBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let data = buffer.floatChannelData?[0] else { return }
        let newSamples = Array(UnsafeBufferPointer(start: data, count: Int(buffer.frameLength)))
        // Compute RMS for level feedback
        let rms = sqrt(newSamples.map { $0 * $0 }.reduce(0, +) / Float(max(newSamples.count, 1)))
        onLevel?(rms)
        sampleQueue.async { self.samples.append(contentsOf: newSamples) }
    }

    private func convertAndAppend(buffer: AVAudioPCMBuffer, converter: AVAudioConverter, targetFormat: AVAudioFormat) {
        let ratio = targetFormat.sampleRate / buffer.format.sampleRate
        let outputFrames = AVAudioFrameCount(Double(buffer.frameLength) * ratio)
        guard let outputBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: outputFrames) else { return }
        var error: NSError?
        var inputConsumed = false
        converter.convert(to: outputBuffer, error: &error) { _, outStatus in
            if inputConsumed {
                outStatus.pointee = .noDataNow
                return nil
            }
            inputConsumed = true
            outStatus.pointee = .haveData
            return buffer
        }
        if error == nil {
            appendBuffer(outputBuffer)
        }
    }
}
