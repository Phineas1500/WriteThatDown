import SwiftUI

struct RecordingView: View {
    let duration: TimeInterval
    let onStop: () -> Void

    @State private var isPulsing = false

    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(.red.opacity(0.2))
                    .frame(width: 120, height: 120)
                    .scaleEffect(isPulsing ? 1.3 : 1.0)
                    .animation(
                        .easeInOut(duration: 0.8)
                        .repeatForever(autoreverses: true),
                        value: isPulsing
                    )

                Circle()
                    .fill(.red.opacity(0.3))
                    .frame(width: 100, height: 100)
                    .scaleEffect(isPulsing ? 1.2 : 1.0)
                    .animation(
                        .easeInOut(duration: 0.8)
                        .repeatForever(autoreverses: true)
                        .delay(0.1),
                        value: isPulsing
                    )

                Button {
                    onStop()
                } label: {
                    Circle()
                        .fill(.red)
                        .frame(width: 80, height: 80)
                        .overlay {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(.white)
                                .frame(width: 28, height: 28)
                        }
                }
                .buttonStyle(.plain)
            }

            VStack(spacing: 8) {
                Text("Listening...")
                    .font(.headline)

                Text(formattedDuration)
                    .font(.system(.title2, design: .monospaced))
                    .foregroundStyle(.secondary)

                Text("Tap to stop or wait for silence")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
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
    RecordingView(duration: 5.3) {
        print("Stop")
    }
}
