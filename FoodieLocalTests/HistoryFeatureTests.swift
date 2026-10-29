import Foundation
import SwiftData
@testable import FoodieLocal
import XCTest

@MainActor
final class HistoryFeatureTests: XCTestCase {
    func testUpdatedGoalsPreserveEditedFieldsAndRefreshUnchangedFields() {
        XCTAssertEqual(SettingsView.updatedGoalText("2100", previous: 2100, current: 1800), "1800")
        XCTAssertEqual(SettingsView.updatedGoalText("2200", previous: 2100, current: 1800), "2200")
        XCTAssertEqual(SettingsView.updatedGoalText("", previous: 2100, current: 1800), "")
    }

    func testOnlyAComponentMatchingTheWholeMealIsAMirror() {
        let component = FoodComponent(name: "Рис", estimatedGrams: 100, calories: 130, protein: 3, fat: 1, carbs: 28)
        let meal = MealEntry(
            name: "Рис", mealType: .lunch, calories: 130, protein: 3,
            fat: 1, carbs: 28, estimatedWeight: 100, components: [component]
        )

        XCTAssertTrue(component.isMirror(of: meal))
        component.name = "Крупа"
        XCTAssertFalse(component.isMirror(of: meal))
        component.name = "Рис"
        component.calories = 120
        XCTAssertFalse(component.isMirror(of: meal))
    }

    func testMealDetailRefreshesExternalChangesWithoutDiscardingLocalEdits() {
        let originalDate = Date(timeIntervalSince1970: 1_000)
        let meal = MealEntry(
            consumedAt: originalDate, name: "Обед", mealType: .lunch,
            calories: 200, protein: 10, fat: 5, carbs: 20
        )
        var previous = MealDetailEditorState(entry: meal)
        var form = previous
        form.update("Мой обед", for: \.name, previousValue: previous.name, currentValue: previous.name)
        form.update("7", for: \.fat, previousValue: previous.fat, currentValue: previous.fat)

        meal.name = "Другой обед"
        meal.calories = 500
        meal.protein = 25
        meal.fat = 9
        meal.estimatedWeight = 150
        meal.mealType = .dinner
        meal.consumedAt = originalDate.addingTimeInterval(3_600)
        let current = MealDetailEditorState(entry: meal)
        form.refreshUneditedFields(from: &previous, to: current)

        XCTAssertEqual(form.name, "Мой обед")
        XCTAssertEqual(form.calories, "500")
        XCTAssertEqual(form.protein, "25")
        XCTAssertEqual(form.fat, "7")
        XCTAssertEqual(form.weight, "150")
        XCTAssertEqual(form.mealType, .dinner)
        XCTAssertEqual(form.consumedAt, meal.consumedAt)
        XCTAssertTrue(form.hasConflictingChanges(from: previous, to: current))

        meal.calories = 600
        let latest = MealDetailEditorState(entry: meal)
        form.refreshUneditedFields(from: &previous, to: latest)
        XCTAssertEqual(form.calories, "600")
        XCTAssertEqual(form.name, "Мой обед")
        XCTAssertTrue(form.hasConflictingChanges(from: previous, to: latest))

        form.update(latest.name, for: \.name, previousValue: previous.name, currentValue: latest.name)
        form.update(latest.fat, for: \.fat, previousValue: previous.fat, currentValue: latest.fat)
        form.refreshUneditedFields(from: &previous, to: latest)
        XCTAssertFalse(form.hasConflictingChanges(from: previous, to: latest))
    }

    func testMealDetailDoesNotFlagChangesToDifferentFieldsAsConflicts() {
        let meal = MealEntry(name: "Обед", mealType: .lunch, calories: 200)
        var previous = MealDetailEditorState(entry: meal)
        var form = previous
        form.update("Мой обед", for: \.name, previousValue: previous.name, currentValue: previous.name)
        meal.calories = 500
        let current = MealDetailEditorState(entry: meal)

        form.refreshUneditedFields(from: &previous, to: current)

        XCTAssertEqual(form.name, "Мой обед")
        XCTAssertEqual(form.calories, "500")
        XCTAssertFalse(form.hasConflictingChanges(from: previous, to: current))
    }

