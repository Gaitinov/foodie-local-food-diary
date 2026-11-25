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

    func testParserUsesLanguageForDecimalAndExplicitlyGroupedNumbers() {
        XCTAssertEqual(FoodieNumberParser.double(from: "1234", language: .english), 1_234)
        XCTAssertNil(FoodieNumberParser.double(from: "1,000", language: .english))
        XCTAssertEqual(FoodieNumberParser.double(from: "1,5", language: .english), 1.5)
        XCTAssertEqual(FoodieNumberParser.double(from: "1,000", language: .russian), 1)
        XCTAssertEqual(FoodieNumberParser.double(from: "1.234", language: .russian), 1.234)
        XCTAssertEqual(FoodieNumberParser.double(from: "1.234", language: .english), 1.234)
        XCTAssertEqual(FoodieNumberParser.double(from: "1,2340", language: .english), 1.234)
        XCTAssertEqual(FoodieNumberParser.double(from: "1,234.0", language: .english), 1_234)
        XCTAssertEqual(FoodieNumberParser.double(from: "1,234.5", language: .english), 1_234.5)
        XCTAssertEqual(FoodieNumberParser.double(from: "1.234,5", language: .russian), 1_234.5)
    }

    func testParserRejectsAmbiguousSingleCommaNumbersInEnglish() {
        for text in ["1,234", "1,000", "+12,345"] {
            XCTAssertTrue(FoodieNumberParser.isAmbiguousDecimal(text, language: .english))
            XCTAssertNil(FoodieNumberParser.double(from: text, language: .english))
        }

        XCTAssertFalse(FoodieNumberParser.isAmbiguousDecimal("1,234", language: .russian))
        XCTAssertEqual(FoodieNumberParser.double(from: "1,234", language: .russian), 1.234)
        XCTAssertFalse(FoodieNumberParser.isAmbiguousDecimal("1000,123", language: .english))
        XCTAssertEqual(FoodieNumberParser.double(from: "1000,123", language: .english), 1000.123)
    }

    func testParserAcceptsMultipleValidGroupingSeparators() {
        XCTAssertEqual(FoodieNumberParser.double(from: "1,000,000", language: .english), 1_000_000)
        XCTAssertEqual(FoodieNumberParser.double(from: "1.000.000", language: .russian), 1_000_000)
    }

    func testParserAcceptsCommaFractionWithoutChangingEnglishGrouping() {
        XCTAssertEqual(FoodieNumberParser.double(from: "0,12", language: .english), 0.12)
        XCTAssertEqual(FoodieNumberParser.double(from: "0,125", language: .english), 0.125)
        XCTAssertEqual(FoodieNumberParser.double(from: "00,125", language: .english), 0.125)
        XCTAssertEqual(FoodieNumberParser.double(from: "+0,125", language: .english), 0.125)
        XCTAssertEqual(FoodieNumberParser.double(from: "0.125", language: .english), 0.125)
        XCTAssertEqual(FoodieNumberParser.double(from: "0,125", language: .russian), 0.125)
        XCTAssertEqual(FoodieNumberParser.double(from: "0.125", language: .russian), 0.125)
        XCTAssertFalse(FoodieNumberParser.isAmbiguousDecimal("0,125", language: .english))
        XCTAssertFalse(FoodieNumberParser.isAmbiguousDecimal("1,234.0", language: .english))
        XCTAssertFalse(FoodieNumberParser.isAmbiguousDecimal("1,234,567", language: .english))
    }

    func testParserRejectsRepeatedDecimalSeparators() {
        XCTAssertNil(FoodieNumberParser.double(from: "1.2.3", language: .english))
        XCTAssertNil(FoodieNumberParser.double(from: "1,2,3", language: .russian))
    }

    func testParserRejectsMalformedGroupedNumbers() {
        XCTAssertNil(FoodieNumberParser.double(from: "12,34,56", language: .english))
        XCTAssertNil(FoodieNumberParser.double(from: "1,23.4", language: .english))
        XCTAssertNil(FoodieNumberParser.double(from: "1.23,4", language: .russian))
    }

    func testParserRejectsBlankAndMalformedValues() {
        XCTAssertNil(FoodieNumberParser.double(from: "   "))
        XCTAssertNil(FoodieNumberParser.double(from: "not-a-number"))
        XCTAssertNil(FoodieNumberParser.double(from: "1,2,3"))
        XCTAssertNil(FoodieNumberParser.double(from: "NaN"))
        XCTAssertNil(FoodieNumberParser.double(from: "Infinity"))
        XCTAssertNil(FoodieNumberParser.double(from: "1e309"))
    }

    func testFieldLimitsRejectNegativeAndUnreasonablyLargeValues() {
        XCTAssertEqual(FoodieNumberParser.validatedDouble(from: "0", field: .mealCalories), 0)
        XCTAssertEqual(FoodieNumberParser.validatedDouble(from: "9999,9", field: .mealCalories), 9999.9)
        XCTAssertNil(FoodieNumberParser.validatedDouble(from: "10000", field: .mealCalories))
        XCTAssertNil(FoodieNumberParser.validatedDouble(from: "-1", field: .mealCalories))

        XCTAssertEqual(FoodieNumberParser.validatedDouble(from: "1000", field: .mealMacroGrams), 1000)
        XCTAssertNil(FoodieNumberParser.validatedDouble(from: "1000.1", field: .mealMacroGrams))
        XCTAssertEqual(FoodieNumberParser.validatedDouble(from: "10000", field: .portionWeight), 10000)
        XCTAssertNil(FoodieNumberParser.validatedDouble(from: "10000.1", field: .portionWeight))

        XCTAssertEqual(FoodieNumberParser.validatedDouble(from: "100000", field: .dailyCalories), 100000)
        XCTAssertNil(FoodieNumberParser.validatedDouble(from: "100001", field: .dailyCalories))
        XCTAssertEqual(FoodieNumberParser.validatedDouble(from: "10000", field: .dailyMacroGrams), 10000)
        XCTAssertNil(FoodieNumberParser.validatedDouble(from: "10001", field: .dailyMacroGrams))

        let legacyCalories = 127_143_026.0
        XCTAssertTrue(NutritionInputField.mealCalories.accepts(legacyCalories, preserving: legacyCalories))
        XCTAssertFalse(NutritionInputField.mealCalories.accepts(legacyCalories + 1, preserving: legacyCalories))
    }
}

