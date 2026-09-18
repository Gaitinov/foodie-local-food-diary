import Foundation
import SwiftData

enum PreviewData {
    @MainActor
    static var sampleMeal: MealEntry {
        MealEntry(
            name: "Омлет с овощами",
            mealType: .breakfast,
            calories: 420,
            protein: 28,
            fat: 25,
            carbs: 18,
            estimatedWeight: 280
        )
    }

    @MainActor
    static var container: ModelContainer = {
        let schema = Schema([
            MealEntry.self,
            FoodComponent.self,
            DailyGoals.self
        ])
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container: ModelContainer
        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Preview storage could not be created: \(error)")
        }
        let context = container.mainContext
        context.insert(DailyGoals())
        context.insert(
            MealEntry(
                name: "Омлет с овощами",
                mealType: .breakfast,
                calories: 420,
                protein: 28,
                fat: 25,
                carbs: 18,
                estimatedWeight: 280
            )
        )
        context.insert(
            MealEntry(
                name: "Курица с рисом",
                mealType: .lunch,
                calories: 670,
                protein: 48,
                fat: 20,
                carbs: 72,
                estimatedWeight: 420
            )
        )
        return container
    }()
}
