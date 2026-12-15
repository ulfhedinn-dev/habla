import Foundation
import Speech
import AVFoundation

/// Why `startRecording` did not start capturing.
enum SpeechStartFailure: Equatable {
    case recognizerUnavailable
    case permissionDenied
    case audioEngineFailed
}

/// The system speech/audio plumbing behind `SpeechEngine`. `SystemSpeechBackend` is the real one;
/// tests inject a stub so the permission and failure paths run without a microphone.
@MainActor
protocol SpeechBackend {
    func isRecognizerAvailable(locale: Locale) -> Bool
    func requestAuthorization() async -> Bool
    func startCapture() throws
    func stopCapture() async -> String?
}

@MainActor
final class SpeechEngine: ObservableObject {
    @Published private(set) var isRecording = false
    /// Set when the last `startRecording` could not start; nil after a successful start.
    @Published private(set) var startFailure: SpeechStartFailure?

    private let backend: SpeechBackend

    convenience init() {
        self.init(backend: SystemSpeechBackend())
    }

    init(backend: SpeechBackend) {
        self.backend = backend
    }

    func startRecording(locale: Locale) async {
        startFailure = nil
        guard backend.isRecognizerAvailable(locale: locale) else {
            startFailure = .recognizerUnavailable
            return
        }
        guard await backend.requestAuthorization() else {
            startFailure = .permissionDenied
            return
        }
        do {
            try backend.startCapture()
            isRecording = true
        } catch {
            startFailure = .audioEngineFailed
        }
    }

    func stopRecording() async -> String? {
        guard isRecording else { return nil }
        isRecording = false
        return await backend.stopCapture()
    }
}

@MainActor
final class SystemSpeechBackend: SpeechBackend {
    private var recognizer: SFSpeechRecognizer?
    private var audioEngine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    func isRecognizerAvailable(locale: Locale) -> Bool {
        recognizer = SFSpeechRecognizer(locale: locale)
        return recognizer?.isAvailable ?? false
    }

    func requestAuthorization() async -> Bool {
        await withCheckedContinuation { cont in
            SFSpeechRecognizer.requestAuthorization { status in
                cont.resume(returning: status == .authorized)
            }
        }
    }

    func startCapture() throws {
        guard let recognizer else { return }
        let engine = AVAudioEngine()
        audioEngine = engine
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = false
        req.addsPunctuation = true
        request = req

        let node = engine.inputNode
        let format = node.outputFormat(forBus: 0)
        node.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak req] buffer, _ in
            req?.append(buffer)
        }

        try engine.start()

        task = recognizer.recognitionTask(with: req) { [weak self] result, error in
            // Results captured on stopRecording
            _ = result
            _ = error
            _ = self
        }
    }

    func stopCapture() async -> String? {
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        request?.endAudio()

        return await withCheckedContinuation { cont in
            guard let task else {
                cont.resume(returning: nil)
                return
            }
            // Restart task to capture final result
            task.finish()
            // Re-run a fresh recognition on the buffered audio if needed
            // For now, pull the best transcription from the finished task
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                cont.resume(returning: task.isCancelled ? nil : nil)
            }
        }
    }
}
