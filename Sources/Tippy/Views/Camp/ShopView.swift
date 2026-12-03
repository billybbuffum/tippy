import SwiftUI
import TippyRewards

/// The shop: every decoration for sale, cheapest first, with what she can
/// afford. Buying asks once, then offers to place the new item right away.
struct ShopView: View {
    /// Called with an item's ID when she chooses "Place it now".
    let placeNow: (String) -> Void

    @Environment(RewardsModel.self) private var rewards
    @Environment(\.dismiss) private var dismiss
    @State private var confirming: CatalogItem?
    @State private var justBought: CatalogItem?

    var body: some View {
        let u = PixelGrid.uiPoint
        ParchmentSheet(title: "Shop", identifier: "shop-sheet") {
            HStack(spacing: 2 * u) {
                PixelIcon.coin
                Text(rewards.balance.coinsText)
                    .pixelFont(.body, 11)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityIdentifier("shop-balance-label")
            }
        } trailing: {
            Button("Done") { dismiss() }
                .buttonStyle(.pixel(.teal, size: 10, fill: false))
                .accessibilityIdentifier("shop-done-button")
        } content: {
            ScrollView {
                VStack(alignment: .leading, spacing: 5 * u) {
                    if let item = justBought {
                        bought(item)
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 4 * u)], spacing: 4 * u) {
                        ForEach(CampCatalog.shopCards) { item in
                            // A card selling copies (the willows) buys the next one.
                            ShopItemCard(item: item) { confirming = rewards.nextToBuy(inGroupOf: item) ?? item }
                        }
                    }
                }
                .padding(.horizontal, 6 * u)
                .padding(.bottom, 8 * u)
            }
            .overlay {
                if let item = confirming {
                    confirm(item)
                }
            }
        }
    }

    /// "Buy this decoration?", asked once on a pixel card over the shop.
    private func confirm(_ item: CatalogItem) -> some View {
        let u = PixelGrid.uiPoint
        return ZStack {
            PixelPalette.plum.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture { confirming = nil }
                .accessibilityHidden(true)
            VStack(spacing: 4 * u) {
                DecorationSprite(item: item)
                    .frame(width: 64, height: 64)
                    .accessibilityHidden(true)
                Text("Buy this decoration?")
                    .pixelFont(.body, 13)
                    .accessibilityAddTraits(.isHeader)
                Text("\(item.name) for \(item.price.coinsText).")
                    .pixelFont(.body, 10)
                HStack(spacing: 3 * u) {
                    Button("Cancel") { confirming = nil }
                        .buttonStyle(.pixel(.paper, size: 10))
                        .accessibilityIdentifier("cancel-buy-button")
                    Button("Buy it") {
                        confirming = nil
                        if rewards.buy(item.id) {
                            withAnimation(.spring(duration: 0.4)) { justBought = item }
                        }
                    }
                    .buttonStyle(.pixel(.teal, size: 10))
                    .accessibilityIdentifier("confirm-buy-button")
                }
            }
            .foregroundStyle(PixelPalette.plum)
            .frame(maxWidth: 280)
            .pixelPanel(.parchment)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityIdentifier("confirm-buy-dialog")
        }
    }

    /// The little celebration after a purchase, with the shortcut to place it.
    private func bought(_ item: CatalogItem) -> some View {
        let u = PixelGrid.uiPoint
        return HStack(spacing: 4 * u) {
            DecorationSprite(item: item)
                .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 3 * u) {
                // "The string lights are yours!", "The lantern is yours!"
                Text("The \(item.name.lowercased()) \(item.name.hasSuffix("s") ? "are" : "is") yours!")
                    .pixelFont(.body, 12)
                    .accessibilityIdentifier("bought-label")
                Button("Place it now") {
                    placeNow(item.id)
                    dismiss()
                }
                .buttonStyle(.pixel(.teal, size: 10, fill: false))
                .accessibilityIdentifier("place-now-button")
            }
            Spacer(minLength: 0)
        }
        .pixelPanel(.chosen)
    }
}

/// One item in the shop grid: its sprite, name, price and what she can do.
struct ShopItemCard: View {
    let item: CatalogItem
    let buy: () -> Void
    @Environment(RewardsModel.self) private var rewards

    var body: some View {
        let u = PixelGrid.uiPoint
        VStack(spacing: 3 * u) {
            DecorationSprite(item: item)
                .frame(width: 72, height: 72)
                .accessibilityHidden(true)
            Text(item.name)
                .pixelFont(.body, 11)
                .multilineTextAlignment(.center)
                .lineLimit(2, reservesSpace: true)
            if CampCatalog.grows(item.id) {
                // It starts as a seed. What two grown willows do is hers to
                // discover, never told (spec 10).
                Text("Grows from a seed with daily water.")
                    .pixelFont(.body, 8)
                    .foregroundStyle(PixelPalette.leafDark)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("shop-grows-\(item.id)-label")
            }
            HStack(spacing: 2 * u) {
                PixelIcon.coin
                Text("\(item.price)")
                    .pixelFont(.body, 10)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(item.price.coinsText)
            if copies > 1 {
                Text("You have \(ownedCopies) of \(copies)")
                    .pixelFont(.body, 8)
                    .foregroundStyle(PixelPalette.plum.opacity(0.75))
                    .accessibilityIdentifier("shop-owned-\(item.id)-label")
            }
            Button(buttonTitle, action: buy)
                .buttonStyle(.pixel(owned ? .paper : .teal, size: 10))
                .disabled(owned || !affordable)
                .accessibilityIdentifier("buy-\(item.id)-button")
        }
        .frame(maxWidth: .infinity)
        .pixelPanel(.paper)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("shop-item-\(item.id)")
    }

    /// How many copies the card sells (three willows), and how many she has.
    private var copies: Int { CampCatalog.group(of: item.id).count }
    private var ownedCopies: Int { rewards.ownedCount(inGroupOf: item) }
    /// Owned means she has every copy.
    private var owned: Bool { rewards.nextToBuy(inGroupOf: item) == nil }
    private var affordable: Bool { rewards.canAfford(item) }

    private var buttonTitle: String {
        if owned { return copies > 1 ? "All \(copies) owned" : "Owned" }
        if !affordable { return "Not enough coins" }
        return ownedCopies > 0 ? "Buy another" : "Buy"
    }
}