final class NumberFormattingTests: XCTestCase {
    func testEditableNumberOmitsRedundantFractionAndPreservesMeaningfulPrecision() {
        XCTAssertEqual(2_100.0.foodieEditableNumber, "2100")
        XCTAssertEqual(12.345.foodieEditableNumber, "12.345")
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

    func testAddingDaysUsesCalendarArithmeticAcrossDaylightSaving() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Los_Angeles"))
        let selectedDate = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 8)))

        let previousDate = try XCTUnwrap(selectedDate.foodieAdding(days: -1, calendar: calendar))
        let nextDate = try XCTUnwrap(selectedDate.foodieAdding(days: 1, calendar: calendar))

        XCTAssertEqual(calendar.component(.day, from: previousDate), 7)
        XCTAssertEqual(calendar.component(.day, from: nextDate), 9)
        XCTAssertEqual(nextDate.timeIntervalSince(selectedDate), 23 * 60 * 60, accuracy: 1)
    }

    func testSettingTimeOnTargetDayPreservesCurrentLocalHourAndMinute() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let targetDate = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 10, day: 2)))
        let referenceDate = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 10, day: 1, hour: 13, minute: 47, second: 35)))

        let result = targetDate.foodieSettingTime(of: referenceDate, calendar: calendar)
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: result)

        XCTAssertEqual(components.year, 2026)
        XCTAssertEqual(components.month, 10)
        XCTAssertEqual(components.day, 2)
        XCTAssertEqual(components.hour, 13)
        XCTAssertEqual(components.minute, 47)
        XCTAssertEqual(components.second, 0)
    }

    func testShortDateUsesRequestedLocale() {
        let calendar = Calendar(identifier: .gregorian)
        guard let date = calendar.date(from: DateComponents(year: 2026, month: 9, day: 16)) else {
            XCTFail("Fixed test date should be constructible")
            return
        }

        XCTAssertTrue(date.foodieShortDate(locale: Locale(identifier: "ru_RU")).contains("16 сентября 2026"))
        XCTAssertTrue(date.foodieShortDate(locale: Locale(identifier: "en_US")).contains("September 16, 2026"))
    }
}

final class AppLanguageTests: XCTestCase {
    func testRussianPreferredLanguageResolvesToRussian() {
        XCTAssertEqual(AppLanguage.resolve(from: ["ru-KZ", "en-US"]), .russian)
    }

    func testEnglishAndUnsupportedPreferredLanguagesResolveToEnglish() {
        XCTAssertEqual(AppLanguage.resolve(from: ["en-US"]), .english)
        XCTAssertEqual(AppLanguage.resolve(from: ["kk-KZ"]), .english)
    }

    func testGoalValidationUsesContextualNutrientLabels() {
        XCTAssertEqual(AppLocalization.localizedField("Калории"), AppLocalization.string("калорий"))
        XCTAssertEqual(AppLocalization.localizedField("Белки"), AppLocalization.string("белка"))
        XCTAssertEqual(AppLocalization.localizedField("Жиры"), AppLocalization.string("жиров"))
        XCTAssertEqual(AppLocalization.localizedField("Углеводы"), AppLocalization.string("углеводов"))
    }
}

final class GeminiPromptTests: XCTestCase {
    func testPromptLanguageChangesWithAppLanguage() {
        let russianPrompt = GeminiPrompt.mealPhotoAnalysis(for: .russian)
        let englishPrompt = GeminiPrompt.mealPhotoAnalysis(for: .english)

        XCTAssertTrue(russianPrompt.contains("только один JSON-объект"))
        XCTAssertTrue(englishPrompt.contains("exactly one JSON object"))
        XCTAssertNotEqual(russianPrompt, englishPrompt)
    }

