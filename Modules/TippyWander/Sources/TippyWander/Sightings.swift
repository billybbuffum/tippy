import Foundation
import TippyModeration

/// Something small half hidden beside a quiet stretch of the main trail
/// (spec 13): a frog in the shallows, a wren in the reeds. Once the pet has
/// walked past its step it waits there, peeking out, until she spots it; then
/// it joins her field journal. Nothing is missed: a sighting passed long ago
/// is still there to spot.
public struct Sighting: Identifiable, Hashable, Sendable {
    /// Stable, never renamed or reused; distinct from every landmark ID.
    public let id: String
    /// "A frog in the shallows".
    public let name: String
    /// One line for the field journal, about the creature and its place.
    public let note: String
    /// The quiet main-trail step it hides beside: no landmark or fork there,
    /// nor on the steps either side of a fork.
    public let step: Int

    /// The area it's in: the area of the next landmark at or after its step.
    public var area: Area? {
        Trail.landmarks.first { $0.step >= step }.flatMap { Trail.area(of: $0.id) }
    }
}

extension Trail {
    /// Two in each area, on the quieter steps between landmarks, in step order.
    public static let sightings: [Sighting] = [
        Sighting(id: "spot-shore-frog", name: "A frog in the shallows",
                 note: "Only its eyes showed above the water. It blinked slowly, then sank with a plop.", step: 3),
        Sighting(id: "spot-shore-snail", name: "A snail on a wet stone",
                 note: "It was taking the long way round, and seemed in no hurry at all.", step: 5),
        Sighting(id: "spot-reeds-duckling", name: "A duckling in the reeds",
                 note: "It peeped once, paddled in a circle and went back to its family.", step: 7),
        Sighting(id: "spot-reeds-wren", name: "A wren on a reed stem",
                 note: "So small, and so loud. The reed bent under it as it sang.", step: 9),
        Sighting(id: "spot-willow-ladybird", name: "A ladybird on a willow leaf",
                 note: "Seven spots. It walked to the leaf's tip, opened its wings and was gone.", step: 15),
        Sighting(id: "spot-willow-squirrel", name: "A squirrel with an acorn",
                 note: "It turned the acorn round and round, then buried it somewhere it will forget.", step: 23),
        Sighting(id: "spot-woods-beetle", name: "A beetle on the bark",
                 note: "Its shell shone green, then blue, then green again as it climbed.", step: 27),
        Sighting(id: "spot-woods-mouse", name: "A wood mouse under a fern",
                 note: "Its whiskers twitched hello, and it decided to stay a while.", step: 37),
        Sighting(id: "spot-glade-rabbit", name: "A rabbit in the clover",
                 note: "It sat up very tall to look around, then went back to its lunch.", step: 43),
        Sighting(id: "spot-glade-butterfly", name: "A butterfly on a toadstool",
                 note: "It opened and closed its wings, slowly, as if breathing.", step: 47),
        Sighting(id: "spot-meadow-bee", name: "A bee in the clover",
                 note: "Busy and humming, its legs heavy with pollen.", step: 55),
        Sighting(id: "spot-meadow-lark", name: "A lark in the long grass",
                 note: "It rose straight up, singing the whole way, until it was a dot in the sky.", step: 58),
    ]

    public static func sighting(id: String) -> Sighting? {
        sightings.first { $0.id == id }
    }
}
