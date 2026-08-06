import Testing

@testable import BrambleCore

@Suite("Quantity arithmetic")
struct QuantityTests {

    // MARK: Commensurability

    @Test("Volume merges with volume")
    func volumeIsCommensurableWithVolume() {
        #expect(Quantity(1, .cup).isCommensurable(with: Quantity(2, .tablespoon)))
    }

    @Test("Volume does not merge with mass")
    func volumeIsNotCommensurableWithMass() {
        #expect(!Quantity(1, .cup).isCommensurable(with: Quantity(100, .gram)))
        #expect(Quantity(1, .cup).adding(Quantity(100, .gram)) == nil)
    }

    @Test("Counts merge only when the unit is identical")
    func countsMergeOnlyWhenIdentical() {
        // Two cloves of garlic and three more is five cloves.
        #expect(Quantity(2, .clove).adding(Quantity(3, .clove)) == Quantity(5, .clove))
        // A clove and a head are both counts, but not the same thing.
        #expect(Quantity(2, .clove).adding(Quantity(1, .head)) == nil)
    }

    @Test("Imprecise amounts never merge")
    func impreciseNeverMerges() {
        #expect(Quantity(1, .pinch).adding(Quantity(1, .pinch)) == nil)
        #expect(Quantity(1, .pinch).adding(Quantity(1, .teaspoon)) == nil)
    }

    // MARK: Addition

    @Test("3 tsp + 1 tbsp is exactly 2 tbsp")
    func teaspoonsFoldIntoTablespoons() throws {
        let sum = try #require(Quantity(3, .teaspoon).adding(Quantity(1, .tablespoon)))
        #expect(sum.unit == .tablespoon)
        #expect(sum.value == 2)
    }

    @Test("Sum is expressed in the larger of the two units")
    func sumUsesLargerUnit() throws {
        let sum = try #require(Quantity(1, .cup).adding(Quantity(2, .tablespoon)))
        #expect(sum.unit == .cup)
        #expect(abs(sum.value - 1.125) < 0.000_001)
    }

    @Test("A US recipe list does not come back in millilitres")
    func mixedSystemsPreferUS() throws {
        let sum = try #require(Quantity(1, .cup).adding(Quantity(100, .millilitre)))
        #expect(sum.unit == .cup)
    }

    @Test("Mass adds across pounds and ounces")
    func massAdds() throws {
        let sum = try #require(Quantity(1, .pound).adding(Quantity(8, .ounce)))
        #expect(sum.unit == .pound)
        #expect(abs(sum.value - 1.5) < 0.000_001)
    }

    // MARK: Normalisation

    @Test("16 tbsp rolls up to 1 cup")
    func tablespoonsRollUpToCups() {
        let normalized = Quantity(16, .tablespoon).normalized()
        #expect(normalized.unit == .cup)
        #expect(abs(normalized.value - 1) < 0.000_001)
    }

    @Test("Rolling up stops before the value drops below 1")
    func normalisationKeepsValueAtLeastOne() {
        // 500 g should stay grams rather than becoming 0.5 kg.
        let normalized = Quantity(500, .gram).normalized()
        #expect(normalized.unit == .gram)
        #expect(normalized.value == 500)
    }

    @Test("1500 g becomes 1.5 kg")
    func gramsRollUpToKilograms() {
        let normalized = Quantity(1500, .gram).normalized()
        #expect(normalized.unit == .kilogram)
        #expect(abs(normalized.value - 1.5) < 0.000_001)
    }

    @Test("Count units are left alone")
    func countsAreNotNormalised() {
        #expect(Quantity(12, .clove).normalized() == Quantity(12, .clove))
    }

    // MARK: Scaling

    @Test("Scaling multiplies the value and keeps the unit")
    func scalingKeepsUnit() {
        #expect(Quantity(2, .cup).scaled(by: 1.5) == Quantity(3, .cup))
    }

    // MARK: Display

    @Test("Piece renders without a unit label")
    func pieceHasNoLabel() {
        #expect(MeasurementUnit.piece.label(for: 3).isEmpty)
    }

    @Test("Count units pluralise")
    func countUnitsPluralise() {
        #expect(MeasurementUnit.clove.label(for: 1) == "clove")
        #expect(MeasurementUnit.clove.label(for: 2) == "cloves")
        #expect(MeasurementUnit.loaf.label(for: 2) == "loaves")
    }
}
