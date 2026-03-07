import Foundation
import Speech
import AVFoundation

enum SpeechRecognitionError: LocalizedError {
    case notAuthorized
    case notAvailable
    case audioEngineError(String)

    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Microphone or speech recognition access was denied. Please enable it in Settings."
        case .notAvailable:
            return "Speech recognition is not available on this device."
        case .audioEngineError(let reason):
            return "Audio error: \(reason)"
        }
    }
}

enum RecordingState {
    case idle
    case recording
    case stopping
}

@MainActor
@Observable
final class SpeechRecognitionService {

    var transcript: String = ""
    var recordingState: RecordingState = .idle
    var error: String? = nil

    // Completed segments are accumulated here; current partial is appended on top
    private var accumulated: String = ""

    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    // MARK: - Permissions

    func requestPermissions() async -> Bool {
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        guard speechStatus == .authorized else { return false }

        #if os(iOS)
        return await AVAudioApplication.requestRecordPermission()
        #else
        return true
        #endif
    }

    // MARK: - Recording

    func startRecording() async {
        let granted = await requestPermissions()
        guard granted else {
            error = SpeechRecognitionError.notAuthorized.localizedDescription
            return
        }

        do {
            try configureAudioSession()

            let locale = Locale.current
            guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.isAvailable else {
                error = SpeechRecognitionError.notAvailable.localizedDescription
                return
            }
            speechRecognizer = recognizer

            // Install audio tap once — it will route buffers to whatever
            // recognitionRequest is current, enabling seamless segment restarts
            let inputNode = audioEngine.inputNode
            let format = inputNode.outputFormat(forBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                self?.recognitionRequest?.append(buffer)
            }

            audioEngine.prepare()
            try audioEngine.start()

            accumulated = ""
            transcript = ""
            recordingState = .recording
            error = nil

            startRecognitionSegment()

        } catch {
            self.error = error.localizedDescription
            recordingState = .idle
        }
    }

    func stopRecording() {
        recordingState = .stopping

        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)

        recognitionRequest?.endAudio()
        recognitionTask?.cancel()

        recognitionRequest = nil
        recognitionTask = nil
        speechRecognizer = nil

        recordingState = .idle
    }

    // MARK: - Private

    /// Starts a fresh recognition request against the running audio engine.
    /// Called at the start of recording and again each time a segment finalizes.
    private func startRecognitionSegment() {
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if speechRecognizer?.supportsOnDeviceRecognition == true {
            request.requiresOnDeviceRecognition = true
        }
        recognitionRequest = request

        recognitionTask = speechRecognizer?.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self else { return }

                if let result {
                    let partial = result.bestTranscription.formattedString
                    // Show accumulated past segments + current partial live
                    self.transcript = self.accumulated.isEmpty
                        ? partial
                        : self.accumulated + " " + partial

                    if result.isFinal {
                        // Bank this segment and start the next one seamlessly
                        if !partial.isEmpty {
                            self.accumulated = self.accumulated.isEmpty
                                ? partial
                                : self.accumulated + " " + partial
                        }
                        // Only restart if the user hasn't stopped
                        if self.recordingState == .recording {
                            self.startRecognitionSegment()
                        }
                    }
                }

                if let error {
                    let nsError = error as NSError
                    // Code 301 = recognition cancelled — expected on stopRecording, ignore it
                    if nsError.code != 301 {
                        self.error = error.localizedDescription
                    }
                }
            }
        }
    }

    private func configureAudioSession() throws {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)
        #endif
    }
}
