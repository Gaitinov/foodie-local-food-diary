import Foundation
import SwiftData
@testable import FoodieLocal
import XCTest

@MainActor
final class HistoryFeatureTests: XCTestCase {
    func testFavoriteFoodScalesNutritionByServingAndTrimsName() throws {
        let food = try FavoriteFood.validated(
            name: "  Овсянка  ",
            caloriesPer100Grams: 360,
            proteinPer100Grams: 12,
            fatPer100Grams: 6,
            carbsPer100Grams: 60,
            defaultPortionGrams: 75
        )

        XCTAssertEqual(food.name, "Овсянка")
        XCTAssertEqual(food.nutrition(for: 75), NutritionValues(calories: 270, protein: 9, fat: 4.5, carbs: 45))
    }

    func testFavoriteFoodValidationRejectsBlankNamesInvalidNumbersAndOversizedServingResult() {
        XCTAssertThrowsError(try makeFavorite(name: " \n ")) { error in
            XCTAssertEqual(error as? FavoriteFoodValidationError, .invalidName)
        }
        XCTAssertThrowsError(try makeFavorite(calories: .infinity)) { error in
            XCTAssertEqual(error as? FavoriteFoodValidationError, .invalidCalories)
        }
        XCTAssertThrowsError(try makeFavorite(protein: -1)) { error in
            XCTAssertEqual(error as? FavoriteFoodValidationError, .invalidProtein)
        }
        XCTAssertThrowsError(try makeFavorite(portion: 0)) { error in
            XCTAssertEqual(error as? FavoriteFoodValidationError, .invalidPortion)
        }
        XCTAssertThrowsError(try makeFavorite(calories: 9_999, portion: 10_000)) { error in
            XCTAssertEqual(error as? FavoriteFoodValidationError, .portionNutritionTooLarge)
        }
    }

    func testFavoriteFoodCodecRoundTrips() throws {
        let expected = [try makeFavorite(name: "Йогурт", calories: 82, portion: 125)]

        let encoded = try FavoriteFoodStore.encode(expected)

        XCTAssertEqual(FavoriteFoodStore.decode(encoded), expected)
    }

