import SwiftUI

struct CaptureView: View {
    @StateObject private var captureManager = CaptureManager()
    @State private var showTextCapture = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()

                statusView

                captureButton

                Spacer()

                textCaptureButton
            }
            .padding()
            .navigationTitle("Capture")
            .sheet(isPresented: $showTextCapture) {
                TextCaptureView(captureManager: captureManager)
            }
            .alert("Error", isPresented: showingError) {
                Button("OK") {
                    captureManager.dismissError()
                }
            } message: {
                if case .error(let message) = captureManager.state {
                    Text(message)
                }
            }
        }
    }

    private var showingError: Binding<Bool> {
        Binding(
            get: {
                if case .error = captureManager.state {
                    return true
                }
                return false
            },
            set: { _ in }
        )
    }

    @ViewBuilder
    private var statusView: some View {
        switch captureManager.state {
        case .idle:
            VStack(spacing: 8) {
                Image(systemName: "mic.circle")
                    .font(.system(size: 60))
                    .foregroundStyle(.secondary)
                Text("Tap to capture a thought")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }

        case .recording:
            RecordingView(duration: captureManager.recordingDuration) {
                captureManager.stopRecording()
            }

        case .transcribing:
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                Text("Transcribing...")
                    .font(.headline)
            }

        case .parsing:
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                Text("Analyzing...")
                    .font(.headline)
                if !captureManager.currentTranscription.isEmpty {
                    Text(captureManager.currentTranscription)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
            }

        case .result(let items):
            ResultView(
                items: items,
                transcription: captureManager.currentTranscription,
                onSave: { selectedItems in
                    Task {
                        try? await captureManager.saveItems(selectedItems)
                    }
                },
                onDiscard: {
                    captureManager.reset()
                }
            )

        case .error:
            EmptyView()
        }
    }

    @ViewBuilder
    private var captureButton: some View {
        switch captureManager.state {
        case .idle:
            Button {
                Task {
                    await captureManager.startRecording()
                }
            } label: {
                Circle()
                    .fill(.blue)
                    .frame(width: 80, height: 80)
                    .overlay {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(.white)
                    }
            }
            .buttonStyle(.plain)

        case .recording:
            Button {
                captureManager.cancelRecording()
            } label: {
                Text("Cancel")
                    .foregroundStyle(.red)
            }

        case .result:
            EmptyView()

        default:
            EmptyView()
        }
    }

    private var textCaptureButton: some View {
        Button {
            showTextCapture = true
        } label: {
            Label("Type instead", systemImage: "keyboard")
                .font(.subheadline)
        }
        .opacity(captureManager.state == .idle ? 1 : 0)
        .disabled(captureManager.state != .idle)
    }
}

#Preview {
    CaptureView()
}
