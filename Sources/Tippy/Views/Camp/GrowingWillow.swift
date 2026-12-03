import SwiftUI
import TippyRewards

extension GrowthStage {
    var name: String {
        switch self {
        case .seed: return "Seed"
        case .sprout: return "Sprout"
        case .sapling: return "Sapling"
        case .young: return "Young willow"
        case .full: return "Willow"
        }
    }

    /// How big it's drawn, as a share of the full willow's size.
    var sizeFactor: CGFloat {
        switch self {
        case .seed: return 0.4
        case .sprout: return 0.5
        case .sapling: return 0.66
        case .young: return 0.84
        case .full: return 1
        }
    }

    /// Drawn art for the stage, when spec 05 delivers it.
    var spritePath: String { "Camp/willow-\(String(describing: self))" }
}

/// A growing decoration at its stage: the stage's own art when spec 05
/// delivers it, or a little pixel plant drawn on a 32-pixel grid until then,
/// up to a full single willow tree.
struct GrowingPlant: View {
    let item: CatalogItem
    let stage: GrowthStage
    var animates = false
    /// Reaching for another willow (spec 10): a young or grown tree leans
    /// that way from its foot, pulsing slowly when motion is allowed.
    var lean: WillowLean?

    /// How far the crown leans, in the plant's 32 cells: 2, reaching to 3.
    private static let leanCells: CGFloat = 2

    var body: some View {
        if let lean, stage >= .young, animates {
            // A slow reach: further, then back, never quite upright.
            TimelineView(.periodic(from: .now, by: 0.9)) { timeline in
                let reaching = Int(timeline.date.timeIntervalSinceReferenceDate / 0.9).isMultiple(of: 2)
                drawing(tilt: CGFloat(lean.rawValue) * (Self.leanCells + (reaching ? 1 : 0)))
            }
        } else {
            drawing(tilt: lean.map { stage >= .young ? CGFloat($0.rawValue) * Self.leanCells : 0 } ?? 0)
        }
    }

    /// The plant, its rows above the soil shifted sideways by up to `tilt`
    /// cells at the crown: a pixel lean from the foot of the trunk.
    @ViewBuilder
    private func drawing(tilt: CGFloat) -> some View {
        if SpriteLibrary.image(stage.spritePath) != nil {
            // Drawn stage art (spec 05) doesn't lean yet.
            SpriteImage(path: stage.spritePath)
        } else {
            Canvas { context, size in
                let px = size.width / 32
                /// The soil mound's top row: nothing below it leans.
                let ground: CGFloat = 26
                func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color) {
                    guard tilt != 0 else {
                        context.fill(Path(CGRect(x: x * px, y: y * px, width: w * px, height: h * px)), with: .color(color))
                        return
                    }
                    for row in stride(from: y, to: y + h, by: 1) {
                        let shift = (tilt * max(ground - row, 0) / (ground - 3)).rounded()
                        context.fill(Path(CGRect(x: (x + shift) * px, y: row * px, width: w * px, height: px)), with: .color(color))
                    }
                }
                let leaf = Color(red: 0.47, green: 0.72, blue: 0.38)
                let leafDark = Color(red: 0.3, green: 0.52, blue: 0.27)
                let soil = Color(red: 0.42, green: 0.28, blue: 0.18)
                // A mound of soil under every stage.
                rect(9, 27, 14, 3, PixelPalette.plum)
                rect(10, 26, 12, 3, soil)
                rect(11, 26, 6, 1, Color(red: 0.55, green: 0.38, blue: 0.24))
                switch stage {
                case .seed:
                    rect(15, 23, 2, 3, leaf)
                    rect(17, 23, 2, 1, leaf)
                case .sprout:
                    rect(15, 18, 2, 8, leaf)
                    rect(11, 18, 4, 2, leaf)
                    rect(17, 16, 4, 2, leaf)
                    rect(11, 19, 3, 1, leafDark)
                case .sapling:
                    rect(15, 12, 2, 14, PixelPalette.wood)
                    rect(15, 12, 1, 14, PixelPalette.woodLight)
                    for (x, top, length) in [(9, 10, 8), (12, 8, 10), (19, 8, 10), (22, 10, 8)] as [(CGFloat, CGFloat, CGFloat)] {
                        rect(x, top, 2, length, leaf)
                        rect(x, top + length - 2, 2, 2, leafDark)
                    }
                    rect(10, 8, 12, 3, leaf)
                case .young:
                    rect(14, 9, 4, 17, PixelPalette.wood)
                    rect(14, 9, 1, 17, PixelPalette.woodLight)
                    rect(6, 4, 20, 7, leafDark)
                    rect(7, 3, 18, 6, leaf)
                    for x in stride(from: CGFloat(5), through: 25, by: 3) {
                        rect(x, 9, 2, 9 + (x.truncatingRemainder(dividingBy: 2)) * 3, leaf)
                        rect(x, 16, 2, 2, leafDark)
                    }
                case .full:
                    // A single willow: a trunk flared at the foot, a domed
                    // crown, and long strands hanging almost to the ground,
                    // longest in the middle.
                    rect(14, 11, 4, 15, PixelPalette.woodDark)
                    rect(14, 11, 2, 15, PixelPalette.wood)
                    rect(14, 11, 1, 15, PixelPalette.woodLight)
                    rect(12, 24, 8, 2, PixelPalette.woodDark)
                    rect(13, 24, 2, 1, PixelPalette.wood)
                    let crown: [(CGFloat, CGFloat, CGFloat)] = [(1, 10, 12), (2, 7, 18), (3, 5, 22), (4, 4, 24), (5, 3, 26), (6, 3, 26), (7, 3, 26), (8, 3, 26), (9, 4, 24), (10, 5, 22)]
                    for (index, row) in crown.enumerated() {
                        rect(row.1, row.0, row.2, 1, index >= crown.count - 2 ? leafDark : leaf)
                    }
                    let leafLight = Color(red: 0.6, green: 0.82, blue: 0.48)
                    rect(10, 2, 6, 1, leafLight)
                    rect(8, 3, 5, 1, leafLight)
                    rect(7, 4, 3, 1, leafLight)
                    rect(17, 5, 3, 1, leafDark)
                    rect(21, 7, 2, 1, leafDark)
                    rect(9, 7, 2, 1, leafDark)
                    for (index, x) in stride(from: CGFloat(3), through: 27, by: 2).enumerated() {
                        let edge = min(x - 3, 28 - x)
                        let length = max(6, (14 - edge * 0.45 + (index.isMultiple(of: 3) ? 3 : 0)).rounded(.down))
                        let top: CGFloat = x >= 4 && x <= 27 ? 9 : 8
                        let color = index.isMultiple(of: 2) ? leaf : leafDark
                        rect(x, top, 1, length, color)
                        rect(x, top + length - 1, 1, 1, index.isMultiple(of: 2) ? leafDark : PixelPalette.plum)
                    }
                    rect(12, 10, 1, 6, leafLight)
                    rect(19, 10, 1, 6, leafLight)
                }
            }
        }
    }
}

