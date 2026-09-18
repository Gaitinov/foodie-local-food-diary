import Foundation

struct NutritionValues: Equatable, Sendable {
    var calories: Double
    var protein: Double
    var fat: Double
    var carbs: Double

    static let zero = NutritionValues(calories: 0, protein: 0, fat: 0, carbs: 0)

    var isValid: Bool {
        [calories, protein, fat, carbs].allSatisfy { $0.isFinite && $0 >= 0 }
    }
}

enum NutritionCalculator {
    static func total(for values: [NutritionValues]) -> NutritionValues {
        values.reduce(into: .zero) { result, value in
            result.calories += value.calories
            result.protein += value.protein
            result.fat += value.fat
            result.carbs += value.carbs
        }
    }

    static func total(for entries: [MealEntry]) -> NutritionValues {
        total(
            for: entries.map {
                NutritionValues(
                    calories: $0.calories,
                    protein: $0.protein,
                    fat: $0.fat,
                    carbs: $0.carbs
                )
            }
        )
    }
}
