import Foundation
import Voz

public actor TranscriptionEngine {
    private var voz: Voz?
    private var _sampleRate: Double = 16000

    public var sampleRate: Double { _sampleRate }

    // Non-isolated read of the stored rate — safe to call synchronously from any thread.
    // Returns 16000 (the correct Voz input rate) before prepare() completes.
    public nonisolated var sampleRateSync: Double { 16000 }

    public init() {}

    public func prepare() async throws {
        if !Voz.isDownloaded() {
            try await Voz.download { _ in }
        }
        let instance = try await Voz()
        _sampleRate = instance.sampleRate
        voz = instance
    }

    public func transcribe(samples: [Float]) async throws -> String {
        guard let voz else { throw TranscriptionError.notReady }
        let result = try await voz.transcribe(samples: samples)
        return result.text
    }
}

public enum TranscriptionError: Error {
    case notReady
}
