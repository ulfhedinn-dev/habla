import XCTest
@testable import Habla

final class ConversationMessageTests: XCTestCase {
    func testDefaultsAreFilledIn() {
        let before = Date.now
        let a = ConversationMessage(role: .user, text: "hola")
        let b = ConversationMessage(role: .user, text: "hola")
        XCTAssertNil(a.pronunciationScore)
        XCTAssertNotEqual(a.id, b.id)
        XCTAssertGreaterThanOrEqual(a.timestamp, before)
    }

    func testExplicitValuesAreKept() {
        let id = UUID()
        let when = Date(timeIntervalSince1970: 1_800_000_000)
        let m = ConversationMessage(id: id, role: .assistant, text: "bonjour", pronunciationScore: 0.5, timestamp: when)
        XCTAssertEqual(m.id, id)
        XCTAssertEqual(m.role, .assistant)
        XCTAssertEqual(m.text, "bonjour")
        XCTAssertEqual(m.pronunciationScore, 0.5)
        XCTAssertEqual(m.timestamp, when)
    }
}
