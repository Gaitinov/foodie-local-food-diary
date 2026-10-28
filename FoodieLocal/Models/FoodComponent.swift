import Foundation
import SwiftData

@Model
final class FoodComponent {
    var id: UUID
    var name: String
    var estimatedGrams: Double
    var calories: Double
    var protein: Double
    var fat: Double
    var carbs: Double
    var meal: MealEntry?

    init(
        id: UUID = UUID(),
        name: String,
        estimatedGrams: Double = 0,
        calories: Double = 0,
        protein: Double = 0,
        fat: Double = 0,
        carbs: Double = 0
    ) {
        self.id = id
        self.name = name
        self.estimatedGrams = estimatedGrams
        self.calories = calories
        self.protein = protein
        self.fat = fat
        self.carbs = carbs
        self.meal = nil
    }

    var nutritionValues: NutritionValues {
        NutritionValues(
            calories: calories,
            protein: protein,
            fat: fat,
            carbs: carbs
        )
    }

    func isMirror(of meal: MealEntry) -> Bool {
        name == meal.name
            && estimatedGrams == (meal.estimatedWeight ?? 0)
            && nutritionValues == meal.nutritionValues
    }
}
