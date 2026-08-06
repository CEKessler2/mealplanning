import Foundation

/// What a unit measures. Two quantities can only be summed if they share a
/// dimension *and* that dimension is convertible (volume or mass).
public enum UnitDimension: String, Sendable, Codable, Hashable {
    /// Convertible against a millilitre base.
    case volume
    /// Convertible against a gram base.
    case mass
    /// Discrete things — "3 cloves", "2 cans". Only merges with the identical unit.
    case count
    /// "a pinch", "to taste". Never merges numerically; collapses to a note.
    case imprecise
}

public enum MeasurementUnit: String, Sendable, Codable, Hashable, CaseIterable {
    // Volume
    case teaspoon, tablespoon, fluidOunce, cup, pint, quart, gallon
    case millilitre, litre

    // Mass
    case ounce, pound, gram, kilogram

    // Count — discrete purchasable or countable things
    case piece, clove, head, bunch, sprig, stalk, slice, can, package, jar, bottle, loaf, ear

    // Imprecise
    case pinch, dash, splash, handful, toTaste

    public var dimension: UnitDimension {
        switch self {
        case .teaspoon, .tablespoon, .fluidOunce, .cup, .pint, .quart, .gallon, .millilitre, .litre:
            return .volume
        case .ounce, .pound, .gram, .kilogram:
            return .mass
        case .piece, .clove, .head, .bunch, .sprig, .stalk, .slice, .can, .package, .jar, .bottle,
            .loaf, .ear:
            return .count
        case .pinch, .dash, .splash, .handful, .toTaste:
            return .imprecise
        }
    }

    /// Multiplier onto the dimension's base unit: millilitres for volume, grams
    /// for mass. `nil` for count and imprecise units, which have no common base.
    public var baseFactor: Double? {
        switch self {
        // Volume, in millilitres. These are the exact US customary values, and
        // they're exact on purpose: 3 tsp must equal 1 tbsp to the last bit, or
        // merged quantities come back as 1.0000000676 tbsp.
        case .teaspoon: return 4.928_921_593_75
        case .tablespoon: return 14.786_764_781_25
        case .fluidOunce: return 29.573_529_562_5
        case .cup: return 236.588_236_5
        case .pint: return 473.176_473
        case .quart: return 946.352_946
        case .gallon: return 3785.411_784
        case .millilitre: return 1
        case .litre: return 1000

        // Mass, in grams
        case .ounce: return 28.349_523_125
        case .pound: return 453.592_37
        case .gram: return 1
        case .kilogram: return 1000

        case .piece, .clove, .head, .bunch, .sprig, .stalk, .slice, .can, .package, .jar, .bottle,
            .loaf, .ear, .pinch, .dash, .splash, .handful, .toTaste:
            return nil
        }
    }

    /// Which measurement system a unit belongs to, so a list built from US
    /// recipes doesn't come back in millilitres.
    public var system: MeasurementSystem {
        switch self {
        case .millilitre, .litre, .gram, .kilogram: return .metric
        case .teaspoon, .tablespoon, .fluidOunce, .cup, .pint, .quart, .gallon,
            .ounce, .pound:
            return .us
        default: return .neutral
        }
    }

    /// Singular / plural display forms. `piece` renders as nothing — "3 onions",
    /// not "3 pieces onion".
    public func label(for value: Double) -> String {
        let plural = abs(value - 1) > 0.0001
        switch self {
        case .piece: return ""
        case .toTaste: return "to taste"
        case .teaspoon: return plural ? "tsp" : "tsp"
        case .tablespoon: return "tbsp"
        case .fluidOunce: return "fl oz"
        case .cup: return plural ? "cups" : "cup"
        case .pint: return plural ? "pints" : "pint"
        case .quart: return plural ? "quarts" : "quart"
        case .gallon: return plural ? "gallons" : "gallon"
        case .millilitre: return "ml"
        case .litre: return "L"
        case .ounce: return "oz"
        case .pound: return "lb"
        case .gram: return "g"
        case .kilogram: return "kg"
        case .clove: return plural ? "cloves" : "clove"
        case .head: return plural ? "heads" : "head"
        case .bunch: return plural ? "bunches" : "bunch"
        case .sprig: return plural ? "sprigs" : "sprig"
        case .stalk: return plural ? "stalks" : "stalk"
        case .slice: return plural ? "slices" : "slice"
        case .can: return plural ? "cans" : "can"
        case .package: return plural ? "packages" : "package"
        case .jar: return plural ? "jars" : "jar"
        case .bottle: return plural ? "bottles" : "bottle"
        case .loaf: return plural ? "loaves" : "loaf"
        case .ear: return plural ? "ears" : "ear"
        case .pinch: return plural ? "pinches" : "pinch"
        case .dash: return plural ? "dashes" : "dash"
        case .splash: return plural ? "splashes" : "splash"
        case .handful: return plural ? "handfuls" : "handful"
        }
    }
}

