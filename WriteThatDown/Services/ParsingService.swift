import Combine
import Foundation

@MainActor
final class ParsingService: ObservableObject {
    @Published private(set) var isParsing = false
    @Published private(set) var isModelLoaded = false

    private let llmService = LLMService()
    private var useLLM = true  // Toggle for LLM vs rule-based

    // MARK: - Initialization

    func loadModel() async {
        do {
            try await llmService.loadModel()
            isModelLoaded = true
            print("[ParsingService] LLM model loaded")
        } catch {
            print("[ParsingService] Failed to load LLM: \(error). Falling back to rule-based parsing.")
            useLLM = false
        }
    }

    // MARK: - Parsing

    func parse(transcription: String) async -> [ParsedItem] {
        let text = transcription.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            print("[ParsingService] Transcription is empty, returning no items")
            return []
        }

        isParsing = true
        defer { isParsing = false }

        print("[ParsingService] Parsing: '\(text)'")

        // Try LLM first if available
        if useLLM && isModelLoaded {
            do {
                let result = try await llmService.parseTranscription(text)
                let items = result.items.compactMap { item -> ParsedItem? in
                    let itemText = item.resolvedText
                    guard !itemText.isEmpty else { return nil }

                    let category = Category.from(string: item.resolvedCategory)
                    return ParsedItem(text: itemText, category: category, confidence: 0.9)
                }

                if !items.isEmpty {
                    print("[ParsingService] LLM parsed \(items.count) items")
                    return items
                }
            } catch {
                print("[ParsingService] LLM parsing failed: \(error). Using fallback.")
            }
        }

        // Fallback to rule-based parsing
        return parseWithRules(text)
    }

    // Legacy method for compatibility
    func parseWithFallback(transcription: String, fallbackCategory: Category = .note) async -> [ParsedItem] {
        return await parse(transcription: transcription)
    }

    // MARK: - Rule-Based Parsing (Fallback)

    private func parseWithRules(_ text: String) -> [ParsedItem] {
        let sentences = splitIntoSentences(text)
        let items = sentences.flatMap { splitOnConjunctions($0) }

        let parsed = items.compactMap { item -> ParsedItem? in
            let trimmed = item.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            return categorize(trimmed)
        }

        print("[ParsingService] Rule-based parsed \(parsed.count) items")
        return parsed
    }

    // MARK: - Text Splitting

    private func splitIntoSentences(_ text: String) -> [String] {
        var sentences: [String] = []
        var current = ""

        for char in text {
            current.append(char)
            if char == "." || char == "!" || char == "?" {
                let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    sentences.append(trimmed)
                }
                current = ""
            }
        }

        let remaining = current.trimmingCharacters(in: .whitespacesAndNewlines)
        if !remaining.isEmpty {
            sentences.append(remaining)
        }

        return sentences.isEmpty ? [text] : sentences
    }

    private func splitOnConjunctions(_ text: String) -> [String] {
        let conjunctions = [" and ", " also ", " plus "]

        for conjunction in conjunctions {
            if let range = text.range(of: conjunction, options: .caseInsensitive) {
                let before = String(text[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                let after = String(text[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)

                let beforeWords = before.split(separator: " ").count
                let afterWords = after.split(separator: " ").count

                if beforeWords >= 2 && afterWords >= 2 {
                    return splitOnConjunctions(before) + splitOnConjunctions(after)
                }
            }
        }

        return [text]
    }

    // MARK: - Categorization

    private func categorize(_ text: String) -> ParsedItem {
        let lowercased = text.lowercased()

        let category: Category
        let confidence: Double

        let taskPrefixes = [
            "remind me", "don't forget", "i need to", "i have to", "i should",
            "todo", "to do", "buy ", "get ", "call ", "email ", "text ",
            "schedule ", "book ", "make ", "send ", "pick up", "drop off",
            "finish ", "complete ", "submit ", "pay ", "order ", "reserve ",
            "cancel ", "return ", "fix ", "clean ", "wash ", "cook ",
            "prepare ", "write ", "read ", "check ", "review ", "update "
        ]
        let taskContains = ["need to", "have to", "should ", "must ", "gotta ", "gonna "]

        let ideaPrefixes = [
            "what if", "maybe", "perhaps", "idea:", "how about",
            "we could", "we should", "i think we", "wouldn't it be",
            "imagine if", "consider "
        ]
        let ideaContains = [
            "could be", "might work", "might be", "could try",
            "would be cool", "would be nice", "should try"
        ]

        let questionContains = ["wonder", "curious", "do you know", "can you tell"]

        if taskPrefixes.contains(where: { lowercased.hasPrefix($0) }) ||
           taskContains.contains(where: { lowercased.contains($0) }) {
            category = .task
            confidence = 0.85
        } else if ideaPrefixes.contains(where: { lowercased.hasPrefix($0) }) ||
                  ideaContains.contains(where: { lowercased.contains($0) }) {
            category = .idea
            confidence = 0.85
        } else if lowercased.hasSuffix("?") ||
                  lowercased.hasPrefix("how ") ||
                  lowercased.hasPrefix("why ") ||
                  lowercased.hasPrefix("what ") ||
                  lowercased.hasPrefix("where ") ||
                  lowercased.hasPrefix("when ") ||
                  lowercased.hasPrefix("who ") ||
                  lowercased.hasPrefix("is ") ||
                  lowercased.hasPrefix("are ") ||
                  lowercased.hasPrefix("can ") ||
                  lowercased.hasPrefix("does ") ||
                  lowercased.hasPrefix("do ") ||
                  questionContains.contains(where: { lowercased.contains($0) }) {
            category = .question
            confidence = 0.85
        } else {
            category = .note
            confidence = 0.7
        }

        return ParsedItem(text: text, category: category, confidence: confidence)
    }
}

// MARK: - Category Extension

extension Category {
    static func from(string: String) -> Category {
        switch string.lowercased() {
        case "task": return .task
        case "idea": return .idea
        case "question": return .question
        default: return .note
        }
    }
}
