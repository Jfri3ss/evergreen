import XCTest
@testable import EvergreenCore

final class MedicationScheduleParserTests: XCTestCase {
    private func slots(_ text: String) -> [DoseSlot] {
        MedicationScheduleParser.parse(text).slots
    }

    // MARK: Frequency counts

    func testOnceDailyIsMorning() {
        XCTAssertEqual(slots("Once daily"), [.morning])
        XCTAssertEqual(slots("Daily"), [.morning])
        XCTAssertEqual(slots("1 tablet every day"), [.morning])
    }

    func testTwiceDailyIsMorningAndEvening() {
        XCTAssertEqual(slots("Twice daily with food"), [.morning, .evening])
        XCTAssertEqual(slots("2 times a day"), [.morning, .evening])
    }

    func testThreeTimesDailyAddsMidday() {
        XCTAssertEqual(slots("Three times a day"), [.morning, .midday, .evening])
        XCTAssertEqual(slots("3 times daily with meals"), [.morning, .midday, .evening])
    }

    func testEveryNHoursMapsToCount() {
        XCTAssertEqual(slots("Every 12 hours"), [.morning, .evening])
        XCTAssertEqual(slots("every 8 hrs"), [.morning, .midday, .evening])
        XCTAssertEqual(slots("Every 6 hours"), [.morning, .midday, .evening, .bedtime])
    }

    func testClinicalAbbreviations() {
        XCTAssertEqual(slots("BID"), [.morning, .evening])
        XCTAssertEqual(slots("Take 1 tab TID"), [.morning, .midday, .evening])
        XCTAssertEqual(slots("q12h"), [.morning, .evening])
        XCTAssertEqual(slots("Take q8h"), [.morning, .midday, .evening])
    }

    func testWithMealsMeansThreeTimesDaily() {
        XCTAssertEqual(slots("With meals"), [.morning, .midday, .evening])
        XCTAssertEqual(slots("Take one tablet with each meal"), [.morning, .midday, .evening])
    }

    func testPharmacySigLinesParse() {
        // What MedicationLabelParser hands over from a scanned bottle.
        XCTAssertEqual(slots("Take one tablet by mouth twice daily"), [.morning, .evening])
        XCTAssertEqual(slots("Take 1 capsule by mouth at bedtime"), [.bedtime])
    }

    func testMidnightIsBedtimeNotMorning() {
        XCTAssertEqual(slots("12am"), [.bedtime])
        XCTAssertEqual(slots("10 am"), [.morning])
    }

    // MARK: Explicit slot words

    func testBedtimeWords() {
        XCTAssertEqual(slots("At bedtime"), [.bedtime])
        XCTAssertEqual(slots("Nightly"), [.bedtime])
        XCTAssertEqual(slots("Take at night"), [.bedtime])
    }

    func testMealWordsMapToSlots() {
        XCTAssertEqual(slots("With dinner"), [.evening])
        XCTAssertEqual(slots("With breakfast"), [.morning])
        XCTAssertEqual(slots("With lunch"), [.midday])
    }

    func testCombinedSlotWords() {
        XCTAssertEqual(slots("Morning and night"), [.morning, .bedtime])
    }

    func testClockTimes() {
        XCTAssertEqual(slots("8am and 9pm"), [.morning, .bedtime])
        XCTAssertEqual(slots("Take at 7 p.m."), [.evening])
        XCTAssertEqual(slots("2pm dose"), [.midday])
    }

    func testCountFillsInAroundExplicitSlot() {
        // One named slot but "twice": fill the second from the defaults.
        XCTAssertEqual(slots("Twice daily with breakfast"), [.morning, .evening])
    }

    // MARK: As-needed and unscheduled

    func testAsNeededVariants() {
        XCTAssertTrue(MedicationScheduleParser.parse("As needed for pain").asNeeded)
        XCTAssertTrue(MedicationScheduleParser.parse("PRN").asNeeded)
        XCTAssertTrue(MedicationScheduleParser.parse("Take when needed").asNeeded)
        XCTAssertFalse(MedicationScheduleParser.parse("As needed for pain").isScheduled)
    }

    func testNonDailyCadencesAreUnscheduled() {
        XCTAssertEqual(MedicationScheduleParser.parse("Once weekly"), .unscheduled)
        XCTAssertEqual(MedicationScheduleParser.parse("Every other day"), .unscheduled)
    }

    func testBlankIsUnscheduled() {
        XCTAssertEqual(MedicationScheduleParser.parse(""), .unscheduled)
        XCTAssertEqual(MedicationScheduleParser.parse("   "), .unscheduled)
    }

    func testUnrecognizedTextDefaultsToOneMorningCheckIn() {
        XCTAssertEqual(slots("1 tablet by mouth"), [.morning])
    }
}

final class DoseChecklistTests: XCTestCase {
    func testBuildGroupsBySlotInDayOrder() {
        let checklist = DoseChecklist.build(medications: [
            .init(id: "m1", name: "Metoprolol", dosage: "50 mg", schedule: "Twice daily"),
            .init(id: "m2", name: "Atorvastatin", dosage: "20 mg", schedule: "At bedtime"),
        ])

        XCTAssertEqual(checklist.groups.map(\.slot), [.morning, .evening, .bedtime])
        XCTAssertEqual(checklist.groups[0].items.map(\.name), ["Metoprolol"])
        XCTAssertEqual(checklist.groups[2].items.map(\.name), ["Atorvastatin"])
        XCTAssertEqual(checklist.totalCount, 3)
    }

    func testTakenSlotsMarkItems() {
        let checklist = DoseChecklist.build(medications: [
            .init(id: "m1", name: "Metoprolol", schedule: "Twice daily", takenSlots: [.morning]),
        ])

        XCTAssertEqual(checklist.takenCount, 1)
        XCTAssertTrue(checklist.groups[0].items[0].isTaken)   // morning
        XCTAssertFalse(checklist.groups[1].items[0].isTaken)  // evening
        XCTAssertTrue(checklist.groups[0].isComplete)
        XCTAssertFalse(checklist.groups[1].isComplete)
    }

    func testAsNeededMedsAreListedNotTracked() {
        let checklist = DoseChecklist.build(medications: [
            .init(id: "m1", name: "Nitroglycerin", schedule: "As needed for chest pain"),
        ])

        XCTAssertTrue(checklist.groups.isEmpty)
        XCTAssertEqual(checklist.asNeededNames, ["Nitroglycerin"])
        XCTAssertFalse(checklist.isEmpty)
    }

    func testItemsSortedByNameWithinSlot() {
        let checklist = DoseChecklist.build(medications: [
            .init(id: "m1", name: "Zoloft", schedule: "Daily"),
            .init(id: "m2", name: "Aspirin", schedule: "Daily"),
        ])

        XCTAssertEqual(checklist.groups[0].items.map(\.name), ["Aspirin", "Zoloft"])
    }

    func testNoMedicationsIsEmpty() {
        XCTAssertTrue(DoseChecklist.build(medications: []).isEmpty)
    }
}
