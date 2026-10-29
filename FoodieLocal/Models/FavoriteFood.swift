import Foundation

struct FavoriteFood: Codable, Equatable, Identifiable, Sendable {
    private static let nutritionComparisonTolerance = 0.000_000_001

    let id: UUID
    var name: String
    var caloriesPer100Grams: Double
    var proteinPer100Grams: Double
    var fatPer100Grams: Double
    var carbsPer100Grams: Double
    var defaultPortionGrams: Double

    init(
        id: UUID = UUID(),
        name: String,
        caloriesPer100Grams: Double,
        proteinPer100Grams: Double = 0,
        fatPer100Grams: Double = 0,
        carbsPer100Grams: Double = 0,
        defaultPortionGrams: Double = 100
    ) {
        self.id = id
        self.name = name
        self.caloriesPer100Grams = caloriesPer100Grams
        self.proteinPer100Grams = proteinPer100Grams
        self.fatPer100Grams = fatPer100Grams
        self.carbsPer100Grams = carbsPer100Grams
        self.defaultPortionGrams = defaultPortionGrams
    }

    func nutrition(for servingGrams: Double) -> NutritionValues {
        let multiplier = servingGrams / 100
        return NutritionValues(
            calories: caloriesPer100Grams * multiplier,
            protein: proteinPer100Grams * multiplier,
            fat: fatPer100Grams * multiplier,
            carbs: carbsPer100Grams * multiplier
        )
    }

    static func validated(
        id: UUID = UUID(),
        name: String,
        caloriesPer100Grams: Double,
        proteinPer100Grams: Double,
        fatPer100Grams: Double,
        carbsPer100Grams: Double,
        defaultPortionGrams: Double
    ) throws -> FavoriteFood {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, trimmedName.count <= NutritionInputLimits.maximumNameLength else {
            throw FavoriteFoodValidationError.invalidName
        }
        guard NutritionInputField.mealCalories.accepts(caloriesPer100Grams) else {
            throw FavoriteFoodValidationError.invalidCalories
        }
        guard NutritionInputField.mealMacroGrams.accepts(proteinPer100Grams) else {
            throw FavoriteFoodValidationError.invalidProtein
        }
        guard NutritionInputField.mealMacroGrams.accepts(fatPer100Grams) else {
            throw FavoriteFoodValidationError.invalidFat
        }
        guard NutritionInputField.mealMacroGrams.accepts(carbsPer100Grams) else {
            throw FavoriteFoodValidationError.invalidCarbs
        }
        guard NutritionInputField.portionWeight.accepts(defaultPortionGrams), defaultPortionGrams > 0 else {
            throw FavoriteFoodValidationError.invalidPortion
        }

        let food = FavoriteFood(
            id: id,
            name: trimmedName,
            caloriesPer100Grams: caloriesPer100Grams,
            proteinPer100Grams: proteinPer100Grams,
            fatPer100Grams: fatPer100Grams,
            carbsPer100Grams: carbsPer100Grams,
            defaultPortionGrams: defaultPortionGrams
        )
        let defaultNutrition = food.nutrition(for: defaultPortionGrams)
        guard NutritionInputField.mealCalories.accepts(defaultNutrition.calories),
              NutritionInputField.mealMacroGrams.accepts(defaultNutrition.protein),
              NutritionInputField.mealMacroGrams.accepts(defaultNutrition.fat),
              NutritionInputField.mealMacroGrams.accepts(defaultNutrition.carbs) else {
            throw FavoriteFoodValidationError.portionNutritionTooLarge
        }
        return food
    }

    static func from(
        meal: MealEntry,
        name: String? = nil,
        portionGrams: Double
    ) throws -> FavoriteFood {
        try from(
            name: name ?? meal.name,
            nutrition: meal.nutritionValues,
            portionGrams: portionGrams
        )
    }

