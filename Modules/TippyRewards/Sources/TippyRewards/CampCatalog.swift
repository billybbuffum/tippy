import Foundation

/// What kind of spot a decoration sits in.
public enum SlotKind: String, Codable, CaseIterable, Sendable {
    case ground
    case water
    case light
    /// A route for a strand of lights, strung between two posts (across the
    /// pond, along the back): the string lights hang here, not in a corner.
    case strand
}

/// A strand route in the camp (spec 09: other decorations are placed freely).
/// IDs are stable: saved placements refer to them.
public struct CampSlot: Identifiable, Hashable, Sendable {
    public let id: String
    public let kind: SlotKind

    public init(id: String, kind: SlotKind) {
        self.id = id
        self.kind = kind
    }
}

/// A decoration: bought in the shop, or found on the Wander. IDs are stable:
/// purchases, grants and placements refer to them. Never rename or reuse one.
public struct CatalogItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    /// Coins in the shop; 0 for items that are only ever found.
    public let price: Int
    public let kind: SlotKind
    /// Relative to the sprite folder, without extension: "Camp/lantern".
    public let spritePath: String
    /// False for items only found on the Wander.
    public let inShop: Bool

    public init(id: String, name: String, price: Int, kind: SlotKind, spritePath: String, inShop: Bool) {
        self.id = id
        self.name = name
        self.price = price
        self.kind = kind
        self.spritePath = spritePath
        self.inShop = inShop
    }
}

/// The bundled camp content: its spots and every decoration, in shop order
/// (cheapest first). Three starters cost 10–12 so the first check-ins buy a
/// real choice; the middle band is 25–60; showpieces 90–150.
public enum CampCatalog {
    /// The strand routes string lights hang on. Everything else is placed
    /// freely (spec 09, `CampGeometry`).
    public static let routes: [CampSlot] = [
        CampSlot(id: "strand-pond", kind: .strand),
        CampSlot(id: "strand-back", kind: .strand),
    ]

    public static let items: [CatalogItem] = [
        item("lantern", "Paper lantern", 10, .light),
        item("sprout", "Little sprout", 12, .ground),
        item("seashell", "Seashell", 12, .ground),
        item("mushroom", "Spotted mushroom", 25, .ground),
        item("watering-can", "Watering can", 30, .ground),
        item("lily-planter", "Lily pad planter", 35, .water),
        item("flower-pot", "Flower pot", 40, .ground),
        item("stepping-stones", "Stepping stones", 45, .ground),
        item("reed-cluster", "Reed cluster", 50, .water),
        item("bench", "Log bench", 60, .ground),
        item("string-lights", "String lights", 90, .strand),
        // Willows: bought as seeds and grown with daily water; up to three, and
        // two grown side by side arch together (spec 10). The first keeps the
        // old arch's ID, so earlier purchases stay valid.
        item("willow-arch", "Willow", 150, .ground),
        item("willow-2", "Willow", 150, .ground),
        item("willow-3", "Willow", 150, .ground),
        item("firefly-jar", "Firefly jar", 0, .light, inShop: false),
        // Side-path finds on the Wander (spec 07), never sold.
        item("pebble-cairn", "Pebble cairn", 0, .ground, inShop: false),
        item("lily-bloom", "Lily in bloom", 0, .water, inShop: false),
        item("glow-mushrooms", "Glowing mushrooms", 0, .light, inShop: false),
        item("toadstool-seat", "Toadstool seat", 0, .ground, inShop: false),
    ]

    public static func item(_ id: String) -> CatalogItem? { items.first { $0.id == id } }

    public static func route(_ id: String) -> CampSlot? { routes.first { $0.id == id } }

    public static var shopItems: [CatalogItem] { items.filter(\.inShop) }

    /// Items sold as copies of one thing (the willows), in buying order. The
    /// ledger keeps one of each ID, so a second willow is simply the next ID.
    public static let groups: [[String]] = [["willow-arch", "willow-2", "willow-3"]]

    /// The group an item belongs to, or just the item.
    public static func group(of itemID: String) -> [String] {
        groups.first { $0.contains(itemID) } ?? [itemID]
    }

    /// One shop card per thing for sale: a group shows as its first item.
    public static var shopCards: [CatalogItem] {
        shopItems.filter { group(of: $0.id).first == $0.id }
    }

    private static func item(_ id: String, _ name: String, _ price: Int, _ kind: SlotKind, inShop: Bool = true) -> CatalogItem {
        CatalogItem(id: id, name: name, price: price, kind: kind, spritePath: "Camp/\(id)", inShop: inShop)
    }
}

/// One shop purchase, kept as history.
public struct Purchase: Hashable, Codable, Sendable {
    public let itemID: String
    public let price: Int
    public let at: Date

    public init(itemID: String, price: Int, at: Date) {
        self.itemID = itemID
        self.price = price
        self.at = at
    }
}
