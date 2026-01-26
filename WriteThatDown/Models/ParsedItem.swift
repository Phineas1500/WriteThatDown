import Foundation

struct ParsedItem: Codable, Identifiable, Equatable {
    let id: UUID
    let text: String
    let category: Category
    let confidence: Double

    init(id: UUID = UUID(), text: String, category: Category, confidence: Double = 1.0) {
        self.id = id
        self.text = text
        self.category = category
        self.confidence = min(max(confidence, 0.0), 1.0)
    }

    var isLowConfidence: Bool {
        confidence < 0.7
    }
}

struct ParseResponse: Codable {
    let items: [ParsedItemDTO]

    struct ParsedItemDTO: Codable {
        let text: String
        let category: String
        let confidence: Double

        func toParsedItem() -> ParsedItem {
            ParsedItem(
                text: text,
                category: Category(rawValue: category.lowercased()) ?? .note,
                confidence: confidence
            )
        }
    }
}
