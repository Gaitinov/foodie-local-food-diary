import Foundation
import SwiftData
import XCTest
@testable import FoodieLocal

final class NutritionCalculationTests: XCTestCase {
    func testTotalAddsCaloriesAndMacros() {
        let values = [
            NutritionValues(calories: 420, protein: 28, fat: 25, carbs: 18),
            NutritionValues(calories: 160, protein: 8, fat: 5, carbs: 20)
        ]

        let total = NutritionCalculator.total(for: values)

        XCTAssertEqual(total, NutritionValues(calories: 580, protein: 36, fat: 30, carbs: 38))
    }

    func testInvalidNutritionRejectsNegativeAndNonFiniteValues() {
        XCTAssertFalse(NutritionValues(calories: -1, protein: 0, fat: 0, carbs: 0).isValid)
        XCTAssertFalse(NutritionValues(calories: .infinity, protein: 0, fat: 0, carbs: 0).isValid)
        XCTAssertTrue(NutritionValues.zero.isValid)
    }
}

final class MealEditingTests: XCTestCase {
    func testChangingMealValuesChangesDailyTotal() {
        let first = MealEntry(name: "Завтрак", mealType: .breakfast, calories: 300, protein: 20, fat: 10, carbs: 30)
        let second = MealEntry(name: "Обед", mealType: .lunch, calories: 500, protein: 35, fat: 15, carbs: 50)

        let before = NutritionCalculator.total(for: [first, second])
        first.calories = 450
        first.protein = 30
        first.fat = 12
        first.carbs = 34

        let after = NutritionCalculator.total(for: [first, second])

        XCTAssertEqual(before, NutritionValues(calories: 800, protein: 55, fat: 25, carbs: 80))
        XCTAssertEqual(after, NutritionValues(calories: 950, protein: 65, fat: 27, carbs: 84))
    }
}

final class NumberParsingTests: XCTestCase {
    func testParserAcceptsWhitespaceAndCommaDecimalSeparator() {
        guard let value = FoodieNumberParser.double(from: " 12,5 ") else {
            XCTFail("A valid localized number should be parsed")
            return
        }

        XCTAssertEqual(value, 12.5, accuracy: 0.0001)
    }

    func testParserRejectsBlankAndMalformedValues() {
        XCTAssertNil(FoodieNumberParser.double(from: "   "))
        XCTAssertNil(FoodieNumberParser.double(from: "not-a-number"))
    }
}

final class DateGroupingTests: XCTestCase {
    func testHistoryGroupingUsesCalendarDay() {
        let calendar = Calendar.autoupdatingCurrent

        guard
            let morning = calendar.date(from: DateComponents(year: 2026, month: 9, day: 16, hour: 8)),
            let evening = calendar.date(from: DateComponents(year: 2026, month: 9, day: 16, hour: 21)),
            let nextDay = calendar.date(from: DateComponents(year: 2026, month: 9, day: 17, hour: 8))
        else {
            XCTFail("Fixed test dates should be constructible")
            return
        }

        XCTAssertTrue(morning.foodieIsSameDay(as: evening))
        XCTAssertFalse(morning.foodieIsSameDay(as: nextDay))
    }

    func testShortDateUsesRussianMonthName() {
        let calendar = Calendar(identifier: .gregorian)
        guard let date = calendar.date(from: DateComponents(year: 2026, month: 9, day: 16)) else {
            XCTFail("Fixed test date should be constructible")
            return
        }

        XCTAssertTrue(date.foodieShortDate.contains("16 сентября 2026"))
    }
}

