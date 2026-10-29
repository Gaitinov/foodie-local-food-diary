import Foundation
import SwiftUI

struct DayMealTransfer: Equatable {
    let sourceDate: Date
    let meals: [CopiedMeal]

    var containsSavedPhotos: Bool {
        meals.contains(where: { $0.hasSavedPhoto })
    }

    init(entries: [MealEntry], sourceDate: Date, calendar: Calendar = .autoupdatingCurrent) {
        self.sourceDate = calendar.startOfDay(for: sourceDate)
        self.meals = entries
            .filter { calendar.isDate($0.consumedAt, inSameDayAs: sourceDate) }
            .sorted { $0.consumedAt < $1.consumedAt }
            .map(CopiedMeal.init)
    }

    func entries(on targetDate: Date, calendar: Calendar = .autoupdatingCurrent) -> [MealEntry] {
        guard !meals.isEmpty, !calendar.isDate(sourceDate, inSameDayAs: targetDate) else { return [] }
        return meals.map { $0.makeEntry(on: targetDate, calendar: calendar) }
    }
}

@MainActor
final class DayMealTransferClipboard: ObservableObject {
    @Published var transfer: DayMealTransfer?
}

struct CopiedMeal: Equatable {
    let consumedAt: Date
    let name: String
    let mealType: MealType
    let calories: Double
    let protein: Double
    let fat: Double
    let carbs: Double
    let estimatedWeight: Double?
    let source: EntrySource
    let aiConfidence: AIConfidence?
    let aiProvider: String?
    let hasSavedPhoto: Bool
    let notes: String
    let components: [CopiedFoodComponent]

    init(_ entry: MealEntry) {
        consumedAt = entry.consumedAt
        name = entry.name
        mealType = entry.mealType
        calories = entry.calories
        protein = entry.protein
        fat = entry.fat
        carbs = entry.carbs
        estimatedWeight = entry.estimatedWeight
        source = entry.source
        aiConfidence = entry.aiConfidence
        aiProvider = entry.aiProvider
        hasSavedPhoto = entry.imageLocalPath != nil
        notes = entry.notes
        components = entry.components.map(CopiedFoodComponent.init)
    }

    func makeEntry(on targetDate: Date, calendar: Calendar) -> MealEntry {
        let components = components.map { $0.makeComponent() }
        return MealEntry(
            createdAt: .now,
            consumedAt: Self.shiftedTime(from: consumedAt, to: targetDate, calendar: calendar),
            name: name,
            mealType: mealType,
            calories: calories,
            protein: protein,
            fat: fat,
            carbs: carbs,
            estimatedWeight: estimatedWeight,
            source: source,
            aiConfidence: aiConfidence,
            aiProvider: aiProvider,
            notes: notes,
            components: components
        )
    }

    private static func shiftedTime(from sourceDate: Date, to targetDate: Date, calendar: Calendar) -> Date {
        let time = calendar.dateComponents([.hour, .minute, .second], from: sourceDate)
        return calendar.date(
            bySettingHour: time.hour ?? 12,
            minute: time.minute ?? 0,
            second: time.second ?? 0,
            of: calendar.startOfDay(for: targetDate),
            matchingPolicy: .nextTime,
            repeatedTimePolicy: .first,
            direction: .forward
        ) ?? calendar.startOfDay(for: targetDate)
    }
}

struct CopiedFoodComponent: Equatable {
    let name: String
    let estimatedGrams: Double
    let calories: Double
    let protein: Double
    let fat: Double
    let carbs: Double

    init(_ component: FoodComponent) {
        name = component.name
        estimatedGrams = component.estimatedGrams
        calories = component.calories
        protein = component.protein
        fat = component.fat
        carbs = component.carbs
    }

    func makeComponent() -> FoodComponent {
        FoodComponent(
            name: name,
            estimatedGrams: estimatedGrams,
            calories: calories,
            protein: protein,
            fat: fat,
            carbs: carbs
        )
    }
}
