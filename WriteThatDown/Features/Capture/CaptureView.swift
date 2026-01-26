import SwiftUI

struct CaptureView: View {
    @StateObject private var captureManager = CaptureManager()
    @State private var showTextCapture = false
    @State private var pulseAnimation = false
    @State private var appearAnimation = false

    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Theme.base
                    .ignoresSafeArea()

                // Subtle texture overlay
                GeometryReader { geo in
                    Canvas { context, size in
                        for _ in 0..<50 {
                            let x = CGFloat.random(in: 0...size.width)
                            let y = CGFloat.random(in: 0...size.height)
                            context.opacity = 0.03
                            context.fill(
                                Circle().path(in: CGRect(x: x, y: y, width: 2, height: 2)),
                                with: .color(Theme.text)
                            )
                        }
                    }
                }
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header
                    headerView
                        .padding(.top, 20)

                    Spacer()

                    // Main content
                    statusView
                        .opacity(appearAnimation ? 1 : 0)
                        .offset(y: appearAnimation ? 0 : 20)

                    Spacer()

                    // Capture button
                    captureButton
                        .padding(.bottom, 20)

                    // Text capture option
                    textCaptureButton
                        .padding(.bottom, 40)
                }
                .padding(.horizontal, 24)
            }
            .navigationBarHidden(true)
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
            .onAppear {
                withAnimation(.easeOut(duration: 0.6)) {
                    appearAnimation = true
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

    // MARK: - Header

    private var headerView: some View {
        VStack(spacing: 8) {
            Text("Write That Down")
                .font(ThemeTypography.largeTitle)
                .foregroundStyle(Theme.red)

            Rectangle()
                .fill(Theme.surface2)
                .frame(height: 1)
                .frame(maxWidth: 200)
        }
    }

    // MARK: - Status View

    @ViewBuilder
    private var statusView: some View {
        switch captureManager.state {
        case .idle:
            idleView

        case .recording:
            RecordingView(duration: captureManager.recordingDuration) {
                captureManager.stopRecording()
            }

        case .transcribing:
            processingView(title: "Transcribing", subtitle: "Converting speech to text...")

        case .parsing:
            VStack(spacing: 20) {
                processingView(title: "Analyzing", subtitle: "Understanding your thought...")

                if !captureManager.currentTranscription.isEmpty {
                    Text("\"\(captureManager.currentTranscription)\"")
                        .font(ThemeTypography.subheadline)
                        .italic()
                        .foregroundStyle(Theme.subtext0)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .lineLimit(3)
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

    private var idleView: some View {
        VStack(spacing: 24) {
            // Decorative icon with glow
            ZStack {
                // Glow effect
                Circle()
                    .fill(Theme.red.opacity(0.1))
                    .frame(width: 120, height: 120)
                    .blur(radius: 20)
                    .scaleEffect(pulseAnimation ? 1.1 : 0.9)

                // Icon
                Image(systemName: "mic.circle.fill")
                    .font(.system(size: 72, weight: .light))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Theme.red, Theme.peach],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                    pulseAnimation = true
                }
            }

            VStack(spacing: 8) {
                Text("Capture a thought")
                    .font(ThemeTypography.title2)
                    .foregroundStyle(Theme.text)

                Text("Tap to start recording your voice")
                    .font(ThemeTypography.subheadline)
                    .foregroundStyle(Theme.subtext0)
            }
        }
    }

    private func processingView(title: String, subtitle: String) -> some View {
        VStack(spacing: 20) {
            // Custom loading indicator
            ZStack {
                Circle()
                    .stroke(Theme.surface2, lineWidth: 4)
                    .frame(width: 60, height: 60)

                Circle()
                    .trim(from: 0, to: 0.3)
                    .stroke(
                        LinearGradient(
                            colors: [Theme.teal, Theme.blue],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round)
                    )
                    .frame(width: 60, height: 60)
                    .rotationEffect(.degrees(pulseAnimation ? 360 : 0))
                    .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: pulseAnimation)
            }

            VStack(spacing: 4) {
                Text(title)
                    .font(ThemeTypography.headline)
                    .foregroundStyle(Theme.text)

                Text(subtitle)
                    .font(ThemeTypography.caption)
                    .foregroundStyle(Theme.subtext0)
            }
        }
        .themedCard(padding: 32, cornerRadius: Theme.cornerRadiusLarge)
    }

    // MARK: - Capture Button

    @ViewBuilder
    private var captureButton: some View {
        switch captureManager.state {
        case .idle:
            Button {
                Task {
                    await captureManager.startRecording()
                }
            } label: {
                ZStack {
                    // Outer ring
                    Circle()
                        .stroke(Theme.surface2, lineWidth: 4)
                        .frame(width: 88, height: 88)

                    // Inner filled circle
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Theme.red, Theme.maroon],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 72, height: 72)
                        .shadow(color: Theme.red.opacity(0.3), radius: 12, x: 0, y: 6)

                    // Icon
                    Image(systemName: "mic.fill")
                        .font(.system(size: 28, weight: .medium))
                        .foregroundStyle(.white)
                }
            }
            .buttonStyle(.plain)
            .scaleEffect(pulseAnimation ? 1.02 : 1.0)

        case .recording:
            Button {
                captureManager.cancelRecording()
            } label: {
                Text("Cancel")
                    .font(ThemeTypography.headline)
                    .foregroundStyle(Theme.red)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                            .stroke(Theme.red, lineWidth: 2)
                    )
            }

        case .result:
            EmptyView()

        default:
            EmptyView()
        }
    }

    // MARK: - Text Capture Button

    private var textCaptureButton: some View {
        Button {
            showTextCapture = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "keyboard")
                    .font(.system(size: 14, weight: .medium))
                Text("Type instead")
                    .font(ThemeTypography.caption)
                    .fontWeight(.medium)
            }
            .foregroundStyle(Theme.blue)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                    .fill(Theme.blue.opacity(0.1))
            )
        }
        .opacity(captureManager.state == .idle ? 1 : 0)
        .disabled(captureManager.state != .idle)
    }
}

#Preview {
    CaptureView()
}
