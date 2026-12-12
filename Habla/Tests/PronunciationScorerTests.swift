import XCTest
@testable import Habla

final class PronunciationScorerTests: XCTestCase {
    func testExactMatchScoresOne() {
        XCTAssertEqual(PronunciationScorer.score(transcription: "hola amigo", reference: "hola amigo"), 1.0)
    }

    func testIgnoresCaseAndPunctuation() {
        XCTAssertEqual(PronunciationScorer.score(transcription: "Hola, Amigo!", reference: "hola amigo"), 1.0)
    }

    func testPartialMatch() {
        XCTAssertEqual(PronunciationScorer.score(transcription: "hola", reference: "hola amigo"), 0.5, accuracy: 0.0001)
    }

    func testNoMatchScoresZero() {
        XCTAssertEqual(PronunciationScorer.score(transcription: "adios", reference: "hola amigo"), 0.0)
    }

    func testEmptyReferenceScoresOne() {
        XCTAssertEqual(PronunciationScorer.score(transcription: "anything", reference: ""), 1.0)
    }
}
