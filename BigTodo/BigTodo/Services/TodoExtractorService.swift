import Foundation
import NaturalLanguage

struct ExtractedTodo {
    let title: String
    let priority: TodoPriority
    let confidence: Double
}

final class TodoExtractorService {
    private let actionPhrases = [
        "need to", "needs to", "have to", "has to", "must", "should",
        "going to", "will", "want to", "wants to", "plan to", "plans to",
        "remember to", "don't forget", "make sure", "remind me",
        "pick up", "call", "email", "text", "send", "buy", "get", "check",
        "follow up", "schedule", "book", "reserve", "order", "finish",
        "complete", "submit", "review", "update", "fix", "prepare",
        "let me know", "reach out", "circle back", "touch base"
    ]

    private let highPriorityPhrases = [
        "urgent", "asap", "immediately", "critical", "important",
        "priority", "deadline", "due today", "due tomorrow", "right away"
    ]

    private let lowPriorityPhrases = [
        "maybe", "possibly", "eventually", "someday", "when you get a chance",
        "no rush", "whenever", "at some point"
    ]

    func extract(from transcriptionText: String) -> [ExtractedTodo] {
        let sentences = splitIntoSentences(transcriptionText)
        var results: [ExtractedTodo] = []

        for sentence in sentences {
            if let todo = analyzeSentence(sentence) {
                results.append(todo)
            }
        }

        return results
    }

    private func splitIntoSentences(_ text: String) -> [String] {
        var sentences: [String] = []
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = text
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            let sentence = String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !sentence.isEmpty {
                sentences.append(sentence)
            }
            return true
        }
        return sentences
    }

    private func analyzeSentence(_ sentence: String) -> ExtractedTodo? {
        let lower = sentence.lowercased()
        var matchScore = 0.0

        for phrase in actionPhrases {
            if lower.contains(phrase) {
                matchScore += 1.0
                break
            }
        }

        guard matchScore > 0 else { return nil }

        let priority = determinePriority(lower)
        let cleanedTitle = cleanTitle(sentence)

        guard cleanedTitle.count >= 5 else { return nil }

        return ExtractedTodo(
            title: cleanedTitle,
            priority: priority,
            confidence: matchScore
        )
    }

    private func determinePriority(_ text: String) -> TodoPriority {
        for phrase in highPriorityPhrases {
            if text.contains(phrase) { return .high }
        }
        for phrase in lowPriorityPhrases {
            if text.contains(phrase) { return .low }
        }
        return .medium
    }

    private func cleanTitle(_ sentence: String) -> String {
        var cleaned = sentence
        cleaned = cleaned.replacingOccurrences(of: "^(I |We |You )", with: "", options: [.regularExpression, .caseInsensitive])
        if cleaned.count > 120 {
            cleaned = String(cleaned.prefix(120)) + "..."
        }
        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