    func testDescriptionPromptRequestsStructuredMealDraft() {
        let prompt = GeminiPrompt.mealDescriptionAnalysis(for: .russian)

        XCTAssertTrue(prompt.contains("текстовое описание"))
        XCTAssertTrue(prompt.contains("только один JSON-объект"))
        XCTAssertTrue(prompt.contains("Не выдумывай"))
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

final class MealDraftContractTests: XCTestCase {
    func testMealDraftDecodesStrictJSONAndRoundTrips() throws {
        let json = """
        {
          "schema_version": 1,
          "dish_name": "Овсянка с ягодами",
          "estimated_weight_grams": 280,
          "calories": 360,
          "protein_grams": 12,
          "fat_grams": null,
          "carbs_grams": 58,
          "components": [
            {
              "name": "Овсянка",
              "estimated_grams": 240,
              "calories": 320,
              "protein_grams": 10,
              "fat_grams": null,
              "carbs_grams": 52
            }
          ],
          "confidence": "medium",
          "uncertainties": ["Точный состав молока не виден"],
          "notes": "Оценка по видимой порции"
        }
        """

        let draft = try JSONDecoder().decode(MealDraft.self, from: Data(json.utf8))

        XCTAssertEqual(draft.schemaVersion, 1)
        XCTAssertEqual(draft.dishName, "Овсянка с ягодами")
        XCTAssertEqual(draft.calories, 360)
        XCTAssertNil(draft.fatGrams)
        XCTAssertEqual(draft.components.count, 1)

        let encoded = try JSONEncoder().encode(draft)
        let decodedAgain = try JSONDecoder().decode(MealDraft.self, from: encoded)
        XCTAssertEqual(decodedAgain, draft)
    }

    func testMealDraftRejectsUnknownFieldsAndNegativeValues() throws {
        let unknownFieldJSON = """
        {
          "schema_version": 1,
          "dish_name": "Суп",
          "estimated_weight_grams": null,
          "calories": 100,
          "protein_grams": null,
          "fat_grams": null,
          "carbs_grams": null,
          "components": [],
          "confidence": "low",
          "uncertainties": [],
          "notes": "",
          "unexpected": true
        }
        """
        XCTAssertThrowsError(try JSONDecoder().decode(MealDraft.self, from: Data(unknownFieldJSON.utf8)))

        let negativeValueJSON = """
        {
          "schema_version": 1,
          "dish_name": "Суп",
          "estimated_weight_grams": null,
          "calories": -1,
          "protein_grams": null,
          "fat_grams": null,
          "carbs_grams": null,
          "components": [],
          "confidence": "low",
          "uncertainties": [],
          "notes": ""
        }
        """
        XCTAssertThrowsError(try JSONDecoder().decode(MealDraft.self, from: Data(negativeValueJSON.utf8)))
    }

    func testMealDraftRejectsValuesOutsideIndividualLimits() throws {
        XCTAssertThrowsError(try MealDraft(dishName: "Блюдо", calories: 10_000))
        XCTAssertThrowsError(try MealDraft(dishName: "Блюдо", proteinGrams: 1_001))
        XCTAssertThrowsError(try MealDraft(dishName: "Блюдо", estimatedWeightGrams: 10_001))
        XCTAssertThrowsError(try MealDraft(
            dishName: "Блюдо",
            components: [MealComponentDraft(name: "Ингредиент", fatGrams: 1_001)]
        ))
        XCTAssertThrowsError(try MealDraft(
            dishName: String(repeating: "а", count: NutritionInputLimits.maximumNameLength + 1)
        ))
        XCTAssertThrowsError(try MealDraft(
            dishName: "Блюдо",
            components: [MealComponentDraft(
                name: String(repeating: "а", count: NutritionInputLimits.maximumNameLength + 1)
            )]
        ))
        XCTAssertThrowsError(try MealDraft(
            dishName: "Блюдо",
            notes: String(repeating: "а", count: NutritionInputLimits.maximumNotesLength + 1)
        ))
    }
}

final class MealDraftEditorTests: XCTestCase {
    func testDraftNumbersOpenWithoutRedundantFractionDigits() throws {
        let draft = try MealDraft(
            dishName: "Овсянка",
            estimatedWeightGrams: 250,
            calories: 520,
            proteinGrams: 12.5,
            components: [MealComponentDraft(name: "Овсянка", estimatedGrams: 250, calories: 520)]
        )

        let editor = MealDraftEditorState(draft: draft)

        XCTAssertEqual(editor.weight, "250")
        XCTAssertEqual(editor.calories, "520")
        XCTAssertEqual(editor.protein, "12.5")
        XCTAssertEqual(editor.components[0].estimatedGrams, "250")
        XCTAssertEqual(editor.components[0].calories, "520")
    }

    func testTopLevelAndComponentNutritionUseTheSameLocalizedParsing() throws {
        let draft = try MealDraft(
            dishName: "Овсянка",
            components: [MealComponentDraft(name: "Овсянка")]
        )
        var editor = MealDraftEditorState(draft: draft)
        editor.calories = "420,5"
        editor.protein = "12,5"
        editor.fat = "9,25"
        editor.carbs = "65,75"
        editor.components[0].calories = editor.calories
        editor.components[0].proteinGrams = editor.protein
        editor.components[0].fatGrams = editor.fat
        editor.components[0].carbsGrams = editor.carbs

        let expected = NutritionValues(calories: 420.5, protein: 12.5, fat: 9.25, carbs: 65.75)
        XCTAssertEqual(editor.nutritionValues, expected)
        XCTAssertEqual(editor.components[0].nutritionValues, expected)

        editor.components[0].fatGrams = "-1"
        XCTAssertNil(editor.components[0].nutritionValues)
    }

    func testComponentChangesRecalculateMealTotalsBeforeSave() throws {
        let draft = try MealDraft(
            dishName: "Овсянка",
            calories: 999,
            proteinGrams: 99,
            fatGrams: 99,
            carbsGrams: 99,
            components: [
                MealComponentDraft(
                    name: "Овсянка",
                    calories: 320,
                    proteinGrams: 10,
                    fatGrams: 8,
                    carbsGrams: 52
                ),
                MealComponentDraft(
                    name: "Банан",
                    calories: 100,
                    proteinGrams: 1,
                    fatGrams: 0,
                    carbsGrams: 25
                )
            ]
        )
        var editor = MealDraftEditorState(draft: draft)
        editor.components[1].calories = "120"
        editor.components[1].proteinGrams = "1.5"
        editor.components[1].fatGrams = "0.2"
        editor.components[1].carbsGrams = "30"
        editor.recalculateNutritionFromComponents()

        let result = try editor.makeDraft()

        XCTAssertEqual(result.calories, 440)
        XCTAssertEqual(result.proteinGrams, 11.5)
        XCTAssertEqual(result.fatGrams, 8.2)
        XCTAssertEqual(result.carbsGrams, 82)
    }

    func testExplicitTopLevelNutritionEditIsPreservedWhenComponentsAreComplete() throws {
        let draft = try MealDraft(
            dishName: "Овсянка",
            calories: 420,
            proteinGrams: 12,
            fatGrams: 9,
            carbsGrams: 65,
            components: [
                MealComponentDraft(
                    name: "Овсянка",
                    calories: 420,
                    proteinGrams: 12,
                    fatGrams: 9,
                    carbsGrams: 65
                )
            ]
        )
        var editor = MealDraftEditorState(draft: draft)
        editor.calories = "500"
        editor.protein = "15"
        editor.fat = "11"
        editor.carbs = "72"

        let result = try editor.makeDraft()

        XCTAssertEqual(result.calories, 500)
        XCTAssertEqual(result.proteinGrams, 15)
        XCTAssertEqual(result.fatGrams, 11)
        XCTAssertEqual(result.carbsGrams, 72)
    }

    func testNutritionFieldsCanBeEditedIndependently() throws {
        let draft = try MealDraft(
            dishName: "Суп",
            estimatedWeightGrams: 300,
            calories: 250,
            proteinGrams: 12,
            fatGrams: 8,
            carbsGrams: 24
        )
        var editor = MealDraftEditorState(draft: draft)
        editor.calories = "80"
        editor.protein = "90"
        editor.weight = "120"

        let editedDraft = try editor.makeDraft()
        let savedMeal = try MealEntryFactory.makeTextAIEntry(
            from: editedDraft,
            mealType: .lunch,
            consumedAt: .now,
            providerName: "Test"
        )

        XCTAssertEqual(savedMeal.calories, 80)
        XCTAssertEqual(savedMeal.protein, 90)
        XCTAssertEqual(savedMeal.estimatedWeight, 120)
    }

    func testEmptyOptionalNutritionAndZeroCaloriesRemainValidCases() throws {
        let noCalories = try MealDraft(dishName: "Вода")
        XCTAssertThrowsError(try MealEntryFactory.makeTextAIEntry(
            from: noCalories,
            mealType: .snack,
            consumedAt: .now,
            providerName: "Test"
        )) { error in
            XCTAssertEqual(error as? MealDraftError, .missingCalories)
        }

        let zeroCalories = try MealDraft(dishName: "Вода", calories: 0)
        let savedMeal = try MealEntryFactory.makeTextAIEntry(
            from: zeroCalories,
            mealType: .snack,
            consumedAt: .now,
            providerName: "Test"
        )

        XCTAssertEqual(savedMeal.calories, 0)
        XCTAssertEqual(savedMeal.protein, 0)
        XCTAssertEqual(savedMeal.fat, 0)
        XCTAssertEqual(savedMeal.carbs, 0)
        XCTAssertNil(savedMeal.estimatedWeight)
    }

    func testIncompleteComponentKeepsTopLevelEstimateUntilAllValuesAreKnown() throws {
        let draft = try MealDraft(
            dishName: "Суп",
            calories: 250,
            proteinGrams: 12,
            fatGrams: 8,
            carbsGrams: 24,
            components: [MealComponentDraft(name: "Овощи", calories: 100)]
        )
        let editor = MealDraftEditorState(draft: draft)

        let result = try editor.makeDraft()

        XCTAssertEqual(result.calories, 250)
        XCTAssertEqual(result.proteinGrams, 12)
        XCTAssertEqual(result.fatGrams, 8)
        XCTAssertEqual(result.carbsGrams, 24)
    }

    func testEditorReportsTheSpecificLimitForOutOfRangeNutrition() throws {
        let draft = try MealDraft(
            dishName: "Суп",
            calories: 250,
            components: [MealComponentDraft(name: "Овощи", fatGrams: 8)]
        )
        var editor = MealDraftEditorState(draft: draft)
        editor.calories = "10000"

        XCTAssertThrowsError(try editor.makeDraft()) { error in
            XCTAssertEqual(
                error as? MealDraftError,
                .invalidNutritionValue(field: "калорий", rule: .mealCalories)
            )
            XCTAssertEqual(
                error.localizedDescription,
                AppLocalization.invalidValue(field: "калорий", rule: .mealCalories)
            )
        }

        editor.calories = "250"
        editor.components[0].fatGrams = "1001"

        XCTAssertThrowsError(try editor.makeDraft()) { error in
            XCTAssertEqual(
                error as? MealDraftError,
                .invalidNutritionValue(field: "жиров компонента", rule: .mealMacroGrams)
            )
            XCTAssertEqual(
                error.localizedDescription,
                AppLocalization.invalidValue(field: "жиров компонента", rule: .mealMacroGrams)
            )
        }
    }

    func testAmbiguousNumbersIdentifyTheMealFieldAndComponent() throws {
        guard AppLanguage.current == .english else {
            throw XCTSkip("Ambiguous comma input is rejected in the English interface")
        }

        let draft = try MealDraft(
            dishName: "Обед",
            calories: 300,
            components: [MealComponentDraft(name: "Рис"), MealComponentDraft(name: "Соус")]
        )
        var editor = MealDraftEditorState(draft: draft)
        editor.components[1].calories = "1,234"

        XCTAssertThrowsError(try editor.makeDraft()) { error in
            XCTAssertEqual(
                error as? MealDraftError,
                .ambiguousNumber(field: "калорий компонента", componentNumber: 2, componentName: "Соус")
            )
            XCTAssertTrue(error.localizedDescription.contains("Соус"))
            XCTAssertTrue(error.localizedDescription.contains("#2") || error.localizedDescription.contains("№2"))
            XCTAssertTrue(error.localizedDescription.contains(AppLocalization.localizedField("калорий компонента")))
        }

        editor.components[1].calories = "1234"
        editor.calories = "1,234"

        XCTAssertThrowsError(try editor.makeDraft()) { error in
            XCTAssertEqual(
                error as? MealDraftError,
                .ambiguousNumber(field: "калорий", componentNumber: nil, componentName: nil)
            )
            XCTAssertTrue(error.localizedDescription.contains(AppLocalization.localizedField("калорий")))
        }
    }

    func testFactoryRejectsDraftMutatedAfterItsInitialValidation() throws {
        var draft = try MealDraft(dishName: "Суп", calories: 250)
        draft.calories = 10_000

        XCTAssertThrowsError(try MealEntryFactory.makeTextAIEntry(
            from: draft,
            mealType: .lunch,
            consumedAt: .now,
            providerName: "Apple Intelligence"
        )) { error in
            XCTAssertEqual(
                error as? MealDraftError,
                .invalidNutritionValue(field: "калорий", rule: .mealCalories)
            )
            XCTAssertEqual(
                error.localizedDescription,
                AppLocalization.invalidValue(field: "калорий", rule: .mealCalories)
            )
        }
    }
}

final class GeminiProviderTests: XCTestCase {
    func testProviderSendsImagePromptAndStructuredResponseConfiguration() async throws {
        let modelJSON = """
        {"schema_version":1,"dish_name":"Салат","estimated_weight_grams":null,"calories":120,"protein_grams":null,"fat_grams":null,"carbs_grams":null,"components":[],"confidence":"low","uncertainties":["Размер порции неизвестен"],"notes":""}
        """
        let responseObject: [String: Any] = [
            "candidates": [[
                "content": [
                    "parts": [
                        ["thought": true, "text": "internal reasoning that must not be parsed"],
                        ["text": modelJSON]
                    ]
                ]
            ]]
        ]
        let responseData = try JSONSerialization.data(withJSONObject: responseObject)
        let transport = RecordingHTTPTransport(
            data: responseData,
            statusCode: 200
        )
        let provider = GeminiProvider(
            apiKeyStore: StubAPIKeyStore(value: "test-key"),
            httpTransport: transport,
            endpointBaseURL: URL(string: "https://example.com/v1beta")!,
            language: .russian
        )

        let draft = try await provider.analyzeMealPhoto(
            data: Data([0xFF, 0xD8, 0xFF, 0x00]),
            mimeType: "image/jpeg"
        )

        XCTAssertEqual(draft.dishName, "Салат")
        XCTAssertEqual(draft.calories, 120)
        XCTAssertEqual(transport.lastRequest?.value(forHTTPHeaderField: "x-goog-api-key"), "test-key")
        XCTAssertNil(transport.lastRequest?.url?.query)

        let body = try XCTUnwrap(transport.lastRequest?.httpBody)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let contents = try XCTUnwrap(object["contents"] as? [[String: Any]])
        let parts = try XCTUnwrap(contents.first?["parts"] as? [[String: Any]])
        let inlinePart = try XCTUnwrap(parts.first { $0["inline_data"] != nil })
        let inlineData = try XCTUnwrap(inlinePart["inline_data"] as? [String: Any])
        XCTAssertEqual(inlineData["mime_type"] as? String, "image/jpeg")
        XCTAssertEqual(inlineData["data"] as? String, Data([0xFF, 0xD8, 0xFF, 0x00]).base64EncodedString())
        let promptPart = try XCTUnwrap(parts.first { $0["text"] != nil })
        XCTAssertTrue((promptPart["text"] as? String)?.contains("только один JSON-объект") == true)

        let generationConfig = try XCTUnwrap(object["generationConfig"] as? [String: Any])
        XCTAssertEqual(generationConfig["responseMimeType"] as? String, "application/json")
        XCTAssertEqual((generationConfig["temperature"] as? NSNumber)?.doubleValue, 0)
        let thinkingConfig = try XCTUnwrap(generationConfig["thinkingConfig"] as? [String: Any])
        XCTAssertEqual(thinkingConfig["includeThoughts"] as? Bool, false)
        XCTAssertEqual(thinkingConfig["thinkingLevel"] as? String, "low")
        let schema = try XCTUnwrap(generationConfig["responseJsonSchema"] as? [String: Any])
        XCTAssertEqual(schema["additionalProperties"] as? Bool, false)
    }

    func testProviderSendsTextDescriptionWithoutImagePart() async throws {
        let modelJSON = """
        {"schema_version":1,"dish_name":"Гречка с яйцами","estimated_weight_grams":350,"calories":520,"protein_grams":24,"fat_grams":20,"carbs_grams":58,"components":[],"confidence":"medium","uncertainties":[],"notes":"Размер яиц и количество масла приблизительны."}
        """
        let responseObject: [String: Any] = [
            "candidates": [[
                "content": ["parts": [["text": modelJSON]]]
            ]]
        ]
        let transport = RecordingHTTPTransport(
            data: try JSONSerialization.data(withJSONObject: responseObject),
            statusCode: 200
        )
        let provider = GeminiProvider(
            apiKeyStore: StubAPIKeyStore(value: "test-key"),
            httpTransport: transport,
            endpointBaseURL: URL(string: "https://example.com/v1beta")!,
            language: .russian
        )

        let draft = try await provider.analyzeMealDescription(text: "200 г гречки, два яйца и немного масла")

        XCTAssertEqual(draft.dishName, "Гречка с яйцами")
        XCTAssertEqual(draft.calories, 520)
        let body = try XCTUnwrap(transport.lastRequest?.httpBody)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let contents = try XCTUnwrap(object["contents"] as? [[String: Any]])
        let parts = try XCTUnwrap(contents.first?["parts"] as? [[String: Any]])
        XCTAssertEqual(parts.count, 1)
        let textPart = try XCTUnwrap(parts.first?["text"] as? String)
        XCTAssertTrue(textPart.contains("200 г гречки, два яйца и немного масла"))
        XCTAssertNil(parts.first?["inline_data"])
    }

    func testProviderRejectsBlankDescriptionBeforeNetworkRequest() async throws {
        let transport = RecordingHTTPTransport(data: Data(), statusCode: 200)
        let provider = GeminiProvider(
            apiKeyStore: StubAPIKeyStore(value: "test-key"),
            httpTransport: transport,
            endpointBaseURL: URL(string: "https://example.com/v1beta")!
        )

        do {
            _ = try await provider.analyzeMealDescription(text: "   ")
            XCTFail("Blank descriptions should be rejected")
        } catch let error as AIProviderError {
            XCTAssertEqual(error, .invalidDescription)
        }
        XCTAssertNil(transport.lastRequest)
    }

    func testProviderSurfacesGeminiRequestErrorMessage() async throws {
        let responseJSON = """
        {"error":{"message":"Invalid JSON payload received."}}
        """
        let provider = GeminiProvider(
            apiKeyStore: StubAPIKeyStore(value: "test-key"),
            httpTransport: RecordingHTTPTransport(data: Data(responseJSON.utf8), statusCode: 400),
            endpointBaseURL: URL(string: "https://example.com/v1beta")!
        )

        do {
            _ = try await provider.analyzeMealPhoto(data: Data([0xFF, 0xD8, 0xFF]), mimeType: "image/jpeg")
            XCTFail("HTTP errors should be surfaced")
        } catch let error as AIProviderError {
            XCTAssertEqual(
                error,
                .requestFailed(statusCode: 400, message: "Invalid JSON payload received.")
            )
        }
    }

    func testProviderRejectsNonContractResponse() async throws {
        let responseJSON = """
        {"candidates":[{"content":{"parts":[{"text":"not json"}]}}]}
        """
        let provider = GeminiProvider(
            apiKeyStore: StubAPIKeyStore(value: "test-key"),
            httpTransport: RecordingHTTPTransport(data: Data(responseJSON.utf8), statusCode: 200),
            endpointBaseURL: URL(string: "https://example.com/v1beta")!
        )

        do {
            _ = try await provider.analyzeMealPhoto(data: Data([0xFF, 0xD8, 0xFF]), mimeType: "image/jpeg")
            XCTFail("Malformed model output should be rejected")
        } catch let error as AIProviderError {
            XCTAssertEqual(error, .responseDecodingFailed)
        }
    }
}

final class KeychainStoreTests: XCTestCase {
    func testKeychainRoundTrip() throws {
        let store = KeychainStore(
            service: "com.example.FoodieLocal.tests.\(UUID().uuidString)",
            account: "test-key"
        )
        defer { try? store.delete() }

        XCTAssertNil(try store.read())
        try store.save("round-trip-test")
        XCTAssertEqual(try store.read(), "round-trip-test")
        try store.delete()
        XCTAssertNil(try store.read())
    }
}

@MainActor
final class MealDeletionTests: XCTestCase {
    func testDeletingMealRemovesItsSavedPhoto() throws {
        let container = try ModelContainer(
            for: Schema([MealEntry.self, FoodComponent.self, DailyGoals.self]),
            configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
        )
        let rootURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("FoodieLocalMealDeletion-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: rootURL) }
        let photoStore = MealPhotoStore(rootURL: rootURL)
        let relativePath = try photoStore.save(data: Data([0xFF, 0xD8, 0xFF]), mimeType: "image/jpeg")
        let photoURL = rootURL.appendingPathComponent(relativePath)
        let meal = MealEntry(
            name: "Photo meal",
            mealType: .lunch,
            calories: 300,
            source: .photoAI,
            imageLocalPath: relativePath
        )
        let context = container.mainContext
        context.insert(meal)
        try context.save()

        let result = try MealEntryDeletion.delete(meal, in: context, photoStore: photoStore)

        XCTAssertEqual(result, .deleted)
        XCTAssertTrue(try context.fetch(FetchDescriptor<MealEntry>()).isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: photoURL.path))
    }

    func testDeletingMealWithoutPhotoSucceeds() throws {
        let container = try ModelContainer(
            for: Schema([MealEntry.self, FoodComponent.self, DailyGoals.self]),
            configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
        )
        let meal = MealEntry(name: "Manual meal", mealType: .lunch, calories: 300)
        let context = container.mainContext
        context.insert(meal)
        try context.save()

        let result = try MealEntryDeletion.delete(meal, in: context)

        XCTAssertEqual(result, .deleted)
        XCTAssertTrue(try context.fetch(FetchDescriptor<MealEntry>()).isEmpty)
    }
}

@MainActor
final class PhotoAIMealPersistenceTests: XCTestCase {
    func testConfirmedPhotoDraftCreatesPhotoAIMealAndComponent() throws {
        let container = try ModelContainer(
            for: Schema([MealEntry.self, FoodComponent.self, DailyGoals.self]),
            configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
        )
        let draft = try MealDraft(
            dishName: "Курица с рисом",
            estimatedWeightGrams: 420,
            calories: 670,
            proteinGrams: 48,
            fatGrams: 20,
            carbsGrams: 72,
            components: [
                MealComponentDraft(
                    name: "Курица",
                    estimatedGrams: 180,
                    calories: 300,
                    proteinGrams: 40,
                    fatGrams: 10,
                    carbsGrams: 0
                )
            ],
            confidence: .medium,
            notes: "Проверить размер порции"
        )

        let meal = try MealEntryFactory.makePhotoAIEntry(
            from: draft,
            mealType: .lunch,
            consumedAt: Date(timeIntervalSince1970: 1_000),
            imageLocalPath: "MealPhotos/test.jpg",
            providerName: "Gemini 3.5 Flash-Lite"
        )
        let context = container.mainContext
        context.insert(meal)
        try context.save()

        let meals = try context.fetch(FetchDescriptor<MealEntry>())
        let savedMeal = try XCTUnwrap(meals.first)
        XCTAssertEqual(savedMeal.source, .photoAI)
        XCTAssertEqual(savedMeal.aiProvider, "Gemini 3.5 Flash-Lite")
        XCTAssertEqual(savedMeal.imageLocalPath, "MealPhotos/test.jpg")
        XCTAssertEqual(savedMeal.components.first?.name, "Курица")
        XCTAssertEqual(savedMeal.components.first?.meal?.id, savedMeal.id)
    }

    func testConfirmedTextDraftCreatesTextAIMealWithoutPhoto() throws {
        let container = try ModelContainer(
            for: Schema([MealEntry.self, FoodComponent.self, DailyGoals.self]),
            configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
        )
        let draft = try MealDraft(
            dishName: "Гречка с яйцами",
            estimatedWeightGrams: 350,
            calories: 520,
            proteinGrams: 24,
            fatGrams: 20,
            carbsGrams: 58,
            components: [
                MealComponentDraft(
                    name: "Гречка",
                    estimatedGrams: 200,
                    calories: 220,
                    proteinGrams: 8,
                    fatGrams: 2,
                    carbsGrams: 40
                ),
                MealComponentDraft(
                    name: "Яйца",
                    estimatedGrams: 150,
                    calories: 300,
                    proteinGrams: 16,
                    fatGrams: 18,
                    carbsGrams: 2
                )
            ],
            confidence: .medium,
            notes: "Количество масла приблизительно"
        )

        let meal = try MealEntryFactory.makeTextAIEntry(
            from: draft,
            mealType: .breakfast,
            consumedAt: Date(timeIntervalSince1970: 2_000),
            providerName: "Gemini 3.5 Flash-Lite"
        )
        let context = container.mainContext
        context.insert(meal)
        try context.save()

        let savedMeal = try XCTUnwrap(context.fetch(FetchDescriptor<MealEntry>()).first)
        XCTAssertEqual(savedMeal.source, .textAI)
        XCTAssertEqual(savedMeal.aiProvider, "Gemini 3.5 Flash-Lite")
        XCTAssertNil(savedMeal.imageLocalPath)
        XCTAssertEqual(savedMeal.components.map(\.name).sorted(), ["Гречка", "Яйца"])
        XCTAssertEqual(savedMeal.components.first?.meal?.id, savedMeal.id)
    }

    func testMealPhotoStoreWritesAndRemovesLocalPhoto() throws {
        let rootURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("FoodieLocalPhotoStore-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: rootURL) }
        let store = MealPhotoStore(rootURL: rootURL)

        let relativePath = try store.save(data: Data([0xFF, 0xD8, 0xFF]), mimeType: "image/jpeg")
        let photoURL = rootURL.appendingPathComponent(relativePath)
        XCTAssertTrue(FileManager.default.fileExists(atPath: photoURL.path))

        try store.remove(relativePath: relativePath)
        XCTAssertFalse(FileManager.default.fileExists(atPath: photoURL.path))
    }

    func testMealPhotoStoreDoesNotWriteWhenPhotoSavingIsDisabled() throws {
        let rootURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("FoodieLocalPhotoStore-disabled-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: rootURL) }
        let store = MealPhotoStore(rootURL: rootURL)

        let path = try store.saveIfEnabled(
            data: Data([0xFF, 0xD8, 0xFF]),
            mimeType: "image/jpeg",
            enabled: false
        )

        XCTAssertNil(path)
        XCTAssertFalse(FileManager.default.fileExists(atPath: rootURL.appendingPathComponent("MealPhotos").path))
    }
}

private struct StubAPIKeyStore: APIKeyStore {
    let value: String?

    func read() throws -> String? { value }
    func save(_ value: String) throws {}
    func delete() throws {}
}

private final class RecordingHTTPTransport: AIHTTPTransport {
    let data: Data
    let statusCode: Int
    private(set) var lastRequest: URLRequest?

    init(data: Data, statusCode: Int) {
        self.data = data
        self.statusCode = statusCode
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        lastRequest = request
        let response = HTTPURLResponse(
            url: request.url ?? URL(string: "https://example.com")!,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: nil
        )!
        return (data, response)
    }
}

#if os(macOS)
import AppKit
import SwiftUI

@MainActor
final class ScreenshotGeneratorTests: XCTestCase {
    func testGenerateWeek10Screenshots() throws {
        let outputDir = URL(fileURLWithPath: "/Users/shorek/Study/swift_project_food/FoodieLocal_Week10_Screenshots")
        try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let schema = Schema([
            MealEntry.self,
            FoodComponent.self,
            DailyGoals.self
        ])
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext
        context.insert(DailyGoals())

        let today = Date.now
        let calendar = Calendar.current
        let meal1 = MealEntry(
            consumedAt: calendar.date(bySettingHour: 9, minute: 0, second: 0, of: today) ?? today,
            name: "Омлет с овощами",
            mealType: .breakfast,
            calories: 420,
            protein: 28,
            fat: 25,
            carbs: 18,
            estimatedWeight: 280,
            source: .manual,
            components: [FoodComponent(name: "Омлет с овощами", estimatedGrams: 280, calories: 420, protein: 28, fat: 25, carbs: 18)]
        )
        let meal2 = MealEntry(
            consumedAt: calendar.date(bySettingHour: 13, minute: 30, second: 0, of: today) ?? today,
            name: "Курица с рисом",
            mealType: .lunch,
            calories: 670,
            protein: 48,
            fat: 20,
            carbs: 72,
            estimatedWeight: 420,
            source: .manual,
            components: [FoodComponent(name: "Курица с рисом", estimatedGrams: 420, calories: 670, protein: 48, fat: 20, carbs: 72)]
        )
        let meal3 = MealEntry(
            consumedAt: calendar.date(bySettingHour: 19, minute: 0, second: 0, of: today) ?? today,
            name: "Лосось с салатом",
            mealType: .dinner,
            calories: 520,
            protein: 38,
            fat: 26,
            carbs: 14,
            estimatedWeight: 350,
            source: .manual,
            components: [FoodComponent(name: "Лосось с салатом", estimatedGrams: 350, calories: 520, protein: 38, fat: 26, carbs: 14)]
        )
        let meal4 = MealEntry(
            consumedAt: calendar.date(bySettingHour: 16, minute: 15, second: 0, of: today) ?? today,
            name: "Греческий йогурт с ягодами",
            mealType: .snack,
            calories: 210,
            protein: 15,
            fat: 5,
            carbs: 22,
            estimatedWeight: 200,
            source: .manual,
            components: [FoodComponent(name: "Греческий йогурт с ягодами", estimatedGrams: 200, calories: 210, protein: 15, fat: 5, carbs: 22)]
        )

        context.insert(meal1)
        context.insert(meal2)
        context.insert(meal3)
        context.insert(meal4)
        try context.save()

        // Verify count
        let count = try context.fetchCount(FetchDescriptor<MealEntry>())
        XCTAssertGreaterThanOrEqual(count, 3)

        // 01_TodayView.png
        let todayView = TodayView()
            .environmentObject(DayMealTransferClipboard())
            .frame(width: 390, height: 780)
            .background(Color(nsColor: .windowBackgroundColor))
            .modelContainer(container)
        try renderView(todayView, size: CGSize(width: 390, height: 780), to: outputDir.appendingPathComponent("01_TodayView.png"))

        // 02_MealDetailView.png
        let detailView = NavigationStack {
            MealDetailView(entry: meal1)
        }
        .frame(width: 390, height: 680)
        .background(Color(nsColor: .windowBackgroundColor))
        .modelContainer(container)
        try renderView(detailView, size: CGSize(width: 390, height: 680), to: outputDir.appendingPathComponent("02_MealDetailView.png"))

        // 03_BeforeTap.png
        try renderView(todayView, size: CGSize(width: 390, height: 780), to: outputDir.appendingPathComponent("03_BeforeTap.png"))

        // 04_AfterTap.png
        let addSheet = AddMealSheet(targetDate: today)
            .frame(width: 390, height: 680)
            .background(Color(nsColor: .windowBackgroundColor))
            .modelContainer(container)
        try renderView(addSheet, size: CGSize(width: 390, height: 680), to: outputDir.appendingPathComponent("04_AfterTap.png"))

        // 05_ManualMealView.png
        let manualView = ManualMealView(
            targetDate: today,
            initialName: "Лосось с салатом",
            initialWeight: "350",
            initialCalories: "520",
            initialProtein: "38",
            initialFat: "26",
            initialCarbs: "14",
            initialMealType: .dinner
        )
        .frame(width: 390, height: 680)
        .background(Color(nsColor: .windowBackgroundColor))
        .modelContainer(container)
        try renderView(manualView, size: CGSize(width: 390, height: 680), to: outputDir.appendingPathComponent("05_ManualMealView.png"))

        // 06_ValidationError.png
        let validationView = ManualMealView(
            targetDate: today,
            initialName: "",
            initialWeight: "250",
            initialCalories: "380",
            initialProtein: "20",
            initialFat: "15",
            initialCarbs: "40",
            initialMealType: .lunch,
            initialValidationMessage: "Введите название блюда."
        )
        .frame(width: 390, height: 680)
        .background(Color(nsColor: .windowBackgroundColor))
        .modelContainer(container)
        try renderView(validationView, size: CGSize(width: 390, height: 680), to: outputDir.appendingPathComponent("06_ValidationError.png"))

        // Additional checks: Long dish title & deletion
        let longNamedMeal = MealEntry(
            consumedAt: today,
            name: "Запечённый норвежский лосось на гриле со спаржей, киноа и лимонно-горчичным соусом шеф-повара",
            mealType: .dinner,
            calories: 620,
            protein: 42,
            fat: 28,
            carbs: 35
        )
        context.insert(longNamedMeal)
        try context.save()
        XCTAssertGreaterThan(longNamedMeal.name.count, 40)

        // Deletion test
        let deleteResult = try MealEntryDeletion.delete(longNamedMeal, in: context)
        XCTAssertEqual(deleteResult, .deleted)
        try context.save()
    }

    func testGenerateWeek11Screenshots() throws {
        let projectRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let outputDir = projectRoot.appendingPathComponent("Week11_Submission/Screenshots", isDirectory: true)
        try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let schema = Schema([
            MealEntry.self,
            FoodComponent.self,
            DailyGoals.self
        ])
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext
        context.insert(DailyGoals())

        let today = Date.now
        let calendar = Calendar.current
        let meal1 = MealEntry(
            consumedAt: calendar.date(bySettingHour: 9, minute: 0, second: 0, of: today) ?? today,
            name: "Омлет с овощами",
            mealType: .breakfast,
            calories: 420,
            protein: 28,
            fat: 25,
            carbs: 18,
            estimatedWeight: 280,
            source: .manual,
            components: [FoodComponent(name: "Омлет с овощами", estimatedGrams: 280, calories: 420, protein: 28, fat: 25, carbs: 18)]
        )
        let meal2 = MealEntry(
            consumedAt: calendar.date(bySettingHour: 13, minute: 30, second: 0, of: today) ?? today,
            name: "Курица с рисом",
            mealType: .lunch,
            calories: 670,
            protein: 48,
            fat: 20,
            carbs: 72,
            estimatedWeight: 420,
            source: .manual,
            components: [FoodComponent(name: "Курица с рисом", estimatedGrams: 420, calories: 670, protein: 48, fat: 20, carbs: 72)]
        )
        let meal3 = MealEntry(
            consumedAt: calendar.date(bySettingHour: 19, minute: 0, second: 0, of: today) ?? today,
            name: "Лосось с овощным салатом и картофелем",
            mealType: .dinner,
            calories: 510,
            protein: 38,
            fat: 32,
            carbs: 16,
            estimatedWeight: 350,
            source: .manual,
            components: [FoodComponent(name: "Лосось с овощным салатом и картофелем", estimatedGrams: 350, calories: 510, protein: 38, fat: 32, carbs: 16)]
        )
        context.insert(meal1)
        context.insert(meal2)
        context.insert(meal3)
        try context.save()

        let size = CGSize(width: 390, height: 780)
        let beforeView = TodayView()
            .environmentObject(DayMealTransferClipboard())
            .frame(width: size.width, height: size.height)
            .background(Color(nsColor: .windowBackgroundColor))
            .modelContainer(container)
        try renderView(beforeView, size: size, to: outputDir.appendingPathComponent("01_Diary_Before.png"))

        let addSheet = AddMealSheet(targetDate: today)
            .frame(width: size.width, height: size.height)
            .background(Color(nsColor: .windowBackgroundColor))
            .modelContainer(container)
        try renderView(addSheet, size: size, to: outputDir.appendingPathComponent("02_AddMeal_Menu.png"))

        let emptyManualView = ManualMealView(targetDate: today)
            .frame(width: size.width, height: size.height)
            .background(Color(nsColor: .windowBackgroundColor))
            .modelContainer(container)
        try renderView(emptyManualView, size: size, to: outputDir.appendingPathComponent("03_Empty_Form_Disabled_Save.png"))

        let filledManualView = ManualMealView(
            targetDate: today,
            initialName: "Овсянка с бананом",
            initialWeight: "250",
            initialCalories: "350",
            initialProtein: "12",
            initialFat: "8",
            initialCarbs: "57",
            initialMealType: .breakfast
        )
        .frame(width: size.width, height: size.height)
        .background(Color(nsColor: .windowBackgroundColor))
        .modelContainer(container)
        try renderView(filledManualView, size: size, to: outputDir.appendingPathComponent("04_Filled_Form.png"))
        try renderView(filledManualView, size: size, scrollToBottom: true, to: outputDir.appendingPathComponent("04_Filled_Form_Nutrition.png"))

        let oatmealMeal = MealEntry(
            consumedAt: today,
            name: "Овсянка с бананом",
            mealType: .breakfast,
            calories: 350,
            protein: 12,
            fat: 8,
            carbs: 57,
            estimatedWeight: 250,
            source: .manual,
            components: [FoodComponent(name: "Овсянка с бананом", estimatedGrams: 250, calories: 350, protein: 12, fat: 8, carbs: 57)]
        )
        var simulatedWeek11Meals: [MealEntry] = []
        simulatedWeek11Meals.append(oatmealMeal)

        let afterView = TodayView(initialWeek11Meals: simulatedWeek11Meals)
            .environmentObject(DayMealTransferClipboard())
            .frame(width: size.width, height: size.height)
            .background(Color(nsColor: .windowBackgroundColor))
            .modelContainer(container)
        try renderView(afterView, size: size, to: outputDir.appendingPathComponent("06_Diary_After.png"))

        let detailView = NavigationStack {
            MealDetailView(entry: oatmealMeal)
        }
        .frame(width: size.width, height: size.height)
        .background(Color(nsColor: .windowBackgroundColor))
        .modelContainer(container)
        try renderView(detailView, size: size, to: outputDir.appendingPathComponent("07_Meal_Detail.png"))

        try renderView(afterView, size: size, to: outputDir.appendingPathComponent("08_Diary_After_Cancel.png"))
        try renderView(beforeView, size: size, to: outputDir.appendingPathComponent("09_Diary_After_Relaunch.png"))
    }

    private func renderView(_ view: some View, size: CGSize, scrollToBottom: Bool = false, to fileURL: URL) throws {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: size.width, height: size.height),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        let hostingView = NSHostingView(rootView: view)
        hostingView.frame = NSRect(x: 0, y: 0, width: size.width, height: size.height)
        window.contentView = hostingView
        window.layoutIfNeeded()
        hostingView.layoutSubtreeIfNeeded()

        if scrollToBottom {
            func findScrollViews(in view: NSView) -> [NSScrollView] {
                var result: [NSScrollView] = []
                if let sv = view as? NSScrollView { result.append(sv) }
                for sub in view.subviews { result.append(contentsOf: findScrollViews(in: sub)) }
                return result
            }
            for sv in findScrollViews(in: hostingView) {
                if let doc = sv.documentView {
                    let maxY = max(0, doc.bounds.height - sv.contentView.bounds.height)
                    sv.contentView.scroll(to: NSPoint(x: 0, y: maxY))
                    sv.reflectScrolledClipView(sv.contentView)
                }
            }
            window.layoutIfNeeded()
            hostingView.layoutSubtreeIfNeeded()
        }

        guard let rep = hostingView.bitmapImageRepForCachingDisplay(in: hostingView.bounds) else {
            XCTFail("Could not create bitmap for \(fileURL.lastPathComponent)")
            return
        }
        hostingView.cacheDisplay(in: hostingView.bounds, to: rep)
        guard let pngData = rep.representation(using: .png, properties: [:]) else {
            XCTFail("Could not create PNG for \(fileURL.lastPathComponent)")
            return
        }
        try pngData.write(to: fileURL)
    }
}
#endif
