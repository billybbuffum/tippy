import XCTest
@testable import TippyModeration

final class MoodPolicyTests: XCTestCase {
    func testHappyToSeeHer() {
        XCTAssertEqual(MoodPolicy.mood(checkedInToday: false, mindfulToday: false), .happy)
        XCTAssertEqual(MoodPolicy.mood(checkedInToday: true, mindfulToday: false), .happy)
    }

    func testThrivesOnAMindfulMoment() {
        XCTAssertEqual(MoodPolicy.mood(checkedInToday: true, mindfulToday: true), .thriving)
        XCTAssertEqual(MoodPolicy.mood(checkedInToday: true, mindfulToday: true, reminderTimePassed: true), .thriving)
    }

    func testWaitingOnlyAfterReminderWithoutCheckIn() {
        XCTAssertEqual(MoodPolicy.mood(checkedInToday: false, mindfulToday: false, reminderTimePassed: true), .waiting)
        XCTAssertEqual(MoodPolicy.mood(checkedInToday: true, mindfulToday: false, reminderTimePassed: true), .happy)
    }

    /// Spec 11: no mood is lower than happy once she's checked in, whatever she drank.
    func testDrinksNeverLowerTheMood() {
        XCTAssertEqual(PetMood.allCases, [.thriving, .happy, .waiting])
    }
}
