import XCTest
@testable import EvergreenCore

final class InsuranceCardParserTests: XCTestCase {
    func testParsesMedicareCard() {
        let card = """
        MEDICARE HEALTH INSURANCE
        Name: JUNE ALVAREZ
        Medicare Number: 1EG4-TE5-MK72
        Entitled to: PART A  03-01-2019
        PART B  03-01-2019
        """

        let parsed = InsuranceCardParser.parse(card)

        XCTAssertEqual(parsed?.carrier, "Medicare")
        XCTAssertEqual(parsed?.memberID, "1EG4-TE5-MK72")
        XCTAssertEqual(parsed?.planName, "Part A, Part B")
    }

    func testParsesCommercialPPOCard() {
        let card = """
        Blue Cross Blue Shield
        Member ID: ABC123456789
        Group #: 44710
        PPO
        """

        let parsed = InsuranceCardParser.parse(card)

        XCTAssertEqual(parsed?.carrier, "Blue Cross")
        XCTAssertEqual(parsed?.memberID, "ABC123456789")
        XCTAssertEqual(parsed?.groupNumber, "44710")
        XCTAssertEqual(parsed?.planName, "PPO")
    }

    func testRejectsMemberIDWithoutDigits() {
        let card = """
        AETNA
        Member ID: PENDING
        """

        let parsed = InsuranceCardParser.parse(card)

        XCTAssertEqual(parsed?.carrier, "Aetna")
        XCTAssertEqual(parsed?.memberID, "")
    }

    func testReturnsNilForUnrelatedText() {
        XCTAssertNil(InsuranceCardParser.parse("Shopping list: milk, eggs, bread"))
    }
}
