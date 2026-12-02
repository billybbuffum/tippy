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

    var body: some View {
        if SpriteLibrary.image(stage.spritePath) != nil {
            SpriteImage(path: stage.spritePath)
        } else {
            Canvas { context, size in
                let px = size.width / 32
                func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color) {
                    context.fill(Path(CGRect(x: x * px, y: y * px, width: w * px, height: h * px)), with: .color(color))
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
                    // A single willow: a sturdy trunk, a wide crown and long
                    // strands hanging almost to the ground.
                    rect(14, 8, 4, 18, PixelPalette.woodDark)
                    rect(14, 8, 2, 18, PixelPalette.wood)
                    rect(14, 8, 1, 18, PixelPalette.woodLight)
                    rect(3, 3, 26, 8, leafDark)
                    rect(5, 1, 22, 8, leaf)
                    rect(9, 1, 8, 2, Color(red: 0.6, green: 0.82, blue: 0.48))
                    for x in stride(from: CGFloat(3), through: 27, by: 2) {
                        let length: CGFloat = 12 + (x.truncatingRemainder(dividingBy: 4) == 3 ? 6 : 2)
                        rect(x, 9, 1, length, leaf)
                        rect(x, 9 + length - 2, 1, 2, leafDark)
                    }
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

    var body: some View {
        Canvas { context, _ in
            let px = treeSize / 32
            func cell(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color) {
                context.fill(Path(CGRect(x: (x / px).rounded(.down) * px, y: (y / px).rounded(.down) * px, width: w * px, height: h * px)), with: .color(color))
            }
            let leaf = Color(red: 0.47, green: 0.72, blue: 0.38)
            let leafDark = Color(red: 0.3, green: 0.52, blue: 0.27)
            let leafLight = Color(red: 0.6, green: 0.82, blue: 0.48)
            // From the inner edge of one crown to the other, a little above them.
            let start = CGPoint(x: left.x + treeSize * 0.25, y: left.y - treeSize * 0.4)
            let end = CGPoint(x: right.x - treeSize * 0.25, y: right.y - treeSize * 0.4)
            let span = max(end.x - start.x, px)
            let rise = min(span * 0.22, treeSize * 0.3)
            let steps = max(Int(span / px), 2)
            for index in 0...steps {
                let t = CGFloat(index) / CGFloat(steps)
                let x = start.x + (end.x - start.x) * t
                let y = start.y + (end.y - start.y) * t - rise * 4 * t * (1 - t)
                cell(x, y - 2 * px, 1, 2, leafLight)
                cell(x, y, 1, 3, leaf)
                cell(x, y + 3 * px, 1, 1, leafDark)
                // Strands hanging from the arch, longer towards the middle.
                if index.isMultiple(of: 2) {
                    let length = 3 + (6 * 4 * t * (1 - t)).rounded() + CGFloat(index % 3)
                    cell(x, y + 4 * px, 1, length, leaf)
                    cell(x, y + (3 + length) * px, 1, 1, leafDark)
                }
            }
        }
        .allowsHitTesting(false)
    }
}
