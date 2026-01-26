import Combine
import ExecuTorchLLM
import Foundation

/// Service for running on-device LLM inference using ExecuTorch
@MainActor
final class LLMService: ObservableObject {
    @Published private(set) var isLoaded = false
    @Published private(set) var isGenerating = false
    @Published private(set) var loadError: String?

    private var textRunner: TextRunner?
    private let runnerQueue = DispatchQueue(label: "com.writethatdown.llm")

    // MARK: - Model Loading

    func loadModel() async throws {
        guard !isLoaded else { return }

        guard let modelPath = Bundle.main.path(forResource: "qwen3_4B_model", ofType: "pte") else {
            loadError = "Model file not found in bundle"
            throw LLMError.modelNotFound
        }

        guard let tokenizerPath = Bundle.main.path(forResource: "tokenizer_4b", ofType: "json") else {
            loadError = "Tokenizer file not found in bundle"
            throw LLMError.tokenizerNotFound
        }

        print("[LLMService] Loading model from: \(modelPath)")
        print("[LLMService] Loading tokenizer from: \(tokenizerPath)")

        // Load on background queue
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            runnerQueue.async { [weak self] in
                let runner = TextRunner(
                    modelPath: modelPath,
                    tokenizerPath: tokenizerPath
                )

                // Explicitly load the model
                do {
                    try runner.load()
                    print("[LLMService] Model explicitly loaded")
                } catch {
                    print("[LLMService] Model load error: \(error)")
                    DispatchQueue.main.async {
                        self?.loadError = error.localizedDescription
                        continuation.resume(throwing: error)
                    }
                    return
                }

                DispatchQueue.main.async {
                    self?.textRunner = runner
                    self?.isLoaded = true
                    self?.loadError = nil
                    print("[LLMService] Model loaded successfully")
                    continuation.resume()
                }
            }
        }
    }

    // MARK: - Generation

    /// Generate a completion for the given prompt
    func generate(prompt: String, maxTokens: Int = 512) async throws -> String {
        guard isLoaded, let runner = textRunner else {
            throw LLMError.modelNotLoaded
        }

        isGenerating = true
        defer { isGenerating = false }

        // Format prompt for Qwen3
        let formattedPrompt = formatQwen3Prompt(prompt)

        return try await withCheckedThrowingContinuation { continuation in
            runnerQueue.async { [weak self] in
                var result = ""
                var tokenCount = 0

                print("[LLMService] Starting generation...")
                print("[LLMService] Prompt length: \(formattedPrompt.count) chars")

                do {
                    // Model was exported with --max_seq_length 512
                    try runner.generate(formattedPrompt, Config {
                        $0.sequenceLength = 512  // Must match model export setting
                        $0.maximumNewTokens = maxTokens
                        $0.temperature = 0.6
                    }) { token in
                        tokenCount += 1

                        // Log first few tokens
                        if tokenCount <= 5 {
                            print("[LLMService] Token \(tokenCount): '\(token)'")
                        }

                        // Skip special tokens and thinking blocks
                        if token.hasPrefix("<") && token.hasSuffix(">") { return }
                        if token == "<think>" || token == "</think>" { return }

                        result += token

                        // Stop if we see end of JSON (either {"items":[...]} or bare [...])
                        let trimmed = result.trimmingCharacters(in: .whitespacesAndNewlines)
                        if trimmed.hasSuffix("}]}") || (trimmed.hasPrefix("[") && trimmed.hasSuffix("}]")) {
                            print("[LLMService] Found end of JSON, stopping")
                            runner.stop()
                        }
                    }

                    print("[LLMService] Generation complete")
                    runner.reset()

                    DispatchQueue.main.async {
                        print("[LLMService] Generated \(tokenCount) tokens")
                        print("[LLMService] Result: \(result.prefix(200))...")
                        continuation.resume(returning: result)
                    }
                } catch {
                    print("[LLMService] Generation error: \(error)")
                    runner.reset()
                    DispatchQueue.main.async {
                        continuation.resume(throwing: error)
                    }
                }
            }
        }
    }

    /// Parse transcription into items using the LLM
    func parseTranscription(_ transcription: String) async throws -> LLMParseResult {
        let prompt = """
        Extract items from this transcription. Categorize each as task, idea, note, or question.
        Output ONLY this JSON format: {"items":[{"type":"...","content":"..."}]}

        Transcription: \(transcription)
        """

        let response = try await generate(prompt: prompt, maxTokens: 256)
        return try parseResponse(response)
    }

    // MARK: - Private

    private func formatQwen3Prompt(_ userMessage: String) -> String {
        // Qwen3 chat format with /no_think to disable reasoning and speed up generation
        return """
        <|im_start|>system
        You are a helpful assistant that extracts and categorizes items from transcriptions. Output JSON only.
        <|im_end|>
        <|im_start|>user
        \(userMessage) /no_think<|im_end|>
        <|im_start|>assistant
        """
    }

    private func parseResponse(_ response: String) throws -> LLMParseResult {
        var cleaned = response

        // The model echoes back the prompt - extract only the assistant's response
        // Look for the last occurrence of the assistant marker
        if let assistantRange = cleaned.range(of: "<|im_start|>assistant", options: .backwards) {
            cleaned = String(cleaned[assistantRange.upperBound...])
        }

        // Remove thinking tags and their content
        if let thinkStart = cleaned.range(of: "<think>"),
           let thinkEnd = cleaned.range(of: "</think>") {
            cleaned = String(cleaned[thinkEnd.upperBound...])
        }

        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)

        // Remove markdown code blocks if present
        if cleaned.hasPrefix("```json") {
            cleaned = String(cleaned.dropFirst(7))
        }
        if cleaned.hasPrefix("```") {
            cleaned = String(cleaned.dropFirst(3))
        }
        if cleaned.hasSuffix("```") {
            cleaned = String(cleaned.dropLast(3))
        }
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)

        let decoder = JSONDecoder()

        // Try to find JSON object {"items": [...]}
        if let startIndex = cleaned.firstIndex(of: "{"),
           let endIndex = cleaned.lastIndex(of: "}") {
            let jsonString = String(cleaned[startIndex...endIndex])
            if let data = jsonString.data(using: .utf8),
               let result = try? decoder.decode(LLMParseResult.self, from: data) {
                return result
            }
        }

        // Try to find bare JSON array [...]
        if let startIndex = cleaned.firstIndex(of: "["),
           let endIndex = cleaned.lastIndex(of: "]") {
            let jsonString = String(cleaned[startIndex...endIndex])
            if let data = jsonString.data(using: .utf8),
               let items = try? decoder.decode([LLMParsedItem].self, from: data) {
                return LLMParseResult(items: items)
            }
        }

        throw LLMError.invalidResponse("No valid JSON found in: \(cleaned.prefix(100))")
    }
}

// MARK: - Models

struct LLMParseResult: Codable {
    let items: [LLMParsedItem]
}

struct LLMParsedItem: Codable {
    let type: String?
    let category: String?
    let text: String?
    let content: String?

    var resolvedCategory: String {
        (type ?? category ?? "note").lowercased()
    }

    var resolvedText: String {
        (text ?? content ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

enum LLMError: LocalizedError {
    case modelNotFound
    case tokenizerNotFound
    case modelNotLoaded
    case invalidResponse(String)

    var errorDescription: String? {
        switch self {
        case .modelNotFound: return "Model file not found"
        case .tokenizerNotFound: return "Tokenizer file not found"
        case .modelNotLoaded: return "Model not loaded"
        case .invalidResponse(let msg): return "Invalid response: \(msg)"
        }
    }
}
