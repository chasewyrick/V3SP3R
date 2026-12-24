import Foundation
import Speech
import AVFoundation

/// On-device voice capture for chat commands using Apple's Speech framework.
/// Delivers partial and final transcripts on the main actor.
@MainActor
final class SpeechRecognizer {
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var audioEngine: AVAudioEngine?
    private var audioRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var onUpdate: ((String, Bool) -> Void)?
    private var onError: ((String) -> Void)?
    private var transcript = ""
    private var isRecording = false
    private var deliveredFinal = false
    private var requestToken = UUID()
    private var stopFallbackTask: Task<Void, Never>?
    private var maxDurationTask: Task<Void, Never>?

    /// Starts listening. Authorization is requested on first use.
    func start(onUpdate: @escaping (String, Bool) -> Void, onError: @escaping (String) -> Void) {
        cleanupAudio()
        let token = UUID()
        requestToken = token
        self.onUpdate = onUpdate
        self.onError = onError
        transcript = ""
        deliveredFinal = false

        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized:
            requestMicrophone(token: token)
        case .notDetermined:
            SFSpeechRecognizer.requestAuthorization { [weak self] status in
                Task { @MainActor in
                    guard let self, self.requestToken == token else { return }
                    if status == .authorized {
                        self.requestMicrophone(token: token)
                    } else {
                        self.fail("Speech Recognition permission was denied. Enable it in iPhone Settings → Privacy & Security → Speech Recognition.")
                    }
                }
            }
        default:
            fail("Speech Recognition permission was denied. Enable it in iPhone Settings → Privacy & Security → Speech Recognition.")
        }
    }

    /// Stops listening. If already recording, the final transcript is delivered shortly after.
    func stop() {
        if !isRecording {
            requestToken = UUID() // cancels a pending permission prompt/start
            return
        }
        isRecording = false
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine = nil
        audioRequest?.endAudio()
        stopFallbackTask?.cancel()
        stopFallbackTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1.0))
            guard !Task.isCancelled, let self, !self.deliveredFinal else { return }
            self.complete(with: self.transcript)
        }
    }

    // MARK: - Private

    private func requestMicrophone(token: UUID) {
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                guard let self, self.requestToken == token else { return }
                if granted {
                    self.beginRecording(token: token)
                } else {
                    self.fail("Microphone permission was denied. Enable it in iPhone Settings → Privacy & Security → Microphone.")
                }
            }
        }
    }

    private func beginRecording(token: UUID) {
        guard requestToken == token else { return }
        guard let recognizer else {
            fail("Speech recognition is not available on this device.")
            return
        }
        guard recognizer.isAvailable else {
            fail("Speech recognition is temporarily unavailable. Try again in a moment.")
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            if recognizer.supportsOnDeviceRecognition {
                request.requiresOnDeviceRecognition = true
            }

            let engine = AVAudioEngine()
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak request] buffer, _ in
                request?.append(buffer)
            }
            engine.prepare()
            try engine.start()

            audioEngine = engine
            audioRequest = request
            isRecording = true

            recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor in
                    self?.handleRecognition(result: result, error: error, token: token)
                }
            }

            maxDurationTask?.cancel()
            maxDurationTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(60))
                guard !Task.isCancelled, let self, self.isRecording else { return }
                self.stop()
            }
        } catch {
            fail("Could not start the microphone: \(error.localizedDescription)")
        }
    }

    private func handleRecognition(result: SFSpeechRecognitionResult?, error: Error?, token: UUID) {
        guard requestToken == token, !deliveredFinal else { return }
        if let result {
            let text = result.bestTranscription.formattedString
            transcript = text
            if result.isFinal {
                complete(with: text)
            } else if isRecording {
                onUpdate?(text, false)
            }
        } else if let error {
            if isRecording {
                fail("Speech recognition failed: \(error.localizedDescription)")
            } else {
                complete(with: transcript)
            }
        }
    }

    private func complete(with text: String) {
        guard !deliveredFinal else { return }
        deliveredFinal = true
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let update = onUpdate
        let error = onError
        onUpdate = nil
        onError = nil
        cleanupAudio()
        if trimmed.isEmpty {
            error?("No speech detected. Tap the mic and try again.")
        } else {
            update?(trimmed, true)
        }
    }

    private func fail(_ message: String) {
        guard !deliveredFinal else { return }
        deliveredFinal = true
        let error = onError
        onUpdate = nil
        onError = nil
        cleanupAudio()
        error?(message)
    }

    private func cleanupAudio() {
        isRecording = false
        stopFallbackTask?.cancel()
        stopFallbackTask = nil
        maxDurationTask?.cancel()
        maxDurationTask = nil
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine = nil
        audioRequest?.endAudio()
        audioRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