    func testMealDetailKeepsAnExplicitReturnToTheOriginalValueAfterConflict() {
        let meal = MealEntry(name: "Обед", mealType: .lunch, calories: 200)
        var previous = MealDetailEditorState(entry: meal)
        var form = previous
        form.update("300", for: \.calories, previousValue: previous.calories, currentValue: previous.calories)
        meal.calories = 500
        let current = MealDetailEditorState(entry: meal)
        form.refreshUneditedFields(from: &previous, to: current)

        form.update("200", for: \.calories, previousValue: previous.calories, currentValue: current.calories)
        form.refreshUneditedFields(from: &previous, to: current)

        XCTAssertEqual(form.calories, "200")
        XCTAssertTrue(form.hasConflictingChanges(from: previous, to: current))
    }

    func testMealDetailKeepsConflictWhileTypingThroughExternalValue() {
        let meal = MealEntry(name: "Обед", mealType: .lunch, calories: 200)
        var previous = MealDetailEditorState(entry: meal)
        var form = previous
        form.update("300", for: \.calories, previousValue: previous.calories, currentValue: previous.calories)

        meal.calories = 500
        let current = MealDetailEditorState(entry: meal)
        form.refreshUneditedFields(from: &previous, to: current)

        form.update("5", for: \.calories, previousValue: previous.calories, currentValue: current.calories)
        form.update("50", for: \.calories, previousValue: previous.calories, currentValue: current.calories)
        form.update("500", for: \.calories, previousValue: previous.calories, currentValue: current.calories)
        form.update("5000", for: \.calories, previousValue: previous.calories, currentValue: current.calories)
        form.refreshUneditedFields(from: &previous, to: current)

        XCTAssertEqual(form.calories, "5000")
        XCTAssertEqual(previous.calories, "200")
        XCTAssertTrue(form.hasConflictingChanges(from: previous, to: current))
    }

    func testMealDetailRefreshesExternalValueAfterLocalEditIsReverted() {
        let meal = MealEntry(name: "Обед", mealType: .lunch, calories: 200)
        var previous = MealDetailEditorState(entry: meal)
        var form = previous
        form.update("300", for: \.calories, previousValue: previous.calories, currentValue: previous.calories)
        form.update("200", for: \.calories, previousValue: previous.calories, currentValue: previous.calories)

        meal.calories = 500
        let current = MealDetailEditorState(entry: meal)
        form.refreshUneditedFields(from: &previous, to: current)

        XCTAssertEqual(form.calories, "500")
        XCTAssertFalse(form.hasConflictingChanges(from: previous, to: current))
    }

    func testMealDetailUsesExternalRefreshAsTheBaselineForLaterLocalEdits() {
        let meal = MealEntry(name: "Обед", mealType: .lunch, calories: 200)
        var previous = MealDetailEditorState(entry: meal)
        var form = previous

        meal.calories = 500
        let firstExternalValue = MealDetailEditorState(entry: meal)
        form.refreshUneditedFields(from: &previous, to: firstExternalValue)
        form.update("300", for: \.calories, previousValue: previous.calories, currentValue: firstExternalValue.calories)
        form.update("200", for: \.calories, previousValue: previous.calories, currentValue: firstExternalValue.calories)
        form.refreshUneditedFields(from: &previous, to: firstExternalValue)

        XCTAssertEqual(form.calories, "200")
        XCTAssertFalse(form.hasConflictingChanges(from: previous, to: firstExternalValue))

        meal.calories = 600
        let latest = MealDetailEditorState(entry: meal)
        form.refreshUneditedFields(from: &previous, to: latest)

        XCTAssertEqual(form.calories, "200")
        XCTAssertTrue(form.hasConflictingChanges(from: previous, to: latest))
    }

    func testMealDetailStopsTreatingAnEditAsLocalAfterExternalValueMatchesIt() {
        let meal = MealEntry(name: "Обед", mealType: .lunch, calories: 200)
        var previous = MealDetailEditorState(entry: meal)
        var form = previous
        form.update("300", for: \.calories, previousValue: previous.calories, currentValue: previous.calories)

        meal.calories = 300
        let matchingExternalValue = MealDetailEditorState(entry: meal)
        form.refreshUneditedFields(from: &previous, to: matchingExternalValue)
        XCTAssertFalse(form.hasConflictingChanges(from: previous, to: matchingExternalValue))

        meal.calories = 400
        let latest = MealDetailEditorState(entry: meal)
        form.refreshUneditedFields(from: &previous, to: latest)

        XCTAssertEqual(form.calories, "400")
        XCTAssertFalse(form.hasConflictingChanges(from: previous, to: latest))
    }

