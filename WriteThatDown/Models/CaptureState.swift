import Foundation

enum CaptureState: Equatable {
    case idle
    case recording
    case transcribing
    case parsing
    case result([ParsedItem])
    case error(String)

    var isProcessing: Bool {
        switch self {
        case .recording, .transcribing, .parsing:
            return true
        default:
            return false
        }
    }

    var statusMessage: String {
        switch self {
        case .idle:
            return "Tap to capture"
        case .recording:
            return "Listening..."
        case .transcribing:
            return "Transcribing..."
        case .parsing:
            return "Analyzing..."
        case .result:
            return "Done"
        case .error(let message):
            return message
        }
    }
}
