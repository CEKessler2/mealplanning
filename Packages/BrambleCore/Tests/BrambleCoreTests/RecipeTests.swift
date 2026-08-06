import Foundation
import Testing

@testable import BrambleCore

@Suite("Recipe")
struct RecipeTests {

    private func braise() -> Recipe {
        Recipe(
            title: "Sunday Short Ribs",
            servings: 4,
            activeMinutes: 15,
            totalMinutes: 240,
            ingredients: [
                IngredientLine(
                    rawText: "2 tbsp olive oil",
                    canonicalKey: "olive oil",
                    displayName: "olive oil",
                    quantity: Quantity(2, .tablespoon),
                    category: .pantry
                ),
                IngredientLine(
                    rawText: "salt, to taste",
                    canonicalKey: "salt",
                    displayName: "salt",
                    quantity: nil,
                    category: .spices
                ),
            ]
        )
    }

    @Test("Unattended time is total minus active")
    func unattendedTime() {
        // The whole point of tracking both: this braise is four hours on the
        // clock but only fifteen minutes of actual work.
        #expect(braise().unattendedMinutes == 225)
    }

    @Test("Unattended time never goes negative")
    func unattendedTimeIsClamped() {
        let recipe = Recipe(title: "Mis-annotated", activeMinutes: 30, totalMinutes: 20)
        #expect(recipe.unattendedMinutes == 0)
    }

    @Test("Scaling servings scales the quantities")
    func scalingIngredients() throws {
        let scaled = braise().ingredients(scaledTo: 6)
        let oil = try #require(scaled.first { $0.canonicalKey == "olive oil" })
        let quantity = try #require(oil.quantity)
        #expect(abs(quantity.value - 3) < 0.000_001)
        #expect(quantity.unit == .tablespoon)
    }

    @Test("Lines with no quantity survive scaling")
    func scalingLeavesQuantitylessLinesAlone() throws {
        let scaled = braise().ingredients(scaledTo: 8)
        let salt = try #require(scaled.first { $0.canonicalKey == "salt" })
        #expect(salt.quantity == nil)
    }

    @Test("Scaling to the same serving count is a no-op")
    func scalingToSameServings() {
        let recipe = braise()
        #expect(recipe.ingredients(scaledTo: 4) == recipe.ingredients)
    }

    @Test("Partner recipes carry a credit line and a link")
    func partnerAttribution() throws {
        let url = try #require(URL(string: "https://example.com/recipe"))
        let source = RecipeSource.partner(creator: "Half Baked Harvest", url: url)
        #expect(source.creditLine == "Half Baked Harvest")
        #expect(source.attributionURL == url)
    }

    @Test("Original recipes carry neither")
    func originalAttribution() {
        #expect(RecipeSource.original.creditLine == nil)
        #expect(RecipeSource.original.attributionURL == nil)
    }

    @Test("Shopping list categories sort in aisle order")
    func categorySortOrder() {
        let sorted = IngredientCategory.allCases.sorted { $0.sortOrder < $1.sortOrder }
        #expect(sorted.first == .produce)
        #expect(sorted.last == .other)
    }
}