    func testFavoriteFoodCreatedFromSavedMealScalesMacrosAndKeepsOriginalPortion() throws {
        let meal = MealEntry(
            name: "Овсянка с ягодами",
            mealType: .breakfast,
            calories: 360,
            protein: 12,
            fat: 8,
            carbs: 60,
            estimatedWeight: 150
        )

        let food = try FavoriteFood.from(meal: meal, portionGrams: 150)

        XCTAssertEqual(food.name, meal.name)
        XCTAssertEqual(food.defaultPortionGrams, 150)
        XCTAssertEqual(food.caloriesPer100Grams, 240, accuracy: 0.0001)
        XCTAssertEqual(food.proteinPer100Grams, 8, accuracy: 0.0001)
        XCTAssertEqual(food.fatPer100Grams, 16.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(food.carbsPer100Grams, 40, accuracy: 0.0001)
    }

    func testFavoriteFoodCanBeCreatedFromCurrentMealDraftNutrition() throws {
        let food = try FavoriteFood.from(
            name: "Обновлённая овсянка",
            nutrition: NutritionValues(calories: 300, protein: 15, fat: 9, carbs: 42),
            portionGrams: 150
        )

        XCTAssertEqual(food.name, "Обновлённая овсянка")
        XCTAssertEqual(food.caloriesPer100Grams, 200)
        XCTAssertEqual(food.proteinPer100Grams, 10)
        XCTAssertEqual(food.fatPer100Grams, 6)
        XCTAssertEqual(food.carbsPer100Grams, 28)
        XCTAssertEqual(food.defaultPortionGrams, 150)
    }

    func testFavoriteFoodCanUseCombinedComponentWeightWhenMealWeightIsMissing() throws {
        let meal = MealEntry(
            name: "Тарелка",
            mealType: .lunch,
            calories: 250,
            estimatedWeight: nil,
            components: [
                FoodComponent(name: "Рис", estimatedGrams: 80),
                FoodComponent(name: "Курица", estimatedGrams: 120)
            ]
        )

        XCTAssertEqual(FavoriteFood.suggestedPortionGrams(for: meal), 200)

        let food = try FavoriteFood.from(
            meal: meal,
            portionGrams: try XCTUnwrap(FavoriteFood.suggestedPortionGrams(for: meal))
        )

        XCTAssertEqual(food.caloriesPer100Grams, 125, accuracy: 0.0001)
        XCTAssertEqual(food.defaultPortionGrams, 200)
    }

    func testFavoriteFoodRequiresAUsableWeightAndDoesNotSuggestPartialComponentTotals() throws {
        let meal = MealEntry(
            name: "Запись без веса",
            mealType: .dinner,
            calories: 300,
            estimatedWeight: nil,
            components: [
                FoodComponent(name: "Рис", estimatedGrams: 100),
                FoodComponent(name: "Соус")
            ]
        )

        XCTAssertNil(FavoriteFood.suggestedPortionGrams(for: meal))
        XCTAssertThrowsError(try FavoriteFood.from(meal: meal, portionGrams: 0)) { error in
            XCTAssertEqual(error as? FavoriteFoodValidationError, .invalidPortion)
        }
    }

    func testFavoriteFoodProfileMatchIgnoresNameCaseAndDefaultPortion() throws {
        let first = try makeFavorite(name: "Овсянка", calories: 350, portion: 100)
        let repeated = try makeFavorite(name: "ОВСЯНКА", calories: 350, portion: 200)
        let different = try makeFavorite(name: "Овсянка", calories: 351, portion: 100)

        XCTAssertTrue(first.hasSameFoodProfile(as: repeated))
        XCTAssertFalse(first.hasSameFoodProfile(as: different))
    }

    func testFavoriteFoodProfileMatchSurvivesRoundTripThroughMealAtFractionalPortion() throws {
        let original = try makeFavorite(
            name: "Овсянка",
            calories: 16.7,
            protein: 2.3,
            fat: 1.1,
            carbs: 7.7,
            portion: 75
        )
        let savedNutrition = original.nutrition(for: original.defaultPortionGrams)
        let meal = MealEntry(
            name: original.name,
            mealType: .breakfast,
            calories: savedNutrition.calories,
            protein: savedNutrition.protein,
            fat: savedNutrition.fat,
            carbs: savedNutrition.carbs,
            estimatedWeight: original.defaultPortionGrams
        )

        let recreated = try FavoriteFood.from(
            meal: meal,
            portionGrams: original.defaultPortionGrams
        )

        XCTAssertTrue(original.hasSameFoodProfile(as: recreated))
    }

    func testDayTransferEntryCountUsesEnglishAndRussianPluralForms() {
        XCTAssertEqual(AppLocalization.dayEntryNounKey(for: 1, language: .english), "запись")
        XCTAssertEqual(AppLocalization.dayEntryNounKey(for: 2, language: .english), "записей")
        XCTAssertEqual(AppLocalization.dayEntryNounKey(for: 1, language: .russian), "запись")
        XCTAssertEqual(AppLocalization.dayEntryNounKey(for: 2, language: .russian), "записи")
        XCTAssertEqual(AppLocalization.dayEntryNounKey(for: 4, language: .russian), "записи")
        XCTAssertEqual(AppLocalization.dayEntryNounKey(for: 11, language: .russian), "записей")
        XCTAssertEqual(AppLocalization.dayEntryNounKey(for: 14, language: .russian), "записей")
        XCTAssertEqual(AppLocalization.dayEntryNounKey(for: 21, language: .russian), "запись")
        XCTAssertEqual(AppLocalization.dayEntryNounKey(for: 22, language: .russian), "записи")
        XCTAssertEqual(AppLocalization.dayEntryNounKey(for: 0, language: .russian), "записей")
    }

    func testCalendarMonthGridStartsOnConfiguredWeekdayAndContainsEveryDateOnce() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.firstWeekday = 2
        let february = try XCTUnwrap(calendar.date(from: DateComponents(year: 2021, month: 2, day: 1)))

        let cells = HistoryCalendarModel.monthCells(containing: february, calendar: calendar)
        let dates = cells.compactMap { $0 }

        XCTAssertEqual(cells.count, 28)
        XCTAssertEqual(dates.count, 28)
        XCTAssertEqual(calendar.component(.day, from: try XCTUnwrap(dates.first)), 1)
        XCTAssertEqual(calendar.component(.day, from: try XCTUnwrap(dates.last)), 28)
        XCTAssertEqual(calendar.component(.weekday, from: try XCTUnwrap(dates.first)), calendar.firstWeekday)
    }

