import Foundation

/// How a strand of lights shines (spec 02 addendum, light modes): whether
/// it's on, its colours and its effect. Saved per item with the camp.
public struct LightSettings: Hashable, Sendable {
    public enum Power: String, CaseIterable, Sendable {
        case on
        case off
        /// Lit only in the evening and at night.
        case atDusk
    }

    public enum Colors: String, CaseIterable, Sendable {
        case rainbow
        case warmWhite
        case coolWhite
        case holiday
        case pastel
        case ocean
    }

    public enum Effect: String, CaseIterable, Sendable {
        case steady
        case twinkle
        case flashing
        case chasing
        case glow
    }

    public var power: Power
    public var colors: Colors
    public var effect: Effect

    public init(power: Power = .on, colors: Colors = .rainbow, effect: Effect = .twinkle) {
        self.power = power
        self.colors = colors
        self.effect = effect
    }

    /// How new string lights shine: on, every colour, twinkling.
    public static let standard = LightSettings()

    /// Whether the bulbs are lit, given the time of day.
    public func isLit(atDusk dusk: Bool) -> Bool {
        switch power {
        case .on: return true
        case .off: return false
        case .atDusk: return dusk
        }
    }
}

extension LightSettings: Codable {
    enum CodingKeys: String, CodingKey {
        case power, colors, effect
    }

    /// Tolerant: a value this version doesn't know falls back to the default,
    /// so a file from a newer Tippy still loads.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            power: (try c.decodeIfPresent(String.self, forKey: .power)).flatMap(Power.init(rawValue:)) ?? .on,
            colors: (try c.decodeIfPresent(String.self, forKey: .colors)).flatMap(Colors.init(rawValue:)) ?? .rainbow,
            effect: (try c.decodeIfPresent(String.self, forKey: .effect)).flatMap(Effect.init(rawValue:)) ?? .twinkle
        )
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(power.rawValue, forKey: .power)
        try c.encode(colors.rawValue, forKey: .colors)
        try c.encode(effect.rawValue, forKey: .effect)
    }
}
