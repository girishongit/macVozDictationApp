import Foundation
import VozTypeDictationCore
import Voz

@main
struct TestRunner {
    static func main() async {
        var failures: [String] = []

        // AudioRecorder: stopRecording before start returns empty array
        let recorder = AudioRecorder()
        let samples = recorder.stopRecording()
        if samples.isEmpty {
            print("PASS: stopWithoutStartReturnsEmpty")
        } else {
            failures.append("FAIL: stopWithoutStartReturnsEmpty — got \(samples.count) samples")
        }

        // FocusChecker: doesn't crash when called (returns false without Accessibility permission)
        let checker = FocusChecker()
        _ = checker.hasActiveTextField()
        print("PASS: focusCheckerDoesNotCrash")

        // TextInserter: empty string doesn't crash
        let inserter = TextInserter()
        inserter.insert("")
        print("PASS: insertEmptyStringDoesNotCrash")

        // TranscriptionEngine: only run transcription if model already downloaded
        if Voz.isDownloaded() {
            do {
                let engine = TranscriptionEngine()
                try await engine.prepare()
                let result = try await engine.transcribe(samples: [])
                print("PASS: transcribeEmptySamplesReturnsString — result: '\(result)'")
            } catch {
                failures.append("FAIL: transcribeEmptySamplesReturnsString — \(error)")
            }
        } else {
            print("SKIP: transcribeEmptySamplesReturnsString — model not downloaded yet (will pass after first launch)")
        }

        if failures.isEmpty {
            print("\nAll tests passed.")
        } else {
            for f in failures { print(f) }
            print("\n\(failures.count) test(s) failed.")
            exit(1)
        }
    }
}
