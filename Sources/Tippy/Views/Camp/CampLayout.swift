import SwiftUI
import TippyRewards

/// Where things sit in the camp scene, as fractions of its width (the scene is
/// square, origin top-left). The background art (spec 05) is painted to match,
/// so change these only together with it.
enum CampLayout {
    static let pondCenter = CGPoint(x: 0.50, y: 0.42)
    static let pondSize = CGSize(width: 0.62, height: 0.26)
    static let pet = CGPoint(x: 0.50, y: 0.70)
    /// With a companion out (spec 08), the lead steps a little left and the
    /// companion stands in front of it to the right, smaller, so the pair
    /// reads as two friends together rather than two pets side by side.
    static let petWithCompanion = CGPoint(x: 0.44, y: 0.68)
    static let companion = CGPoint(x: 0.70, y: 0.76)
    static let petSize: CGFloat = 0.34
    static let nest = CGPoint(x: 0.26, y: 0.74)
    static let nestSize: CGFloat = 0.20
    /// The outlined target for a spot in decorate mode.
    static let slotTargetSize: CGFloat = 0.17

    /// Where a placed decoration is drawn, as a fraction of the camp square:
    /// its point, or for a strand the button that stands for its route.
    static func point(for spot: CampSpot) -> CGPoint {
        switch spot {
        case .point(let point): return CGPoint(x: point.fractionX, y: point.fractionY)
        case .route(let id): return routeTarget(id)
        }
    }

    /// A route's decorate-mode button, clear of where things usually stand:
    /// above the pond for the pond route, at the top edge for the back one.
    static func routeTarget(_ routeID: String) -> CGPoint {
        routeID == "strand-back" ? CGPoint(x: 0.50, y: 0.05) : CGPoint(x: 0.50, y: 0.27)
    }

    /// How far below its point a growing plant is drawn, so every stage stands
    /// on the ground where the grown tree will (spec 10). A stage is drawn
    /// smaller around the same middle, which would lift its mound higher, off
    /// the bank and over the water; this sets it back down, and the plant
    /// grows upward from its spot. The placement rules check the grown tree's
    /// footprint, so they hold for every stage.
    static func groundShift(for stage: GrowthStage, treeSize: CGFloat) -> CGFloat {
        (1 - stage.sizeFactor) * treeSize * CGFloat(Footprint.willow.base) / CGFloat(Footprint.willow.size)
    }

    /// A decoration's drawn size; a willow is the one showpiece drawn larger.
    static func size(for itemID: String) -> CGFloat { CampCatalog.grows(itemID) ? 0.26 : 0.16 }

    /// How big things are drawn relative to the pond square.
    struct Scale: Equatable {
        var item: CGFloat
        var showpiece: CGFloat
        var pet: CGFloat
        var nest: CGFloat
        var slotTarget: CGFloat
        var companion: CGFloat

        func size(for itemID: String) -> CGFloat { CampCatalog.grows(itemID) ? showpiece : item }

        /// The camp as a framed window (before spec 06).
        static let framed = Scale(item: 0.16, showpiece: 0.26, pet: CampLayout.petSize, nest: CampLayout.nestSize, slotTarget: CampLayout.slotTargetSize, companion: 0.26)
        /// The camp as the full-screen world (spec 06): sprites on the world grid,
        /// decorations at their footprint's size (40 of the pond's 128 art
        /// pixels, a willow 48: the placement rules judge what's drawn), the
        /// pet at 64 and a companion at 48.
        static let immersive = Scale(
            item: CGFloat(Footprint.decoration.size) / CGFloat(CampGeometry.grid),
            showpiece: CGFloat(Footprint.willow.size) / CGFloat(CampGeometry.grid),
            pet: 64 / 128, nest: 40 / 128, slotTarget: 0.22, companion: 48 / 128
        )
    }

    /// The quiet loop a decoration plays when motion is allowed (Assets/Sprites/README.md).
    static func animation(for itemID: String) -> SpriteAnimation? {
        let strips = [
            "lantern": "lantern-glow", "sprout": "sprout-sway", "mushroom": "mushroom-bob",
            "watering-can": "watering-can-tilt", "seashell": "seashell-glint", "string-lights": "string-lights-twinkle",
            "firefly-jar": "firefly-jar-glow", "reed-cluster": "reed-cluster-sway", "lily-planter": "lily-planter-bob",
        ]
        guard let strip = strips[itemID] else { return nil }
        return SpriteAnimation(strip: strip, durations: [0.65, 0.14, 0.14, 0.17])
    }

    /// A route's name: "Across the pond", "Along the back".
    static func label(forRoute routeID: String) -> String {
        routeID == "strand-back" ? "Along the back" : "Across the pond"
    }

    /// How far forward a decoration is drawn: lower in the camp is nearer, so
    /// it's drawn in front (spec 09). The strand across the pond hangs above
    /// the water and its decorations but behind the pet; the back one behind
    /// everything.
    static func depth(for spot: CampSpot) -> CGFloat {
        switch spot {
        case .point(let point): return point.fractionY
        case .route(let id): return id == "strand-back" ? 0.0 : 0.6
        }
    }
}

/// A decoration's sprite, looping when allowed, or a simple placeholder when
/// its art isn't in the bundle.
struct DecorationSprite: View {
    let item: CatalogItem
    var animates = false

    var body: some View {
        if CampCatalog.grows(item.id) {
            // A willow's picture is the full-grown tree (spec 10).
            GrowingPlant(item: item, stage: .full)
        } else if animates, let animation = CampLayout.animation(for: item.id), !SpriteLibrary.frames(of: animation).isEmpty {
            AnimatedSprite(animation: animation)
        } else if SpriteLibrary.image(item.spritePath) != nil {
            SpriteImage(path: item.spritePath)
        } else {
            Image(systemName: item.kind.placeholderSymbol)
                .resizable()
                .scaledToFit()
                .padding(8)
                .foregroundStyle(.secondary)
        }
    }
}

extension SlotKind {
    var placeholderSymbol: String {
        switch self {
        case .ground: return "leaf.fill"
        case .water: return "drop.fill"
        case .light: return "lightbulb.fill"
        case .strand: return "sparkles"
        }
    }
}
