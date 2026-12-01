import SwiftUI
import TippyRewards

/// What she tapped in decorate mode (spec 09): a decoration, a route for a
/// strand of lights, or a bare patch of ground.
enum CampTarget: Identifiable, Hashable {
    case item(String)
    case route(String)
    case ground(CampPoint)

    var id: String {
        switch self {
        case .item(let id): return "item-\(id)"
        case .route(let id): return "route-\(id)"
        case .ground(let point): return "ground-\(point.x)-\(point.y)"
        }
    }
}

/// The options for what she tapped: a decoration can be moved (tap where it
/// should go next) or put away; a route or a patch of ground lists what from
/// storage fits there. Nothing here costs coins.
struct SlotSheet: View {
    let target: CampTarget
    /// She chose to move this item: the caller waits for where it goes.
    let move: (String) -> Void
    /// She wants the shop (opened by the caller once this sheet is gone).
    let wantsShop: () -> Void

    @Environment(RewardsModel.self) private var rewards
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let u = PixelGrid.uiPoint
        ParchmentSheet(title: title, identifier: "slot-sheet") {
            Button("Close") { dismiss() }
                .buttonStyle(.pixel(.paper, size: 10, fill: false))
                .accessibilityIdentifier("slot-close-button")
        } trailing: {
            EmptyView()
        } content: {
            ScrollView {
                VStack(alignment: .leading, spacing: 6 * u) {
                    if let current {
                        PixelSection(title: "Here now") {
                            itemRow(current)
                            HStack(spacing: 3 * u) {
                                Button("Move it") {
                                    move(current.id)
                                    dismiss()
                                }
                                .buttonStyle(.pixel(.teal, size: 10))
                                .accessibilityLabel("Move it somewhere else")
                                .accessibilityIdentifier("move-item-button")
                                Button("Put away") {
                                    rewards.store(current.id)
                                    dismiss()
                                }
                                .buttonStyle(.pixel(.wood, size: 10))
                                .accessibilityIdentifier("store-item-button")
                            }
                            if current.kind != .strand {
                                Text("You can also drag it anywhere in the camp.")
                                    .pixelFont(.body, 9)
                                    .foregroundStyle(PixelPalette.plum.opacity(0.75))
                            }
                        }
                        if current.kind == .strand {
                            LightSettingsControls(itemID: current.id, isDusk: true)
                        }
                    }
                    if offersPlacing && (current == nil || !options.isEmpty) {
                        PixelSection(title: current == nil ? "Place here" : "Swap with") {
                            if options.isEmpty {
                                Text(rewards.campIsFull && current == nil
                                     ? "Twelve decorations are out already. Put one away to make room."
                                     : "Nothing in storage fits here yet.")
                                    .pixelFont(.body, 10)
                                Button("Visit the shop") {
                                    wantsShop()
                                    dismiss()
                                }
                                .buttonStyle(.pixel(.teal, size: 10, fill: false))
                                .accessibilityIdentifier("slot-shop-button")
                            }
                            ForEach(options) { item in
                                Button {
                                    if place(item) { dismiss() }
                                } label: {
                                    itemRow(item)
                                }
                                .buttonStyle(.pixel(.parchment, size: 11))
                                .accessibilityLabel(item.name)
                                .accessibilityIdentifier("place-\(item.id)-button")
                            }
                        }
                    }
                }
                .padding(.horizontal, 6 * u)
                .padding(.bottom, 8 * u)
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var title: String {
        switch target {
        case .item(let id): return CampCatalog.item(id)?.name ?? "Decoration"
        case .route(let id): return CampLayout.label(forRoute: id)
        case .ground: return "This spot"
        }
    }

    /// The decoration already there: the one tapped, or the strand on the route.
    private var current: CatalogItem? {
        switch target {
        case .item(let id): return rewards.spot(of: id) == nil ? nil : CampCatalog.item(id)
        case .route(let id): return rewards.item(onRoute: id)
        case .ground: return nil
        }
    }

    /// A decoration's own sheet is for moving or putting it away; a route and
    /// the ground list what could go there.
    private var offersPlacing: Bool {
        if case .item = target { return false }
        return true
    }

    /// Stored items that may stand here: strands on a route; on the ground,
    /// the kinds allowed at or just by that point (in the pond, water things).
    private var options: [CatalogItem] {
        switch target {
        case .item: return []
        case .route: return rewards.storedItems(fitting: .strand)
        case .ground(let point):
            guard !rewards.campIsFull else { return [] }
            // What fits within a short nudge of the tap (placing nudges it the rest).
            return rewards.storedItems().filter { item in
                guard item.kind != .strand, let nearest = CampGeometry.nearestAllowed(item.kind, to: point) else { return false }
                return abs(nearest.x - point.x) + abs(nearest.y - point.y) <= 16
            }
        }
    }

    private func place(_ item: CatalogItem) -> Bool {
        switch target {
        case .item: return false
        case .route(let id): return rewards.place(item.id, at: .route(id))
        case .ground(let point): return rewards.place(item.id, at: .point(point))
        }
    }

    private func itemRow(_ item: CatalogItem) -> some View {
        HStack(spacing: 3 * PixelGrid.uiPoint) {
            DecorationSprite(item: item)
                .frame(width: 36, height: 36)
                .accessibilityHidden(true)
            Text(item.name)
                .pixelFont(.body, 11)
            Spacer(minLength: 0)
        }
    }
}
