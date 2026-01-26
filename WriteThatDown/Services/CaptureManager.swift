import Foundation
import Combine

@MainActor
final class CaptureManager: ObservableObject {
    @Published private(set) var state: CaptureState = .idle
    @Published private(set) var currentTranscription: String = ""
    @Published private(set) var recordingDuration: TimeInterval = 0

    let audioRecorder: AudioRecorderService
    let transcriptionService: TranscriptionService
    let parsingService: ParsingService
    let storageService: StorageService

    private var cancellables = Set<AnyCancellable>()

    init() {
        self.audioRecorder = AudioRecorderService()
        self.transcriptionService = TranscriptionService()
        self.parsingService = ParsingService()
        self.storageService = .shared

        setupBindings()

        // Load LLM model in background
        Task {
            await parsingService.loadModel()
        }
    }

    private func setupBindings() {
        audioRecorder.$recordingDuration
            .assign(to: &$recordingDuration)

        audioRecorder.onRecordingComplete = { [weak self] url in
            Task { @MainActor in
                await self?.processRecording(at: url)
            }
        }

        audioRecorder.onRecordingError = { [weak self] error in
            Task { @MainActor in
                self?.state = .error(error.localizedDescription)
            }
        }
    }

    // MARK: - Voice Capture

    func startRecording() async {
        do {
            state = .recording
            currentTranscription = ""
            _ = try await audioRecorder.startRecording()
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    func stopRecording() {
        audioRecorder.stopRecording()
    }

    func cancelRecording() {
        audioRecorder.cancelRecording()
        reset()
    }

    private func processRecording(at url: URL) async {
        state = .transcribing
        print("[CaptureManager] Processing recording at: \(url)")

        do {
            let transcription = try await transcriptionService.transcribe(audioURL: url)
            print("[CaptureManager] Transcription: '\(transcription)'")
            currentTranscription = transcription

            state = .parsing
            print("[CaptureManager] Starting parsing...")
            let items = await parsingService.parseWithFallback(transcription: transcription)
            print("[CaptureManager] Parsed \(items.count) items")

            state = .result(items)

            audioRecorder.deleteRecording(at: url)
        } catch {
            print("[CaptureManager] Error: \(error.localizedDescription)")
            state = .error(error.localizedDescription)
        }
    }

    // MARK: - Text Capture

    func processText(_ text: String) async {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            state = .error("Please enter some text")
            return
        }

        currentTranscription = text
        state = .parsing

        let items = await parsingService.parseWithFallback(transcription: text)
        state = .result(items)
    }

    // MARK: - Save Items

    func saveItems(_ items: [ParsedItem]) async throws {
        guard !items.isEmpty else { return }

        let capture = try storageService.createCapture(rawTranscription: currentTranscription)
        _ = try storageService.createItems(from: items, capture: capture)

        reset()
    }

    func saveItem(_ item: ParsedItem) async throws {
        let capture = try storageService.createCapture(rawTranscription: currentTranscription)
        _ = try storageService.createItems(from: [item], capture: capture)
    }

    // MARK: - Manual Category

    func createManualItem(text: String, category: Category) async throws {
        _ = try storageService.createItem(text: text, category: category)
        reset()
    }

    // MARK: - State Management

    func reset() {
        state = .idle
        currentTranscription = ""
        recordingDuration = 0
    }

    func dismissError() {
        state = .idle
    }
}