    static func from(
        name: String,
        nutrition: NutritionValues,
        portionGrams: Double
    ) throws -> FavoriteFood {
        guard NutritionInputField.portionWeight.accepts(portionGrams), portionGrams > 0 else {
            throw FavoriteFoodValidationError.invalidPortion
        }

        let perHundredGrams = 100 / portionGrams
        return try validated(
            name: name,
            caloriesPer100Grams: nutrition.calories * perHundredGrams,
            proteinPer100Grams: nutrition.protein * perHundredGrams,
            fatPer100Grams: nutrition.fat * perHundredGrams,
            carbsPer100Grams: nutrition.carbs * perHundredGrams,
            defaultPortionGrams: portionGrams
        )
    }

    static func suggestedPortionGrams(for meal: MealEntry) -> Double? {
        suggestedPortionGrams(
            estimatedWeight: meal.estimatedWeight,
            componentWeights: meal.components.map(\.estimatedGrams)
        )
    }

    static func suggestedPortionGrams(
        estimatedWeight: Double?,
        componentWeights: [Double]
    ) -> Double? {
        if let weight = estimatedWeight, weight.isFinite, weight > 0 {
            return weight
        }

        guard !componentWeights.isEmpty,
              componentWeights.allSatisfy({ $0.isFinite && $0 > 0 }) else {
            return nil
        }

        let combinedWeight = componentWeights.reduce(0, +)
        guard NutritionInputField.portionWeight.accepts(combinedWeight), combinedWeight > 0 else {
            return nil
        }
        return combinedWeight
    }

    func hasSameFoodProfile(as other: FavoriteFood) -> Bool {
        let normalizedName = name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        let otherName = other.name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return normalizedName == otherName
            && Self.nutritionValuesMatch(caloriesPer100Grams, other.caloriesPer100Grams)
            && Self.nutritionValuesMatch(proteinPer100Grams, other.proteinPer100Grams)
            && Self.nutritionValuesMatch(fatPer100Grams, other.fatPer100Grams)
            && Self.nutritionValuesMatch(carbsPer100Grams, other.carbsPer100Grams)
    }

    private static func nutritionValuesMatch(_ lhs: Double, _ rhs: Double) -> Bool {
        abs(lhs - rhs) <= nutritionComparisonTolerance
    }
}

enum FavoriteFoodValidationError: Error, Equatable, LocalizedError {
    case invalidName
    case invalidCalories
    case invalidProtein
    case invalidFat
    case invalidCarbs
    case invalidPortion
    case ambiguousNumber
    case portionNutritionTooLarge

    var errorDescription: String? {
        let key: String
        switch self {
        case .invalidName:
            key = "Укажите название длиной до 200 символов."
        case .invalidCalories:
            key = "Проверьте калории на 100 г: введите неотрицательное число меньше 10 000."
        case .invalidProtein:
            key = "Проверьте белки на 100 г: введите число от 0 до 1 000."
        case .invalidFat:
            key = "Проверьте жиры на 100 г: введите число от 0 до 1 000."
        case .invalidCarbs:
            key = "Проверьте углеводы на 100 г: введите число от 0 до 1 000."
        case .invalidPortion:
            key = "Укажите порцию больше 0 г и не больше 10 000 г."
        case .ambiguousNumber:
            return AppLocalization.ambiguousNumber
        case .portionNutritionTooLarge:
            key = "Для этой порции пищевая ценность выходит за допустимый диапазон. Уменьшите порцию или значения на 100 г."
        }
        return AppLocalization.string(key)
    }
}

enum FavoriteFoodStore {
    static let storageKey = "foodie.favorite-foods.v1"

    static func encode(_ foods: [FavoriteFood]) throws -> Data {
        try JSONEncoder().encode(foods)
    }

    static func decode(_ data: Data) -> [FavoriteFood] {
        (try? JSONDecoder().decode([FavoriteFood].self, from: data)) ?? []
    }
}
