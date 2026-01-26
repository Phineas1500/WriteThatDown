import AVFoundation
import Combine
import Foundation

@MainActor
final class AudioRecorderService: NSObject, ObservableObject {
    @Published private(set) var isRecording = false
    @Published private(set) var currentAudioURL: URL?
    @Published private(set) var recordingDuration: TimeInterval = 0

    private var audioRecorder: AVAudioRecorder?
    private var silenceTimer: Timer?
    private var durationTimer: Timer?
    private var silenceThreshold: Float = -40.0
    private var silenceDuration: TimeInterval = 3.0
    private var lastSoundTime: Date?

    var onRecordingComplete: ((URL) -> Void)?
    var onRecordingError: ((Error) -> Void)?

    enum RecordingError: LocalizedError {
        case permissionDenied
        case setupFailed
        case recordingFailed

        var errorDescription: String? {
            switch self {
            case .permissionDenied:
                return "Microphone permission denied"
            case .setupFailed:
                return "Failed to set up audio recording"
            case .recordingFailed:
                return "Recording failed"
            }
        }
    }

    func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    func startRecording() async throws -> URL {
        guard await requestPermission() else {
            throw RecordingError.permissionDenied
        }

        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.playAndRecord, mode: .default)
        try audioSession.setActive(true)

        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let audioFilename = documentsPath.appendingPathComponent("\(UUID().uuidString).wav")

        // Use Linear PCM format for better speech recognition compatibility
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVSampleRateKey: 16000.0,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false
        ]

        do {
            audioRecorder = try AVAudioRecorder(url: audioFilename, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.isMeteringEnabled = true

            guard audioRecorder?.record() == true else {
                throw RecordingError.recordingFailed
            }

            currentAudioURL = audioFilename
            isRecording = true
            recordingDuration = 0
            lastSoundTime = Date()

            startSilenceDetection()
            startDurationTimer()

            return audioFilename
        } catch {
            throw RecordingError.setupFailed
        }
    }

    func stopRecording() {
        silenceTimer?.invalidate()
        silenceTimer = nil
        durationTimer?.invalidate()
        durationTimer = nil

        audioRecorder?.stop()
        isRecording = false

        if let url = currentAudioURL {
            onRecordingComplete?(url)
        }
    }

    func cancelRecording() {
        silenceTimer?.invalidate()
        silenceTimer = nil
        durationTimer?.invalidate()
        durationTimer = nil

        audioRecorder?.stop()
        isRecording = false

        if let url = currentAudioURL {
            try? FileManager.default.removeItem(at: url)
        }
        currentAudioURL = nil
    }

    private func startSilenceDetection() {
        silenceTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkForSilence()
            }
        }
    }

    private func startDurationTimer() {
        durationTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self, self.isRecording else { return }
                self.recordingDuration += 0.1
            }
        }
    }

    private func checkForSilence() {
        guard let recorder = audioRecorder, isRecording else { return }

        recorder.updateMeters()
        let averagePower = recorder.averagePower(forChannel: 0)

        if averagePower > silenceThreshold {
            lastSoundTime = Date()
        } else if let lastSound = lastSoundTime,
                  Date().timeIntervalSince(lastSound) >= silenceDuration {
            stopRecording()
        }
    }

    func deleteRecording(at url: URL) {
        try? FileManager.default.removeItem(at: url)
    }
}

extension AudioRecorderService: AVAudioRecorderDelegate {
    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        Task { @MainActor in
            if !flag {
                onRecordingError?(RecordingError.recordingFailed)
            }
        }
    }

    nonisolated func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        Task { @MainActor in
            if let error = error {
                onRecordingError?(error)
            }
        }
    }
}
