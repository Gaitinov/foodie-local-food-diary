import Foundation
import SwiftData

@Model
final class DailyGoals {
    var id: UUID
    var calories: Double
    var protein: Double
    var fat: Double
    var carbs: Double

    init(
        id: UUID = UUID(),
        calories: Double = 2_100,
        protein: Double = 140,
        fat: Double = 70,
        carbs: Double = 250
    ) {
        self.id = id
        self.calories = calories
        self.protein = protein
        self.fat = fat
        self.carbs = carbs
    }

    var nutritionValues: NutritionValues {
        NutritionValues(
            calories: calories,
            protein: protein,
            fat: fat,
            carbs: carbs
        )
    }
}
