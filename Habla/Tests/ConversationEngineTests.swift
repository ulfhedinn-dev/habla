import XCTest
@testable import Habla

@MainActor
private final class StubResponder: ConversationResponder {
    var replies: [Result<String, Error>]
    private(set) var prompts: [String] = []

    init(_ replies: [Result<String, Error>]) { self.replies = replies }

    func respond(to text: String) async throws -> String {
        prompts.append(text)
        return try replies.removeFirst().get()
    }
}

private struct ModelError: Error {}

@MainActor
final class ConversationEngineTests: XCTestCase {
    private func user(_ text: String) -> ConversationMessage {
        ConversationMessage(role: .user, text: text)
    }

    func testStartsEmpty() {
        XCTAssertTrue(ConversationEngine(language: .spanish, responder: StubResponder([])).messages.isEmpty)
    }

    func testSendAppendsTheUserMessageThenTheReply() async {
        let responder = StubResponder([.success("¡Hola! ¿Cómo estás?")])
        let engine = ConversationEngine(language: .spanish, responder: responder)
        let message = user("hola")

        await engine.send(message: message)

        XCTAssertEqual(engine.messages.map(\.role), [.user, .assistant])
        XCTAssertEqual(engine.messages[0].id, message.id)
        XCTAssertEqual(engine.messages[0].text, "hola")
        XCTAssertEqual(engine.messages[1].text, "¡Hola! ¿Cómo estás?")
        XCTAssertNil(engine.messages[1].pronunciationScore)
        XCTAssertEqual(responder.prompts, ["hola"])
    }

    func testPronunciationScoreStaysOnTheUserMessage() async {
        let engine = ConversationEngine(language: .french, responder: StubResponder([.success("Bonjour")]))
        await engine.send(message: ConversationMessage(role: .user, text: "bonjour", pronunciationScore: 0.75))
        XCTAssertEqual(engine.messages[0].pronunciationScore, 0.75)
    }

    func testConversationKeepsOrderAcrossTurns() async {
        let engine = ConversationEngine(language: .portuguese, responder: StubResponder([.success("um"), .success("dois")]))
        await engine.send(message: user("a"))
        await engine.send(message: user("b"))
        XCTAssertEqual(engine.messages.map(\.text), ["a", "um", "b", "dois"])
        XCTAssertEqual(engine.messages.map(\.role), [.user, .assistant, .user, .assistant])
    }

    func testModelErrorFallsBackAndTheNextTurnCanSucceed() async {
        let responder = StubResponder([.failure(ModelError()), .success("sí")])
        let engine = ConversationEngine(language: .spanish, responder: responder)

        await engine.send(message: user("uno"))
        XCTAssertEqual(engine.messages.map(\.text), ["uno", ConversationEngine.fallbackText])

        await engine.send(message: user("dos"))
        XCTAssertEqual(engine.messages.map(\.text), ["uno", ConversationEngine.fallbackText, "dos", "sí"])
    }

    func testNoModelAvailableAlwaysFallsBack() async {
        let engine = ConversationEngine(language: .japanese, responder: nil)
        await engine.send(message: user("こんにちは"))
        await engine.send(message: user("ありがとう"))

        XCTAssertEqual(engine.messages.map(\.role), [.user, .assistant, .user, .assistant])
        XCTAssertEqual(engine.messages[1].text, ConversationEngine.fallbackText)
        XCTAssertEqual(engine.messages[3].text, ConversationEngine.fallbackText)
    }

    func testFallbackExplainsAppleIntelligence() {
        XCTAssertTrue(ConversationEngine.fallbackText.contains("Apple Intelligence"))
    }

    func testSystemPromptNamesTheLanguageForEveryLanguage() {
        for language in Language.allCases {
            let prompt = ConversationEngine.systemPrompt(for: language)
            XCTAssertTrue(prompt.contains("friendly, encouraging \(language.displayName) conversation partner"), language.rawValue)
            XCTAssertTrue(prompt.contains("Speak only in \(language.displayName)"), language.rawValue)
        }
    }

    func testConvenienceInitializerStartsEmpty() {
        // Builds the real Apple Intelligence responder where the SDK has it; nothing is sent.
        XCTAssertTrue(ConversationEngine(language: .spanish).messages.isEmpty)
    }
}
