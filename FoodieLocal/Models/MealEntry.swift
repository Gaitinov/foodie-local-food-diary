import Foundation
import SwiftData

@Model
final class MealEntry {
    var id: UUID
    var createdAt: Date
    var consumedAt: Date
    var name: String
    var mealType: MealType
    var calories: Double
    var protein: Double
    var fat: Double
    var carbs: Double
    var estimatedWeight: Double?
    var source: EntrySource
    var aiConfidence: AIConfidence?
    var aiProvider: String?
    var imageLocalPath: String?
    var notes: String

    @Relationship(deleteRule: .cascade, inverse: \FoodComponent.meal)
    var components: [FoodComponent] = []

    init(
        id: UUID = UUID(),
        createdAt: Date = .now,
        consumedAt: Date = .now,
        name: String,
        mealType: MealType,
        calories: Double,
        protein: Double = 0,
        fat: Double = 0,
        carbs: Double = 0,
        estimatedWeight: Double? = nil,
        source: EntrySource = .manual,
        aiConfidence: AIConfidence? = nil,
        aiProvider: String? = nil,
        imageLocalPath: String? = nil,
        notes: String = "",
        components: [FoodComponent] = []
    ) {
        self.id = id
        self.createdAt = createdAt
        self.consumedAt = consumedAt
        self.name = name
        self.mealType = mealType
        self.calories = calories
        self.protein = protein
        self.fat = fat
        self.carbs = carbs
        self.estimatedWeight = estimatedWeight
        self.source = source
        self.aiConfidence = aiConfidence
        self.aiProvider = aiProvider
        self.imageLocalPath = imageLocalPath
        self.notes = notes
        self.components = components
        components.forEach { $0.meal = self }
    }

    var nutritionValues: NutritionValues {
        NutritionValues(
            calories: calories,
            protein: protein,
            fat: fat,
            carbs: carbs
        )
    }

    var hasValidNutrition: Bool {
        nutritionValues.isValid && (estimatedWeight.map { $0.isFinite && $0 >= 0 } ?? true)
    }
}