@MainActor
final class OfflinePersistenceTests: XCTestCase {
    func testManualMealRoundTripsThroughSwiftDataAndCanBeDeleted() throws {
        let storeURL = try temporaryStoreURL()
        defer { try? FileManager.default.removeItem(at: storeURL.deletingLastPathComponent()) }
        let mealID = UUID()
        let componentID = UUID()

        try withContainer(at: storeURL) { container in
            let component = FoodComponent(
                id: componentID,
                name: "Гречка с яйцом",
                estimatedGrams: 280,
                calories: 420,
                protein: 24,
                fat: 18,
                carbs: 44
            )
            let meal = MealEntry(
                id: mealID,
                createdAt: fixedMealDate,
                consumedAt: fixedMealDate,
                name: "Гречка с яйцом",
                mealType: .dinner,
                calories: 420,
                protein: 24,
                fat: 18,
                carbs: 44,
                estimatedWeight: 280,
                components: [component]
            )

            let context = container.mainContext
            context.insert(meal)
            try context.save()
        }

        try withContainer(at: storeURL) { container in
            let context = container.mainContext
            let meals = try context.fetch(FetchDescriptor<MealEntry>())
            guard let meal = meals.first, let component = meal.components.first else {
                XCTFail("The saved meal and component should be available after reload")
                return
            }

            XCTAssertEqual(meal.name, "Гречка с яйцом")
            XCTAssertEqual(meal.calories, 420)
            XCTAssertEqual(meal.protein, 24)
            XCTAssertEqual(meal.fat, 18)
            XCTAssertEqual(meal.carbs, 44)
            XCTAssertEqual(meal.estimatedWeight, 280)
            XCTAssertEqual(meal.id, mealID)
            XCTAssertEqual(meal.createdAt, fixedMealDate)
            XCTAssertEqual(meal.consumedAt, fixedMealDate)
            XCTAssertEqual(meal.mealType, .dinner)
            XCTAssertEqual(meal.source, .manual)
            XCTAssertEqual(component.name, "Гречка с яйцом")
            XCTAssertEqual(component.id, componentID)
            XCTAssertEqual(component.estimatedGrams, 280)
            XCTAssertEqual(component.nutritionValues, NutritionValues(calories: 420, protein: 24, fat: 18, carbs: 44))
            XCTAssertEqual(component.meal?.id, meal.id)

            meal.name = "Гречка с двумя яйцами"
            meal.consumedAt = editedMealDate
            meal.mealType = .lunch
            meal.calories = 500
            meal.protein = 30
            meal.fat = 22
            meal.carbs = 45
            meal.estimatedWeight = 300
            component.name = meal.name
            component.estimatedGrams = 300
            component.calories = 500
            component.protein = 30
            component.fat = 22
            component.carbs = 45
            try context.save()
        }

        try withContainer(at: storeURL) { container in
            let context = container.mainContext
            let meals = try context.fetch(FetchDescriptor<MealEntry>())
            guard let meal = meals.first, let component = meal.components.first else {
                XCTFail("The edited meal should remain persisted")
                return
            }

            XCTAssertEqual(meal.name, "Гречка с двумя яйцами")
            XCTAssertEqual(meal.consumedAt, editedMealDate)
            XCTAssertEqual(meal.mealType, .lunch)
            XCTAssertEqual(meal.estimatedWeight, 300)
            XCTAssertEqual(meal.nutritionValues, NutritionValues(calories: 500, protein: 30, fat: 22, carbs: 45))
            XCTAssertEqual(component.name, "Гречка с двумя яйцами")
            XCTAssertEqual(component.estimatedGrams, 300)
            XCTAssertEqual(component.nutritionValues, NutritionValues(calories: 500, protein: 30, fat: 22, carbs: 45))

            context.delete(meal)
            try context.save()
        }

        try withContainer(at: storeURL) { container in
            let context = container.mainContext
            let meals = try context.fetch(FetchDescriptor<MealEntry>())
            let components = try context.fetch(FetchDescriptor<FoodComponent>())
            XCTAssertTrue(meals.isEmpty)
            XCTAssertTrue(components.isEmpty)
        }
    }

    func testDailyGoalsRoundTripAllNutrients() throws {
        let storeURL = try temporaryStoreURL()
        defer { try? FileManager.default.removeItem(at: storeURL.deletingLastPathComponent()) }
        let goalID = UUID()

        try withContainer(at: storeURL) { container in
            container.mainContext.insert(DailyGoals(id: goalID, calories: 2_300, protein: 150, fat: 80, carbs: 280))
            try container.mainContext.save()
        }

        try withContainer(at: storeURL) { container in
            let goals = try container.mainContext.fetch(FetchDescriptor<DailyGoals>())
            guard let goal = goals.first else {
                XCTFail("Saved daily goals should be available after reload")
                return
            }

            XCTAssertEqual(goal.nutritionValues, NutritionValues(calories: 2_300, protein: 150, fat: 80, carbs: 280))

            goal.calories = 2_400
            goal.protein = 160
            goal.fat = 85
            goal.carbs = 290
            try container.mainContext.save()
        }

        try withContainer(at: storeURL) { container in
            let goals = try container.mainContext.fetch(FetchDescriptor<DailyGoals>())
            guard let goal = goals.first else {
                XCTFail("Updated daily goals should remain persisted")
                return
            }

            XCTAssertEqual(goals.count, 1)
            XCTAssertEqual(goal.id, goalID)
            XCTAssertEqual(goal.nutritionValues, NutritionValues(calories: 2_400, protein: 160, fat: 85, carbs: 290))
        }
    }

    private var fixedMealDate: Date {
        Calendar.autoupdatingCurrent.date(
            from: DateComponents(year: 2026, month: 9, day: 16, hour: 19)
        ) ?? Date(timeIntervalSince1970: 0)
    }

    private var editedMealDate: Date {
        Calendar.autoupdatingCurrent.date(
            from: DateComponents(year: 2026, month: 9, day: 17, hour: 12)
        ) ?? fixedMealDate
    }

    private func temporaryStoreURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("FoodieLocalTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("FoodieLocal.store")
    }

    private func withContainer(at url: URL, body: (ModelContainer) throws -> Void) throws {
        let schema = Schema([
            MealEntry.self,
            FoodComponent.self,
            DailyGoals.self
        ])
        let configuration = ModelConfiguration(url: url)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        try body(container)
    }
}