    func testComponentNameAndWeightChangesKeepEditedMealTotals() throws {
        let component = MealComponentDraft(
            name: "Рис", estimatedGrams: 100, calories: 100,
            proteinGrams: 10, fatGrams: 5, carbsGrams: 20
        )
        let draft = try MealDraft(
            dishName: "Обед", calories: 100, proteinGrams: 10,
            fatGrams: 5, carbsGrams: 20, components: [component]
        )
        var form = MealDraftEditorState(draft: draft)
        form.calories = "150"
        form.protein = "15"

        let originalComponents = form.components
        form.components[0].name = "Коричневый рис"
        form.components[0].estimatedGrams = "120"
        form.recalculateNutritionIfNeeded(previousComponents: originalComponents)

        XCTAssertEqual(form.calories, "150")
        XCTAssertEqual(form.protein, "15")

        let renamedComponents = form.components
        form.components[0].calories = "120"
        form.recalculateNutritionIfNeeded(previousComponents: renamedComponents)

        XCTAssertEqual(form.calories, "120")
        XCTAssertEqual(form.protein, "15")

        let beforeFormatting = form.components
        form.components[0].proteinGrams = "10.0"
        form.recalculateNutritionIfNeeded(previousComponents: beforeFormatting)
        XCTAssertEqual(form.protein, "15")

        let beforeAdding = form.components
        form.components.append(.empty)
        form.recalculateNutritionIfNeeded(previousComponents: beforeAdding)
        let incompleteComponents = form.components
        form.components[1].calories = "50"
        form.recalculateNutritionIfNeeded(previousComponents: incompleteComponents)

        XCTAssertEqual(form.calories, "170")
        XCTAssertEqual(form.protein, "15")
    }

    func testRemovingAComponentPreservesManualAdjustmentsAndUnknownValues() throws {
        let draft = try MealDraft(
            dishName: "Обед", calories: 150.1, proteinGrams: 10, fatGrams: 5, carbsGrams: 60,
            components: [
                MealComponentDraft(name: "Рис", calories: 100, proteinGrams: 10, fatGrams: 5, carbsGrams: 20),
                MealComponentDraft(name: "Соус", calories: 50.1, proteinGrams: 0, carbsGrams: 40)
            ]
        )
        var form = MealDraftEditorState(draft: draft)
        form.calories = "200.3"
        form.protein = "15"
        form.fat = "7"
        form.carbs = "15"

        let previousComponents = form.components
        form.components.removeLast()
        form.recalculateNutritionIfNeeded(previousComponents: previousComponents)

        XCTAssertEqual(form.calories, "150.2")
        XCTAssertEqual(form.protein, "15")
        XCTAssertEqual(form.fat, "7")
        XCTAssertEqual(form.carbs, "15")
    }

    func testRemovingLastComponentPreservesManuallyEditedTotals() throws {
        let draft = try MealDraft(
            dishName: "Обед",
            calories: 100,
            components: [MealComponentDraft(name: "Рис", calories: 100)]
        )
        var form = MealDraftEditorState(draft: draft)
        form.calories = "150"

        let previousComponents = form.components
        form.components.removeAll()
        form.recalculateNutritionIfNeeded(previousComponents: previousComponents)

        XCTAssertTrue(form.components.isEmpty)
        XCTAssertEqual(form.calories, "150")
    }

    func testRemovingAComponentAfterInvalidNutritionSubtractsItsLastAppliedValue() throws {
        let draft = try MealDraft(
            dishName: "Обед",
            calories: 300,
            components: [
                MealComponentDraft(name: "Компонент A", calories: 200),
                MealComponentDraft(name: "Компонент B", calories: 100)
            ]
        )
        var form = MealDraftEditorState(draft: draft)
        let initialComponents = form.components
        form.components[0].calories = AppLanguage.current == .english ? "1,234" : "not a number"
        form.recalculateNutritionIfNeeded(previousComponents: initialComponents)

        XCTAssertEqual(form.calories, "300")

        let invalidComponents = form.components
        form.components.removeFirst()
        form.recalculateNutritionIfNeeded(previousComponents: invalidComponents)

        XCTAssertEqual(form.calories, "100")

        let savedDraft = try form.makeDraft()
        XCTAssertEqual(savedDraft.calories, 100)
        XCTAssertEqual(savedDraft.components.map(\.name), ["Компонент B"])
    }