/// The watering can that floats over a thirsty plant: tap it to water.
struct WateringCanButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            PixelIcon.wateringCan
                .padding(3 * PixelGrid.uiPoint)
                .background(PixelPanel(style: .paper))
        }
        .buttonStyle(.plain)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
    }
}

/// Two grown willows' branches arched together (spec 10): a bridge of leaves
/// from one crown to the other, rising a little in the middle, with strands
/// hanging from it, on the same pixel scale as the trees. Drawn over the whole
/// camp square; the trees themselves stay as they are.
struct WillowArchCanopy: View {
    /// The two trees' centres and their drawn size, in the camp square's points.
    let left: CGPoint
    let right: CGPoint
    let treeSize: CGFloat
    /// How far the canvas reaches above the camp square, in points: the
    /// points above are measured from the square's top, not the canvas's.
    var headroom: CGFloat = 0

    /// The band above the camp square the arch may rise into, as a fraction
    /// of the square: 24 art pixels, a whole number of the willow's cells.
    static let headroomFraction: CGFloat = 24 / 128

    var body: some View {
        Canvas { context, _ in
            context.translateBy(x: 0, y: headroom)
            let px = treeSize / 32
            func cell(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color) {
                context.fill(Path(CGRect(x: (x / px).rounded(.down) * px, y: (y / px).rounded(.down) * px, width: w * px, height: h * px)), with: .color(color))
            }
            let leaf = Color(red: 0.47, green: 0.72, blue: 0.38)
            let leafDark = Color(red: 0.3, green: 0.52, blue: 0.27)
            let leafLight = Color(red: 0.6, green: 0.82, blue: 0.48)
            // From the top of one crown, on its inner side, to the other's,
            // rising over the gap between them.
            let start = CGPoint(x: left.x + treeSize * 0.22, y: left.y - treeSize * 0.36)
            let end = CGPoint(x: right.x - treeSize * 0.22, y: right.y - treeSize * 0.36)
            let span = max(end.x - start.x, px)
            let rise = max(span * 0.3, treeSize * 0.12)
            let steps = max(Int(span / px), 2)
            let points = (0...steps).map { index -> (index: Int, t: CGFloat, x: CGFloat, y: CGFloat) in
                let t = CGFloat(index) / CGFloat(steps)
                return (index, t, start.x + (end.x - start.x) * t, start.y + (end.y - start.y) * t - rise * 4 * t * (1 - t))
            }
            // The leafy bridge, thick where it grows from the crowns.
            for point in points {
                let thickness = 5 - (8 * point.t * (1 - point.t)).rounded()
                cell(point.x, point.y - px, 1, 1, leafLight)
                cell(point.x, point.y, 1, thickness, leaf)
                cell(point.x, point.y + thickness * px, 1, 1, leafDark)
            }
            // Strands hanging from it, longest in the middle.
            for point in points where point.index.isMultiple(of: 2) && point.t > 0.08 && point.t < 0.92 {
                let length = 4 + (7 * 4 * point.t * (1 - point.t)).rounded() + CGFloat(point.index % 3)
                let color = point.index.isMultiple(of: 4) ? leaf : leafDark
                cell(point.x, point.y + 3 * px, 1, length, color)
                cell(point.x, point.y + (3 + length) * px, 1, 1, color == leaf ? leafDark : PixelPalette.plum)
            }
        }
        .allowsHitTesting(false)
    }
}
