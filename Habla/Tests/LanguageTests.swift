import XCTest
@testable import Habla

final class LanguageTests: XCTestCase {
    func testAllLanguagesHaveDistinctRawValues() {
        let raw = Language.allCases.map(\.rawValue)
        XCTAssertEqual(Set(raw).count, raw.count)
    }

    func testLocaleMatchesBCP47Code() {
        for language in Language.allCases {
            XCTAssertEqual(language.locale.identifier.replacingOccurrences(of: "_", with: "-"), language.bcp47Code)
        }
    }

    func testDisplayNamesNonEmpty() {
        for language in Language.allCases {
            XCTAssertFalse(language.displayName.isEmpty)
        }
    }
}