    func testRemovingInvalidComponentAccountsForOtherEditsAndManualNutritionTotals() throws {
        let draft = try MealDraft(
            dishName: "Обед",
            calories: 300,
            proteinGrams: 30,
            components: [
                MealComponentDraft(name: "Компонент A", calories: 200, proteinGrams: 20),
                MealComponentDraft(name: "Компонент B", calories: 100, proteinGrams: 10)
            ]
        )
        var form = MealDraftEditorState(draft: draft)
        form.calories = "350"
        form.protein = "35"

        let initialComponents = form.components
        form.components[0].calories = AppLanguage.current == .english ? "1,234" : "not a number"
        form.components[0].proteinGrams = "not a number"
        form.recalculateNutritionIfNeeded(previousComponents: initialComponents)

        let invalidComponents = form.components
        form.components[1].calories = "200"
        form.components[1].proteinGrams = "20"
        form.recalculateNutritionIfNeeded(previousComponents: invalidComponents)

        XCTAssertEqual(form.calories, "350")
        XCTAssertEqual(form.protein, "35")

        let updatedComponents = form.components
        form.components.removeFirst()
        form.recalculateNutritionIfNeeded(previousComponents: updatedComponents)

        XCTAssertEqual(form.calories, "250")
        XCTAssertEqual(form.protein, "25")

        let savedDraft = try form.makeDraft()
        XCTAssertEqual(savedDraft.calories, 250)
        XCTAssertEqual(savedDraft.proteinGrams, 25)
        XCTAssertEqual(savedDraft.components.map(\.name), ["Компонент B"])
    }

    func testManualTotalAfterComponentChangeDoesNotReapplyThatComponentDelta() throws {
        let draft = try MealDraft(
            dishName: "Обед",
            calories: 300,
            proteinGrams: 30,
            components: [
                MealComponentDraft(name: "Компонент A", calories: 200, proteinGrams: 20),
                MealComponentDraft(name: "Компонент B", calories: 100, proteinGrams: 10)
            ]
        )
        var form = MealDraftEditorState(draft: draft)

        let initialComponents = form.components
        form.components[0].calories = AppLanguage.current == .english ? "1,234" : "not a number"
        form.components[0].proteinGrams = "not a number"
        form.recalculateNutritionIfNeeded(previousComponents: initialComponents)

        let beforeAdding = form.components
        form.components.append(.empty)
        form.recalculateNutritionIfNeeded(previousComponents: beforeAdding)

        let beforeNaming = form.components
        form.components[2].name = "Компонент C"
        form.recalculateNutritionIfNeeded(previousComponents: beforeNaming)

        let beforeCalories = form.components
        form.components[2].calories = "50"
        form.recalculateNutritionIfNeeded(previousComponents: beforeCalories)

        let beforeProtein = form.components
        form.components[2].proteinGrams = "5"
        form.recalculateNutritionIfNeeded(previousComponents: beforeProtein)

        XCTAssertEqual(form.calories, "300")
        XCTAssertEqual(form.protein, "30")
        form.calories = "350"
        form.protein = "40"

        let beforeRemoval = form.components
        form.components.removeFirst()
        form.recalculateNutritionIfNeeded(previousComponents: beforeRemoval)

        XCTAssertEqual(form.calories, "150")
        XCTAssertEqual(form.protein, "20")

        let savedDraft = try form.makeDraft()
        XCTAssertEqual(savedDraft.calories, 150)
        XCTAssertEqual(savedDraft.proteinGrams, 20)
        XCTAssertEqual(savedDraft.components.map(\.name), ["Компонент B", "Компонент C"])
        XCTAssertEqual(savedDraft.components[1].calories, 50)
        XCTAssertEqual(savedDraft.components[1].proteinGrams, 5)
    }

