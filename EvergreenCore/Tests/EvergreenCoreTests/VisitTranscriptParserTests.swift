import XCTest
@testable import EvergreenCore

final class VisitTranscriptParserTests: XCTestCase {
    func testClassifiesRealisticVisitTranscript() {
        let transcript = """
        Good to see you again June. Your blood pressure is still a little high today.
        I want to increase the lisinopril to 20 milligrams once a day.
        Keep taking the metformin with dinner like before.
        Schedule a follow up with the lab for blood work in two weeks.
        Your A1C results look stable compared to last time.
        Any questions for me today?
        """

        let summary = VisitTranscriptParser.summarize(transcript)

        XCTAssertTrue(summary.medicationChanges.contains {
            $0.contains("increase the lisinopril to 20 milligrams")
        })
        XCTAssertTrue(summary.actionItems.contains {
            $0.contains("Schedule a follow up")
        })
        XCTAssertTrue(summary.keyPoints.contains {
            $0.contains("blood pressure is still a little high")
        })
        XCTAssertTrue(summary.keyPoints.contains {
            $0.contains("A1C results look stable")
        })
    }

    func testEmptyTranscriptYieldsEmptySummary() {
        XCTAssertTrue(VisitTranscriptParser.summarize("").isEmpty)
        XCTAssertTrue(VisitTranscriptParser.summarize("Okay. Sure. Thanks.").isEmpty)
    }

    func testFormattedTextRendersSections() {
        let summary = VisitSummary(
            keyPoints: ["Blood pressure improving"],
            actionItems: ["Schedule lab work"],
            medicationChanges: ["Increase lisinopril to 20 mg"]
        )

        let text = summary.formattedText

        XCTAssertTrue(text.contains("MEDICATION CHANGES\n• Increase lisinopril to 20 mg"))
        XCTAssertTrue(text.contains("TO DO\n• Schedule lab work"))
        XCTAssertTrue(text.contains("KEY POINTS\n• Blood pressure improving"))
    }
}
