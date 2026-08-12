import XCTest
@testable import EvergreenCore

final class VaultIntelligenceTests: XCTestCase {
    private let intelligence = KeywordVaultIntelligence()

    func testFindsMedicareNumberFromCardText() {
        let doc = SearchableDocument(
            title: "Medicare card",
            text: "MEDICARE HEALTH INSURANCE\nName: June Alvarez\nMedicare Number: 1EG4-TE5-MK72\nPart B effective 2019"
        )

        let answer = intelligence.answer(question: "What is mom's Medicare number?", in: [doc])

        XCTAssertEqual(answer?.documentTitle, "Medicare card")
        XCTAssertTrue(answer?.snippet.contains("1EG4-TE5-MK72") ?? false)
    }

    func testPrefersDocumentWithStrongerMatch() {
        let discharge = SearchableDocument(
            title: "Discharge papers",
            text: "Follow up with cardiology in two weeks.\nNo dietary restrictions."
        )
        let insurance = SearchableDocument(
            title: "Blue Cross card",
            text: "Member ID: ABC123456\nGroup: 4471\nPPO Plan"
        )

        let answer = intelligence.answer(question: "what is the group number on the insurance card", in: [discharge, insurance])

        XCTAssertEqual(answer?.documentTitle, "Blue Cross card")
        XCTAssertTrue(answer?.snippet.contains("4471") ?? false)
    }

    func testReturnsNilWhenNothingMatches() {
        let doc = SearchableDocument(
            title: "Discharge papers",
            text: "Patient discharged in stable condition."
        )

        XCTAssertNil(intelligence.answer(question: "What is the wifi password?", in: [doc]))
    }

    func testReturnsNilForStopwordOnlyQuestion() {
        let doc = SearchableDocument(title: "Anything", text: "Anything at all")
        XCTAssertNil(intelligence.answer(question: "what is the", in: [doc]))
    }
}
