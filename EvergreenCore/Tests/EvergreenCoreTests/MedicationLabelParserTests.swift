import XCTest
@testable import EvergreenCore

final class MedicationLabelParserTests: XCTestCase {
    func testParsesTypicalPharmacyLabel() {
        let label = """
        CVS PHARMACY
        #1032 555-0134
        RX 7245321
        JUNE ALVAREZ
        METOPROLOL TARTRATE 50 MG TABLETS
        TAKE ONE TABLET BY MOUTH TWICE DAILY
        QTY 60  REFILLS 3
        DR. SARAH KIM
        """

        let parsed = MedicationLabelParser.parse(label)

        XCTAssertEqual(parsed?.name, "Metoprolol Tartrate")
        XCTAssertEqual(parsed?.dosage, "50 mg")
        XCTAssertEqual(parsed?.schedule, "Take one tablet by mouth twice daily")
        XCTAssertEqual(parsed?.prescriber, "Dr. Sarah Kim")
        XCTAssertEqual(parsed?.pharmacy, "Cvs Pharmacy")
    }

    func testParsesDecimalDoseAndMcgUnits() {
        let label = """
        LEVOTHYROXINE 0.075 MCG TABLETS
        TAKE ONE TABLET DAILY ON EMPTY STOMACH
        """

        let parsed = MedicationLabelParser.parse(label)

        XCTAssertEqual(parsed?.name, "Levothyroxine")
        XCTAssertEqual(parsed?.dosage, "0.075 mcg")
        XCTAssertEqual(parsed?.schedule, "Take one tablet daily on empty stomach")
    }

    func testReturnsNilWhenNoDrugLineFound() {
        let text = """
        RECEIPT
        TOTAL 14.99
        THANK YOU FOR SHOPPING
        """

        XCTAssertNil(MedicationLabelParser.parse(text))
    }

    func testDoesNotMistakeQuantityLineForDrug() {
        let label = """
        QTY 60 REFILLS 3
        LISINOPRIL 10 MG TABLETS
        """

        let parsed = MedicationLabelParser.parse(label)

        XCTAssertEqual(parsed?.name, "Lisinopril")
        XCTAssertEqual(parsed?.dosage, "10 mg")
    }
}
