import XCTest
import TippyModeration
@testable import TippyWander

/// A second pet out in the camp beside the lead (spec 08).
final class CompanionTests: XCTestCase {
    let day = LocalDate("2026-11-19")!

    func twoPets(companion: String? = nil) -> WanderState {
        let sprout = Pet(id: WanderState.starterEggID, speciesID: "pondling", name: "Sprout", hatchedOn: day)
        let dot = Pet(id: "reeds-egg-moth", speciesID: "moth", name: "Dot", hatchedOn: day)
        return WanderState(pets: [sprout, dot], activePetID: sprout.id, companionPetID: companion)
    }

    func testBringingAPetAlongAndSendingItHome() throws {
        var state = twoPets()
        XCTAssertNil(state.companion)
        try state.setCompanion(petID: "reeds-egg-moth")
        XCTAssertEqual(state.companion?.name, "Dot")
        XCTAssertEqual(state.activePet?.name, "Sprout", "the lead stays")
        try state.setCompanion(petID: nil)
        XCTAssertNil(state.companionPetID)
    }

    func testTheLeadCantAlsoBeItsCompanion() {
        var state = twoPets()
        XCTAssertThrowsError(try state.setCompanion(petID: WanderState.starterEggID)) {
            XCTAssertEqual($0 as? WanderState.Problem, .alreadyLead)
        }
        XCTAssertThrowsError(try state.setCompanion(petID: "nobody")) {
            XCTAssertEqual($0 as? WanderState.Problem, .unknownPet)
        }
    }

    func testChoosingTheCompanionAsLeadSwapsThem() throws {
        var state = twoPets(companion: "reeds-egg-moth")
        try state.setActive(petID: "reeds-egg-moth")
        XCTAssertEqual(state.activePetID, "reeds-egg-moth")
        XCTAssertEqual(state.companionPetID, WanderState.starterEggID, "both stay out")
    }

    func testAnInvalidCompanionIsDroppedWhenLoading() {
        XCTAssertNil(twoPets(companion: WanderState.starterEggID).companionPetID, "not the lead")
        XCTAssertNil(twoPets(companion: "nobody").companionPetID, "not a pet")
        XCTAssertEqual(twoPets(companion: "reeds-egg-moth").companionPetID, "reeds-egg-moth")
    }

    func testTheCompanionIsSaved() throws {
        let state = twoPets(companion: "reeds-egg-moth")
        let decoded = try WanderCodec.decode(WanderCodec.encode(state))
        XCTAssertEqual(decoded.companionPetID, "reeds-egg-moth")
        XCTAssertEqual(decoded, state)
        // Files saved before companions decode with none.
        XCTAssertNil(try WanderCodec.decode(WanderCodec.encode(twoPets())).companionPetID)
    }
}
