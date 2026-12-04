import SwiftUI
import TippyWander

/// A sighting beside the trail on the map (spec 13). Until she spots it, only
/// the top of the creature peeks out of a tuft of grass, which rustles now and
/// then when motion is allowed; nothing says what to do. A tap spots it: the
/// grass parts and the creature stays out in the open from then on. Tapping a
/// spotted one shows its card again.
struct SightingSpot: View {
    let sighting: Sighting
    let spotted: Bool
    let rustles: Bool
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            ZStack(alignment: .bottom) {
                SightingSprite(sighting: sighting)
                    .frame(width: 30, height: 30)
                    .offset(y: spotted ? -4 : 0)
                if !spotted {
                    tuft
                        .transition(.asymmetric(insertion: .identity, removal: .scale(scale: 0.4, anchor: .bottom).combined(with: .opacity)))
                }
            }
            .frame(width: 44, height: 44, alignment: .bottom)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spotted ? sighting.name : "Something rustling in the grass")
        .accessibilityValue(spotted ? "spotted" : "hidden")
        .accessibilityIdentifier("sighting-\(sighting.id)")
    }

    @ViewBuilder
    private var tuft: some View {
        let grass = PixelBitmap(rows: SightingArt.tuft).frame(width: 40, height: 20)
        if rustles {
            grass.phaseAnimator(Rustle.allCases) { content, phase in
                content.rotationEffect(.degrees(phase.angle), anchor: .bottom)
            } animation: { phase in
                phase == .still ? .easeInOut(duration: 2.4) : .easeInOut(duration: 0.12)
            }
        } else {
            grass
        }
    }

    /// A quick shiver of the grass, then a long stillness.
    private enum Rustle: CaseIterable {
        case still, left, right, settle

        var angle: Double {
            switch self {
            case .still, .settle: return 0
            case .left: return -6
            case .right: return 5
            }
        }
    }
}

/// What she spotted, the first time and whenever she taps it again: the
/// creature, its name and its line from the field journal.
struct SightingCard: View {
    let sighting: Sighting
    /// Just spotted (rather than looked at again).
    let isNew: Bool
    let dismiss: () -> Void

    var body: some View {
        let u = PixelGrid.uiPoint
        HStack(alignment: .top, spacing: 12) {
            SightingSprite(sighting: sighting)
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2 * u) {
                if isNew {
                    Text("SPOTTED!")
                        .pixelFont(.labelBold, 7)
                        .foregroundStyle(PixelPalette.tealDark)
                }
                Text(sighting.name)
                    .pixelFont(.body, 11)
                    .accessibilityIdentifier("sighting-card-label")
                Text(sighting.note)
                    .pixelFont(.body, 9)
                    .fixedSize(horizontal: false, vertical: true)
                if isNew {
                    Text("Added to your field journal")
                        .pixelFont(.body, 8)
                        .foregroundStyle(PixelPalette.plum.opacity(0.7))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: dismiss) {
                PixelIcon.close
            }
            .buttonStyle(.pixel(.parchment, fill: false))
            .accessibilityLabel("Dismiss")
            .accessibilityIdentifier("sighting-card-dismiss-button")
        }
        .foregroundStyle(PixelPalette.plum)
        .pixelPanel(.parchment)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("sighting-card")
    }
}
