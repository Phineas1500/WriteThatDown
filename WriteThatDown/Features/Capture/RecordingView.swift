import SwiftUI

struct RecordingView: View {
    let duration: TimeInterval
    let onStop: () -> Void

    @State private var isPulsing = false
    @State private var wavePhase: CGFloat = 0

    var body: some View {
        VStack(spacing: 32) {
            // Recording indicator with waves
            ZStack {
                // Outer pulse rings
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(Theme.red.opacity(0.15 - Double(i) * 0.05), lineWidth: 2)
                        .frame(width: 140 + CGFloat(i) * 30, height: 140 + CGFloat(i) * 30)
                        .scaleEffect(isPulsing ? 1.1 : 0.9)
                        .animation(
                            .easeInOut(duration: 1.2)
                            .repeatForever(autoreverses: true)
                            .delay(Double(i) * 0.15),
                            value: isPulsing
                        )
                }

                // Inner glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Theme.red.opacity(0.3), Theme.red.opacity(0)],
                            center: .center,
                            startRadius: 30,
                            endRadius: 70
                        )
                    )
                    .frame(width: 140, height: 140)
                    .scaleEffect(isPulsing ? 1.15 : 0.95)
                    .animation(
                        .easeInOut(duration: 0.8)
                        .repeatForever(autoreverses: true),
                        value: isPulsing
                    )

                // Stop button
                Button {
                    onStop()
                } label: {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Theme.red, Theme.maroon],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 80, height: 80)
                            .shadow(color: Theme.red.opacity(0.4), radius: 16, x: 0, y: 8)

                        // Stop icon (rounded square)
                        RoundedRectangle(cornerRadius: 6)
                            .fill(.white)
                            .frame(width: 24, height: 24)
                    }
                }
                .buttonStyle(.plain)
            }

            // Info section
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Theme.red)
                        .frame(width: 8, height: 8)
                        .opacity(isPulsing ? 1 : 0.3)
                        .animation(
                            .easeInOut(duration: 0.6)
                            .repeatForever(autoreverses: true),
                            value: isPulsing
                        )

                    Text("Recording")
                        .font(ThemeTypography.headline)
                        .foregroundStyle(Theme.text)
                }

                // Duration display
                Text(formattedDuration)
                    .font(.system(size: 36, weight: .light, design: .monospaced))
                    .foregroundStyle(Theme.text)
                    .monospacedDigit()

                Text("Tap to stop")
                    .font(ThemeTypography.caption)
                    .foregroundStyle(Theme.subtext0)
            }
            .themedCard(padding: 24, cornerRadius: Theme.cornerRadiusMedium)
        }
        .onAppear {
            isPulsing = true
        }
    }

    private var formattedDuration: String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        let tenths = Int((duration * 10).truncatingRemainder(dividingBy: 10))
        return String(format: "%d:%02d.%d", minutes, seconds, tenths)
    }
}

#Preview {
    ZStack {
        Theme.base.ignoresSafeArea()
        RecordingView(duration: 5.3) {
            print("Stop")
        }
    }
}
