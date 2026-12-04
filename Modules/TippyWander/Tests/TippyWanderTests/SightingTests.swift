import XCTest
import TippyModeration
@testable import TippyWander

/// Sightings and the field journal (spec 13): something small hides beside
/// a quiet step once the pet has walked past it, and waits until she spots it.
final class SightingTests: XCTestCase {
    let today = LocalDate("2026-11-19")!

    var sprout: Pet {
        Pet(id: WanderState.starterEggID, speciesID: "pondling", name: "Sprout", hatchedOn: today.adding(days: -200))
    }

    /// A hatched Wander with `count` steps from long ago, caught up along `route`.
    func wander(steps count: Int, route: [RouteChoice] = [], spotted: [String: LocalDate] = [:]) -> WanderState {
        let old = (0..<count).map { offset -> StepAward in
            let day = today.adding(days: -150 + offset)
            return StepAward(key: StepKey(.checkIn, day), awardedOn: day)
        }
        var state = WanderState(steps: old, pets: [sprout], activePetID: sprout.id, route: route, spotted: spotted)
        _ = state.sync(journal: Journal(), today: today)
        return state
    }

    // MARK: Content

    func testSightingsSitOnQuietStepsTwoToAnArea() {
        let sightings = Trail.sightings
        XCTAssertEqual(sightings.count, 12)
        XCTAssertEqual(Set(sightings.map(\.id)).count, sightings.count, "IDs are unique")
        XCTAssertTrue(Set(sightings.map(\.id)).isDisjoint(with: Trail.allLandmarks.map(\.id)), "and never a landmark's")
        XCTAssertEqual(sightings.map(\.step), sightings.map(\.step).sorted(), "in step order")
        let landmarkSteps = Set(Trail.landmarks.map(\.step))
        let nearForks = Set(Trail.forks.flatMap { [$0.mainStep - 1, $0.mainStep, $0.mainStep + 1] })
        for sighting in sightings {
            XCTAssertFalse(landmarkSteps.contains(sighting.step), "\(sighting.id) is not on a landmark")
            XCTAssertFalse(nearForks.contains(sighting.step), "\(sighting.id) keeps clear of a fork")
            XCTAssertTrue((1..<Trail.length).contains(sighting.step), sighting.id)
            XCTAssertFalse(sighting.name.isEmpty, sighting.id)
            XCTAssertFalse(sighting.note.isEmpty, sighting.id)
        }
        for area in Trail.areas {
            XCTAssertEqual(sightings.filter { $0.area?.id == area.id }.count, 2, area.id)
        }
        XCTAssertEqual(Trail.sighting(id: "spot-reeds-duckling")?.area?.id, "reed-bed", "a step before an area's first landmark is in it")
    }

    /// Spec 11: nothing on the Wander is about drinking.
    func testNoSightingTalksAboutDrinks() {
        let words = ["drink", "beer", "wine", "sober", "alcohol", "cocktail"]
        for sighting in Trail.sightings {
            let text = (sighting.name + " " + sighting.note).lowercased()
            for word in words { XCTAssertFalse(text.contains(word), "\(sighting.id): \(word)") }
        }
    }

    // MARK: Hidden until spotted

    func testASightingHidesOnceThePetWalksPast() {
        XCTAssertEqual(wander(steps: 2).hiddenSightings, [])
        XCTAssertEqual(wander(steps: 3).hiddenSightings.map(\.id), ["spot-shore-frog"])
        XCTAssertEqual(wander(steps: 9).hiddenSightings.map(\.id),
                       ["spot-shore-frog", "spot-shore-snail", "spot-reeds-duckling", "spot-reeds-wren"])
        XCTAssertEqual(wander(steps: 9).fieldJournal, [])
    }

    func testSpottingAddsToTheFieldJournalOnce() throws {
        var state = wander(steps: 9)
        try state.spot("spot-reeds-wren", today: today)
        XCTAssertEqual(state.fieldJournal.map(\.id), ["spot-reeds-wren"])
        XCTAssertEqual(state.spotted["spot-reeds-wren"], today)
        XCTAssertFalse(state.hiddenSightings.contains { $0.id == "spot-reeds-wren" })

        // Again, on a later day: still the first day she spotted it.
        try state.spot("spot-reeds-wren", today: today.adding(days: 3))
        XCTAssertEqual(state.spotted["spot-reeds-wren"], today)

        try state.spot("spot-shore-frog", today: today)
        XCTAssertEqual(state.fieldJournal.map(\.id), ["spot-shore-frog", "spot-reeds-wren"], "in trail order")
    }

    func testOnlyWhatThePetHasPassedCanBeSpotted() {
        var state = wander(steps: 9)
        XCTAssertThrowsError(try state.spot("spot-willow-ladybird", today: today)) { error in
            XCTAssertEqual(error as? WanderState.Problem, .sightingNotReached)
        }
        XCTAssertThrowsError(try state.spot("spot-unicorn", today: today)) { error in
            XCTAssertEqual(error as? WanderState.Problem, .unknownSighting)
        }
        XCTAssertEqual(state.fieldJournal, [])
    }

    /// Steps along a side path don't move the main trail on, so they reveal nothing.
    func testSidePathStepsDoNotRevealMainTrailSightings() throws {
        var state = wander(steps: 13)
        _ = try state.choose(at: "reeds-inlet", explore: true, today: today)
        XCTAssertNotNil(state.walk.excursion)
        XCTAssertEqual(state.hiddenSightings.map(\.id),
                       ["spot-shore-frog", "spot-shore-snail", "spot-reeds-duckling", "spot-reeds-wren"])
    }

    /// Spotting never touches the walk, the finds or the nest.
    func testSpottingChangesNothingElse() throws {
        var state = wander(steps: 9)
        let before = state
        try state.spot("spot-shore-snail", today: today)
        XCTAssertEqual(state.walk, before.walk)
        XCTAssertEqual(state.found, before.found)
        XCTAssertEqual(state.eggs, before.eggs)
        XCTAssertTrue(state.sync(journal: Journal(), today: today).isEmpty)
    }

    // MARK: Saving

    func testSpottedIsSavedAndUnknownIDsAreDropped() throws {
        var state = wander(steps: 9, spotted: ["spot-gone": today])
        XCTAssertEqual(state.spotted, [:], "an ID no longer on the trail is dropped")
        try state.spot("spot-shore-frog", today: today)
        let data = try WanderCodec.encode(state)
        XCTAssertTrue(String(decoding: data, as: UTF8.self).contains("\"spot-shore-frog\" : \"2026-11-19\""))
        XCTAssertEqual(try WanderCodec.decode(data), state)
    }

    func testAFileFromBeforeSightingsHasAnEmptyFieldJournal() throws {
        let json = """
        {
          "version": 2,
          "steps": [
            { "key": "checkIn:2026-11-17", "awardedOn": "2026-11-17" },
            { "key": "checkIn:2026-11-18", "awardedOn": "2026-11-18" },
            { "key": "checkIn:2026-11-19", "awardedOn": "2026-11-19" }
          ],
          "found": {},
          "route": []
        }
        """
        let state = try WanderCodec.decode(Data(json.utf8))
        XCTAssertEqual(state.spotted, [:])
        XCTAssertEqual(state.hiddenSightings.map(\.id), ["spot-shore-frog"], "what she passed waits to be spotted")
    }
}
