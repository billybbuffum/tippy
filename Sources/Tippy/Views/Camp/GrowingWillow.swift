import SwiftUI
import TippyRewards

extension GrowthStage {
    var name: String {
        switch self {
        case .seed: return "Seed"
        case .sprout: return "Sprout"
        case .sapling: return "Sapling"
        case .young: return "Young willow"
        case .full: return "Willow arch"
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

/// A growing decoration at its stage: the full willow arch's sprite once
/// grown; before that the stage's own art, or a little pixel plant drawn on
/// a 32-pixel grid until the art lands.
struct GrowingPlant: View {
    let item: CatalogItem
    let stage: GrowthStage
    var animates = false

    var body: some View {
        if stage == .full {
            DecorationSprite(item: item, animates: animates)
        } else if SpriteLibrary.image(stage.spritePath) != nil {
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
                    break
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
