import Foundation

// FoundationModels is available on iOS 18.1+ / macOS 15.1+ with Apple Intelligence enabled.
// Import conditionally to avoid compile errors on unsupported SDKs.
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Produces the conversation partner's reply. The app uses Apple Intelligence
/// (`AppleIntelligenceResponder`); tests inject a stub.
@MainActor
protocol ConversationResponder {
    func respond(to text: String) async throws -> String
}

#if canImport(FoundationModels)
@MainActor
final class AppleIntelligenceResponder: ConversationResponder {
    private let session: LanguageModelSession

    init(instructions: String) {
        session = LanguageModelSession(instructions: instructions)
    }

    func respond(to text: String) async throws -> String {
        try await session.respond(to: text).content
    }
}
#endif

@MainActor
final class ConversationEngine: ObservableObject {
    static let fallbackText = "Apple Intelligence is not available on this device. Practice mode coming soon."

    @Published private(set) var messages: [ConversationMessage] = []

    private let language: Language
    private let responder: ConversationResponder?

    convenience init(language: Language) {
        self.init(language: language, responder: Self.defaultResponder(for: language))
    }

    /// `responder` nil means no model is available: every message gets the fallback reply.
    init(language: Language, responder: ConversationResponder?) {
        self.language = language
        self.responder = responder
    }

    static func systemPrompt(for language: Language) -> String {
        """
        You are a friendly, encouraging \(language.displayName) conversation partner.
        Speak only in \(language.displayName). Keep responses concise (1–3 sentences).
        Gently correct grammar errors by modeling the correct form naturally.
        """
    }

    private static func defaultResponder(for language: Language) -> ConversationResponder? {
        #if canImport(FoundationModels)
        AppleIntelligenceResponder(instructions: systemPrompt(for: language))
        #else
        nil
        #endif
    }

    func send(message: ConversationMessage) async {
        messages.append(message)

        guard let responder else {
            appendFallback()
            return
        }
        do {
            let reply = try await responder.respond(to: message.text)
            messages.append(ConversationMessage(role: .assistant, text: reply))
        } catch {
            appendFallback()
        }
    }

    private func appendFallback() {
        messages.append(ConversationMessage(role: .assistant, text: Self.fallbackText))
    }
}