public enum MeasurementSystem: String, Sendable, Codable, Hashable {
    case us
    case metric
    /// Units like "clove" that belong to neither system.
    case neutral
}

/// An amount of something. Deliberately a value type with no identity — the
/// shopping list merges these by arithmetic, not by reference.
public struct Quantity: Sendable, Codable, Hashable {
    public var value: Double
    public var unit: MeasurementUnit

    public init(_ value: Double, _ unit: MeasurementUnit) {
        self.value = value
        self.unit = unit
    }

    public var dimension: UnitDimension { unit.dimension }

    /// The amount expressed in the dimension's base unit, or `nil` for count
    /// and imprecise units.
    public var baseValue: Double? {
        guard let factor = unit.baseFactor else { return nil }
        return value * factor
    }

    /// Whether these two can be combined into a single number at all.
    public func isCommensurable(with other: Quantity) -> Bool {
        switch (dimension, other.dimension) {
        case (.volume, .volume), (.mass, .mass):
            return true
        case (.count, .count):
            // A clove and a head are both counts but not the same thing.
            return unit == other.unit
        default:
            return false
        }
    }

    /// Sum, expressed in whichever of the two units is larger, so 1 cup + 2 tbsp
    /// comes back in cups rather than tablespoons. Returns `nil` if the two
    /// aren't commensurable — the caller is expected to keep them as separate lines.
    public func adding(_ other: Quantity) -> Quantity? {
        guard isCommensurable(with: other) else { return nil }

        guard let lhsBase = baseValue, let rhsBase = other.baseValue else {
            // Counts of the identical unit: plain addition.
            return Quantity(value + other.value, unit)
        }

        let total = lhsBase + rhsBase
        let preferred = preferredUnit(against: other)
        guard let factor = preferred.baseFactor else { return nil }
        return Quantity(total / factor, preferred)
    }

    /// Prefer the caller's measurement system, then the larger of the two units,
    /// so we don't hand a US recipe list back in litres.
    private func preferredUnit(against other: Quantity) -> MeasurementUnit {
        if unit.system != other.unit.system, unit.system == .us { return unit }
        if unit.system != other.unit.system, other.unit.system == .us { return other.unit }
        let lhsFactor = unit.baseFactor ?? 0
        let rhsFactor = other.unit.baseFactor ?? 0
        return lhsFactor >= rhsFactor ? unit : other.unit
    }

    /// Scale for a different number of servings.
    public func scaled(by multiplier: Double) -> Quantity {
        Quantity(value * multiplier, unit)
    }

    /// Roll up into the largest unit of the same system that still leaves a
    /// value of at least 1 — 3 tsp becomes 1 tbsp, 16 tbsp becomes 1 cup.
    public func normalized() -> Quantity {
        guard let base = baseValue else { return self }
        let system = unit.system

        let candidates =
            MeasurementUnit.allCases
            .filter { $0.dimension == dimension && $0.system == system && $0.baseFactor != nil }
            .sorted { ($0.baseFactor ?? 0) > ($1.baseFactor ?? 0) }

        for candidate in candidates {
            guard let factor = candidate.baseFactor else { continue }
            let scaled = base / factor
            if scaled >= 1 {
                return Quantity(scaled, candidate)
            }
        }
        return self
    }
}
