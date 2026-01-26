import Combine
import Foundation
import Speech

@MainActor
final class TranscriptionService: ObservableObject {
    @Published private(set) var isTranscribing = false
    @Published private(set) var authorizationStatus: SFSpeechRecognizerAuthorizationStatus = .notDetermined

    private let speechRecognizer: SFSpeechRecognizer?

    enum TranscriptionError: LocalizedError {
        case notAuthorized
        case recognizerUnavailable
        case transcriptionFailed
        case noResult

        var errorDescription: String? {
            switch self {
            case .notAuthorized:
                return "Speech recognition not authorized"
            case .recognizerUnavailable:
                return "Speech recognizer unavailable"
            case .transcriptionFailed:
                return "Transcription failed"
            case .noResult:
                return "No transcription result"
            }
        }
    }

    init() {
        speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    }

    func requestAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                Task { @MainActor in
                    self.authorizationStatus = status
                    continuation.resume(returning: status)
                }
            }
        }
    }

    func transcribe(audioURL: URL) async throws -> String {
        let status = await requestAuthorization()

        guard status == .authorized else {
            throw TranscriptionError.notAuthorized
        }

        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            throw TranscriptionError.recognizerUnavailable
        }

        // Log audio file info
        if let attrs = try? FileManager.default.attributesOfItem(atPath: audioURL.path),
           let fileSize = attrs[.size] as? Int64 {
            print("[TranscriptionService] Audio file size: \(fileSize) bytes")
        }
        print("[TranscriptionService] On-device recognition supported: \(recognizer.supportsOnDeviceRecognition)")

        isTranscribing = true
        defer { isTranscribing = false }

        let request = SFSpeechURLRecognitionRequest(url: audioURL)
        // Prefer on-device but allow fallback to server
        request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
        request.shouldReportPartialResults = false

        return try await withCheckedThrowingContinuation { continuation in
            var hasResumed = false
            var bestPartialResult = ""

            let task = recognizer.recognitionTask(with: request) { result, error in
                // Prevent multiple resumes
                guard !hasResumed else { return }

                if let error = error {
                    hasResumed = true
                    print("[TranscriptionService] Speech recognition error: \(error.localizedDescription)")
                    // If we have a partial result, use it instead of failing
                    if !bestPartialResult.isEmpty {
                        print("[TranscriptionService] Using best partial result: '\(bestPartialResult)'")
                        continuation.resume(returning: bestPartialResult)
                    } else {
                        continuation.resume(throwing: error)
                    }
                    return
                }

                guard let result = result else {
                    print("[TranscriptionService] Received nil result (waiting for final)")
                    return
                }

                let segments = result.bestTranscription.segments
                print("[TranscriptionService] Result isFinal: \(result.isFinal), segments: \(segments.count)")
                for (i, segment) in segments.enumerated() {
                    print("[TranscriptionService]   Segment \(i): '\(segment.substring)' (confidence: \(segment.confidence))")
                }

                // Build transcription from segments
                let currentText = segments.map { $0.substring }.joined(separator: " ")

                // Keep track of best partial result (non-empty with good segments)
                if !result.isFinal && !currentText.isEmpty {
                    bestPartialResult = currentText
                    print("[TranscriptionService] Updated best partial: '\(bestPartialResult)'")
                }

                if result.isFinal {
                    hasResumed = true

                    // Use final result if it has content, otherwise use best partial
                    let finalText: String
                    if !currentText.isEmpty {
                        finalText = currentText
                        print("[TranscriptionService] Using final result: '\(finalText)'")
                    } else if !bestPartialResult.isEmpty {
                        finalText = bestPartialResult
                        print("[TranscriptionService] Final was empty, using best partial: '\(finalText)'")
                    } else {
                        finalText = result.bestTranscription.formattedString
                        print("[TranscriptionService] Using formattedString: '\(finalText)'")
                    }

                    continuation.resume(returning: finalText)
                }
            }

            print("[TranscriptionService] Recognition task state: \(task.state.rawValue)")
        }
    }

    func transcribeLive(
        audioEngine: AVAudioEngine,
        onPartialResult: @escaping (String) -> Void,
        onFinalResult: @escaping (String) -> Void
    ) async throws {
        let status = await requestAuthorization()

        guard status == .authorized else {
            throw TranscriptionError.notAuthorized
        }

        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            throw TranscriptionError.recognizerUnavailable
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            request.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()

        isTranscribing = true

        recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                if let result = result {
                    let text = result.bestTranscription.formattedString
                    if result.isFinal {
                        self?.isTranscribing = false
                        onFinalResult(text)
                    } else {
                        onPartialResult(text)
                    }
                }

                if error != nil {
                    self?.isTranscribing = false
                    audioEngine.stop()
                    inputNode.removeTap(onBus: 0)
                }
            }
        }
    }
}
