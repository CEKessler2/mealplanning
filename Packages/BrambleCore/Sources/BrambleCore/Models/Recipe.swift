import Foundation

/// Where a recipe came from. Attribution is a first-class field rather than a
/// free-text footnote, because partner recipes have to link back by contract.
public enum RecipeSource: Sendable, Codable, Hashable {
    /// Written for the owned library.
    case original
    /// Licensed from a creator. Carries the name we must display and the URL we must link.
    case partner(creator: String, url: URL?)
    /// Pasted or imported by the user for their own use. Never shown to anyone else.
    case userSupplied

    public var creditLine: String? {
        switch self {
        case .original: return nil
        case .partner(let creator, _): return creator
        case .userSupplied: return nil
        }
    }

    public var attributionURL: URL? {
        switch self {
        case .partner(_, let url): return url
        case .original, .userSupplied: return nil
        }
    }
}

/// A single line from a recipe's ingredient list, after parsing.
public struct IngredientLine: Sendable, Codable, Hashable, Identifiable {
    public var id: UUID
    /// Exactly what the recipe said, kept so we can always show the original.
    public var rawText: String
    /// The merge key — "olive oil" for all of EVOO, extra-virgin olive oil, etc.
    public var canonicalKey: String
    /// The most specific name we saw for this ingredient, used for display.
    public var displayName: String
    public var quantity: Quantity?
    /// "finely chopped", "at room temperature" — stripped out of the name so it
    /// doesn't defeat merging, but kept so the recipe view can still show it.
    public var preparation: String?
    public var category: IngredientCategory
    /// "plus more for serving", garnishes — excluded from the shopping list total.
    public var isOptional: Bool

    public init(
        id: UUID = UUID(),
        rawText: String,
        canonicalKey: String,
        displayName: String,
        quantity: Quantity? = nil,
        preparation: String? = nil,
        category: IngredientCategory = .other,
        isOptional: Bool = false
    ) {
        self.id = id
        self.rawText = rawText
        self.canonicalKey = canonicalKey
        self.displayName = displayName
        self.quantity = quantity
        self.preparation = preparation
        self.category = category
        self.isOptional = isOptional
    }
}

/// Store sections, used to order the shopping list so you walk the shop once.
public enum IngredientCategory: String, Sendable, Codable, Hashable, CaseIterable {
    case produce
    case meatAndSeafood
    case dairyAndEggs
    case bakery
    case pantry
    case spices
    case frozen
    case condiments
    case beverages
    case other

    /// Aisle order for a typical US supermarket layout.
    public var sortOrder: Int {
        switch self {
        case .produce: return 0
        case .bakery: return 1
        case .meatAndSeafood: return 2
        case .dairyAndEggs: return 3
        case .frozen: return 4
        case .pantry: return 5
        case .spices: return 6
        case .condiments: return 7
        case .beverages: return 8
        case .other: return 9
        }
    }

    public var displayName: String {
        switch self {
        case .produce: return "Produce"
        case .meatAndSeafood: return "Meat & Seafood"
        case .dairyAndEggs: return "Dairy & Eggs"
        case .bakery: return "Bakery"
        case .pantry: return "Pantry"
        case .spices: return "Spices"
        case .frozen: return "Frozen"
        case .condiments: return "Condiments"
        case .beverages: return "Beverages"
        case .other: return "Other"
        }
    }
}

public struct Recipe: Sendable, Codable, Hashable, Identifiable {
    public var id: UUID
    public var title: String
    public var source: RecipeSource
    public var servings: Int

    /// Minutes of hands-on work. This is the field the planner actually filters
    /// on — a four-hour braise is fifteen minutes of real work, and filtering on
    /// total time hands someone a forty-minute stir-fry on their worst night.
    /// It cannot be derived from recipe metadata; it is annotated by hand.
    public var activeMinutes: Int
    /// Wall-clock time from start to on-the-table, including unattended time.
    public var totalMinutes: Int

    public var ingredients: [IngredientLine]
    public var steps: [String]
    public var tags: Set<RecipeTag>
    /// Allergens present in the recipe as written, computed at annotation time.
    public var allergens: Set<Allergen>
    public var imageName: String?

    public init(
        id: UUID = UUID(),
        title: String,
        source: RecipeSource = .original,
        servings: Int = 4,
        activeMinutes: Int,
        totalMinutes: Int,
        ingredients: [IngredientLine] = [],
        steps: [String] = [],
        tags: Set<RecipeTag> = [],
        allergens: Set<Allergen> = [],
        imageName: String? = nil
    ) {
        self.id = id
        self.title = title
        self.source = source
        self.servings = servings
        self.activeMinutes = activeMinutes
        self.totalMinutes = totalMinutes
        self.ingredients = ingredients
        self.steps = steps
        self.tags = tags
        self.allergens = allergens
        self.imageName = imageName
    }

    /// Unattended time — the braise-in-the-oven window. Useful for scheduling a
    /// long recipe on a night when someone is home but busy.
    public var unattendedMinutes: Int { max(0, totalMinutes - activeMinutes) }

    /// Ingredient lines rescaled for a different household size.
    public func ingredients(scaledTo targetServings: Int) -> [IngredientLine] {
        guard servings > 0, targetServings != servings else { return ingredients }
        let multiplier = Double(targetServings) / Double(servings)
        return ingredients.map { line in
            var scaled = line
            scaled.quantity = line.quantity?.scaled(by: multiplier)
            return scaled
        }
    }
}

public enum RecipeTag: String, Sendable, Codable, Hashable, CaseIterable {
    case onePot
    case sheetPan
    case slowCooker
    case noCook
    case makeAhead
    case freezerFriendly
    case kidFriendly
    case vegetarian
    case vegan
    case glutenFree
    case dairyFree
    case leftoverFriendly
}

public enum Allergen: String, Sendable, Codable, Hashable, CaseIterable {
    case milk, eggs, fish, shellfish, treeNuts, peanuts, wheat, soy, sesame

    public var displayName: String {
        switch self {
        case .milk: return "Milk"
        case .eggs: return "Eggs"
        case .fish: return "Fish"
        case .shellfish: return "Shellfish"
        case .treeNuts: return "Tree nuts"
        case .peanuts: return "Peanuts"
        case .wheat: return "Wheat"
        case .soy: return "Soy"
        case .sesame: return "Sesame"
        }
    }
}