    func testCalendarMonthNavigationClampsShortMonthsAndContinuesIntoFuture() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let january31 = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 1, day: 31)))

        let february28 = try XCTUnwrap(HistoryCalendarModel.movingMonth(from: january31, by: 1, calendar: calendar))
        let march28 = try XCTUnwrap(HistoryCalendarModel.movingMonth(from: february28, by: 1, calendar: calendar))

        XCTAssertEqual(calendar.dateComponents([.year, .month, .day], from: february28), DateComponents(year: 2026, month: 2, day: 28))
        XCTAssertEqual(calendar.dateComponents([.year, .month, .day], from: march28), DateComponents(year: 2026, month: 3, day: 28))
    }

    func testDayTransferCopiesMealsAndComponentsToNewIDsAndTargetDayWithoutSharingPhoto() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let sourceDate = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 10, day: 1)))
        let sourceTime = try XCTUnwrap(calendar.date(bySettingHour: 8, minute: 35, second: 12, of: sourceDate))
        let targetDate = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: sourceDate))
        let component = FoodComponent(
            name: "Овсянка",
            estimatedGrams: 80,
            calories: 288,
            protein: 9.6,
            fat: 4.8,
            carbs: 48
        )
        let source = MealEntry(
            consumedAt: sourceTime,
            name: "Овсянка с ягодами",
            mealType: .breakfast,
            calories: 340,
            protein: 12,
            fat: 7,
            carbs: 56,
            estimatedWeight: 100,
            source: .photoAI,
            aiConfidence: .high,
            aiProvider: "Local test provider",
            imageLocalPath: "MealPhotos/original.jpg",
            notes: "Мёд отдельно",
            components: [component]
        )
        let transfer = DayMealTransfer(entries: [source], sourceDate: sourceDate, calendar: calendar)

        let copied = try XCTUnwrap(transfer.entries(on: targetDate, calendar: calendar).first)

        XCTAssertNotEqual(copied.id, source.id)
        XCTAssertEqual(copied.name, source.name)
        XCTAssertEqual(copied.mealType, source.mealType)
        XCTAssertEqual(copied.nutritionValues, source.nutritionValues)
        XCTAssertEqual(copied.aiConfidence, source.aiConfidence)
        XCTAssertEqual(copied.aiProvider, source.aiProvider)
        XCTAssertEqual(copied.notes, source.notes)
        XCTAssertNil(copied.imageLocalPath)
        XCTAssertEqual(copied.components.count, 1)
        XCTAssertNotEqual(copied.components[0].id, source.components[0].id)
        XCTAssertEqual(copied.components[0].name, source.components[0].name)
        XCTAssertEqual(copied.components[0].nutritionValues, source.components[0].nutritionValues)
        XCTAssertTrue(calendar.isDate(copied.consumedAt, inSameDayAs: targetDate))
        XCTAssertEqual(calendar.component(.hour, from: copied.consumedAt), 8)
        XCTAssertEqual(calendar.component(.minute, from: copied.consumedAt), 35)
    }

    func testDayTransferDoesNotPasteIntoItsSourceDayOrCopyAnEmptyDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let sourceDate = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 10, day: 1)))
        let source = MealEntry(consumedAt: sourceDate, name: "Салат", mealType: .lunch, calories: 250)
        let transfer = DayMealTransfer(entries: [source], sourceDate: sourceDate, calendar: calendar)
        let empty = DayMealTransfer(entries: [], sourceDate: sourceDate, calendar: calendar)

        XCTAssertTrue(transfer.entries(on: sourceDate, calendar: calendar).isEmpty)
        XCTAssertTrue(empty.entries(on: try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: sourceDate)), calendar: calendar).isEmpty)
    }

    private func makeFavorite(
        name: String = "Рис",
        calories: Double = 130,
        protein: Double = 2.5,
        fat: Double = 0.3,
        carbs: Double = 28,
        portion: Double = 100
    ) throws -> FavoriteFood {
        try FavoriteFood.validated(
            name: name,
            caloriesPer100Grams: calories,
            proteinPer100Grams: protein,
            fatPer100Grams: fat,
            carbsPer100Grams: carbs,
            defaultPortionGrams: portion
        )
    }
}