    func testRetypingEquivalentTotalsDoesNotAdoptDeferredComponentValues() throws {
        let draft = try MealDraft(
            dishName: "Обед",
            calories: 300,
            proteinGrams: 30,
            components: [
                MealComponentDraft(name: "Компонент A", calories: 200, proteinGrams: 20),
                MealComponentDraft(name: "Компонент B", calories: 100, proteinGrams: 10)
            ]
        )
        var form = MealDraftEditorState(draft: draft)

        let initialComponents = form.components
        form.components[0].calories = AppLanguage.current == .english ? "1,234" : "not a number"
        form.components[0].proteinGrams = "not a number"
        form.recalculateNutritionIfNeeded(previousComponents: initialComponents)

        let beforeAdding = form.components
        form.components.append(.empty)
        form.recalculateNutritionIfNeeded(previousComponents: beforeAdding)

        let beforeNaming = form.components
        form.components[2].name = "Компонент C"
        form.recalculateNutritionIfNeeded(previousComponents: beforeNaming)

        let beforeCalories = form.components
        form.components[2].calories = "50"
        form.recalculateNutritionIfNeeded(previousComponents: beforeCalories)

        let beforeProtein = form.components
        form.components[2].proteinGrams = "5"
        form.recalculateNutritionIfNeeded(previousComponents: beforeProtein)

        XCTAssertEqual(form.calories, "300")
        XCTAssertEqual(form.protein, "30")
        for value in ["", "3", "30", "300", "300.", "300.0"] {
            form.calories = value
        }
        for value in ["", "3", "30", "30.", "30.0"] {
            form.protein = value
        }
        XCTAssertEqual(form.calories, "300.0")
        XCTAssertEqual(form.protein, "30.0")

        let beforeRemoval = form.components
        form.components.removeFirst()
        form.recalculateNutritionIfNeeded(previousComponents: beforeRemoval)

        XCTAssertEqual(form.calories, "150")
        XCTAssertEqual(form.protein, "15")

        let savedDraft = try form.makeDraft()
        XCTAssertEqual(savedDraft.calories, 150)
        XCTAssertEqual(savedDraft.proteinGrams, 15)
        XCTAssertEqual(savedDraft.components.map(\.name), ["Компонент B", "Компонент C"])
        XCTAssertEqual(savedDraft.components[1].calories, 50)
        XCTAssertEqual(savedDraft.components[1].proteinGrams, 5)
    }

    func testRemovingKnownComponentDoesNotTreatUnknownRemainingNutritionAsZero() throws {
        let draft = try MealDraft(
            dishName: "Обед",
            calories: 300,
            components: [
                MealComponentDraft(name: "Компонент A", calories: 200),
                MealComponentDraft(name: "Компонент B")
            ]
        )
        var form = MealDraftEditorState(draft: draft)
        let initialComponents = form.components
        form.components[0].calories = AppLanguage.current == .english ? "1,234" : "not a number"
        form.recalculateNutritionIfNeeded(previousComponents: initialComponents)

        let invalidComponents = form.components
        form.components[1].calories = "100"
        form.recalculateNutritionIfNeeded(previousComponents: invalidComponents)

        let updatedComponents = form.components
        form.components.removeFirst()
        form.recalculateNutritionIfNeeded(previousComponents: updatedComponents)

        XCTAssertEqual(form.calories, "100")
        XCTAssertEqual(try form.makeDraft().components.first?.calories, 100)
    }

    func testDiaryFollowsTheNewDayOnlyWhenShowingThePreviousToday() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let yesterday = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 10, day: 27)))
        let today = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 10, day: 28, hour: 9)))
        let earlier = try XCTUnwrap(calendar.date(byAdding: .day, value: -2, to: yesterday))

        XCTAssertEqual(
            yesterday.foodieFollowingToday(previousToday: yesterday, now: today, calendar: calendar),
            calendar.startOfDay(for: today)
        )
        XCTAssertEqual(
            earlier.foodieFollowingToday(previousToday: yesterday, now: today, calendar: calendar),
            earlier
        )
    }

    func testStoredMealPhotoCanBeLoadedAndMissingPhotoReportsAnError() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let photoStore = MealPhotoStore(rootURL: root)
        let photo = Data([1, 2, 3, 4])

        let relativePath = try photoStore.save(data: photo, mimeType: "image/png")

        XCTAssertEqual(try photoStore.load(relativePath: relativePath), photo)
        try photoStore.remove(relativePath: relativePath)
        XCTAssertThrowsError(try photoStore.load(relativePath: relativePath))
    }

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
        XCTAssertTrue(transfer.containsSavedPhotos)
        source.imageLocalPath = nil
        XCTAssertTrue(transfer.containsSavedPhotos)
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
        let otherDate = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: sourceDate))
        let otherDayPhoto = MealEntry(
            consumedAt: otherDate, name: "Фото", mealType: .lunch, calories: 100,
            imageLocalPath: "MealPhotos/other.jpg"
        )
        let transfer = DayMealTransfer(entries: [source, otherDayPhoto], sourceDate: sourceDate, calendar: calendar)
        let empty = DayMealTransfer(entries: [], sourceDate: sourceDate, calendar: calendar)

        XCTAssertFalse(transfer.containsSavedPhotos)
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
