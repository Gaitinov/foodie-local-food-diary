import Foundation
import FoundationModels
import SwiftData
import XCTest
@testable import FoodieLocal

final class AppleIntelligenceAvailabilityTests: XCTestCase {
    func testSystemUnavailabilityMapsToActionableReasons() throws {
        guard #available(macOS 27, iOS 27, *) else { throw XCTSkip("Requires the OS 27 API") }
        let cases: [(SystemLanguageModel.Availability, AppleIntelligenceAvailability)] = [
            (.unavailable(.deviceNotEligible), .deviceNotEligible),
            (.unavailable(.appleIntelligenceNotEnabled), .intelligenceNotEnabled),
            (.unavailable(.modelNotReady), .modelNotReady)
        ]
        for (systemStatus, expected) in cases {
            let result = AppleIntelligenceAvailability(
                systemAvailability: systemStatus,
                supportsImages: true, supportsStructuredOutput: true, supportsEnglish: true
            )
            XCTAssertEqual(result, expected)
            XCTAssertFalse(result.message.isEmpty)
        }
    }

    func testReadyModelStillRequiresVisionStructuredOutputAndEnglish() throws {
        guard #available(macOS 27, iOS 27, *) else { throw XCTSkip("Requires the OS 27 API") }
        XCTAssertEqual(AppleIntelligenceAvailability(
            systemAvailability: .available,
            supportsImages: false, supportsStructuredOutput: true, supportsEnglish: true
        ), .unsupportedCapabilities)
        XCTAssertEqual(AppleIntelligenceAvailability(
            systemAvailability: .available,
            supportsImages: true, supportsStructuredOutput: false, supportsEnglish: true
        ), .unsupportedCapabilities)
        XCTAssertEqual(AppleIntelligenceAvailability(
            systemAvailability: .available,
            supportsImages: true, supportsStructuredOutput: true, supportsEnglish: false
        ), .unsupportedLanguage)
        XCTAssertEqual(AppleIntelligenceAvailability(
            systemAvailability: .available,
            supportsImages: true, supportsStructuredOutput: true, supportsEnglish: true
        ), .available)
    }

    func testTextAvailabilityDoesNotRequireVision() throws {
        guard #available(macOS 27, iOS 27, *) else { throw XCTSkip("Requires the OS 27 API") }
        XCTAssertEqual(AppleIntelligenceAvailability(
            systemAvailability: .available,
            supportsImages: false, supportsStructuredOutput: true, supportsEnglish: true,
            requiresImages: false
        ), .available)
    }
}

final class AppleIntelligenceProviderTests: XCTestCase {
    func testUnavailableProviderNeverInvokesRecognition() async throws {
        for status: AppleIntelligenceAvailability in [
            .requiresOS27, .deviceNotEligible, .intelligenceNotEnabled, .modelNotReady,
            .unsupportedCapabilities, .unsupportedLanguage, .unavailable
        ] {
            let recognizer = RecordingAppleRecognizer()
            let provider = AppleIntelligenceProvider(availability: { status }, recognizer: recognizer)
            do {
                _ = try await provider.analyzeMealPhoto(data: Data([1]), mimeType: "image/png")
                XCTFail("Unavailable model must not be used")
            } catch let error as AppleIntelligenceError {
                XCTAssertEqual(error, .unavailable(status))
            }
            let count = await recognizer.callCount
            XCTAssertEqual(count, 0)
        }
    }

    func testReadyProviderPassesImageBytesToRecognizer() async throws {
        let recognizer = RecordingAppleRecognizer()
        let provider = AppleIntelligenceProvider(availability: { .available }, recognizer: recognizer)
        let data = Data([1, 2, 3])
        let draft = try await provider.analyzeMealPhoto(data: data, mimeType: "image/png")
        let received = await recognizer.receivedData
        XCTAssertEqual(received, data)
        XCTAssertEqual(draft.dishName, "Salad")
        XCTAssertEqual(draft.estimatedWeightGrams, 250)
        XCTAssertEqual(draft.calories, 300)
        XCTAssertEqual(draft.proteinGrams, 15)
        XCTAssertEqual(draft.fatGrams, 10)
        XCTAssertEqual(draft.carbsGrams, 30)
    }

    func testReadyProviderAnalyzesTextWithTextAvailability() async throws {
        let recognizer = RecordingAppleRecognizer()
        let provider = AppleIntelligenceProvider(
            availability: { .unsupportedCapabilities },
            textAvailability: { .available },
            recognizer: recognizer
        )

        let draft = try await provider.analyzeMealDescription(text: "Овсянка с бананом")

        XCTAssertEqual(draft.dishName, "Salad")
        let receivedDescription = await recognizer.receivedDescription
        XCTAssertEqual(receivedDescription, "Овсянка с бананом")
    }

    func testTextProviderRejectsBlankDescriptionBeforeRecognition() async throws {
        let recognizer = RecordingAppleRecognizer()
        let provider = AppleIntelligenceProvider(
            availability: { .available },
            textAvailability: { .available },
            recognizer: recognizer
        )

        do {
            _ = try await provider.analyzeMealDescription(text: "   ")
            XCTFail("Blank descriptions should be rejected")
        } catch let error as AIProviderError {
            XCTAssertEqual(error, .invalidDescription)
        }
        let count = await recognizer.callCount
        XCTAssertEqual(count, 0)
    }

    func testEmptyNonImageAndOversizedInputsNeverInvokeRecognition() async throws {
        let recognizer = RecordingAppleRecognizer()
        let provider = AppleIntelligenceProvider(availability: { .available }, recognizer: recognizer)
        for (data, mimeType) in [(Data(), "image/png"), (Data([1]), "text/plain")] {
            do {
                _ = try await provider.analyzeMealPhoto(data: data, mimeType: mimeType)
                XCTFail("Invalid input must be rejected")
            } catch let error as AIProviderError {
                XCTAssertEqual(error, .invalidImage)
            }
        }
        do {
            _ = try await provider.analyzeMealPhoto(data: Data(count: 15_000_001), mimeType: "image/png")
            XCTFail("Oversized input must be rejected")
        } catch let error as AppleIntelligenceError {
            XCTAssertEqual(error, .imageTooLarge)
        }
        let count = await recognizer.callCount
        XCTAssertEqual(count, 0)
    }

    func testImagePreparationDecodesRealPhotoAndRejectsCorruptData() throws {
        let data = try Data(contentsOf: testPhotoURL("foodie-test-oatmeal"))
        let image = try SystemAppleMealRecognizer.prepareImage(data)
        XCTAssertGreaterThan(image.width, 0)
        XCTAssertGreaterThan(image.height, 0)
        XCTAssertLessThanOrEqual(max(image.width, image.height), 1_536)
        XCTAssertThrowsError(try SystemAppleMealRecognizer.prepareImage(Data([1, 2, 3])))
    }

    func testStructuredRecognitionCreatesCompleteApproximateNutritionDraft() throws {
        guard #available(macOS 27, iOS 27, *) else { throw XCTSkip("Requires the OS 27 API") }
        let recognition = AppleMealRecognition(
            containsFood: true,
            dishName: "Salmon salad",
            estimatedWeightGrams: 320,
            calories: 420,
            proteinGrams: 32,
            fatGrams: 21,
            carbsGrams: 18,
            components: [
                AppleMealComponentRecognition(
                    name: "Salmon",
                    estimatedGrams: 160,
                    calories: 280,
                    proteinGrams: 30,
                    fatGrams: 17,
                    carbsGrams: 0
                ),
                AppleMealComponentRecognition(
                    name: "Lettuce",
                    estimatedGrams: 120,
                    calories: 20,
                    proteinGrams: 1,
                    fatGrams: 0,
                    carbsGrams: 4
                )
            ],
            uncertainties: ["Dressing is not identifiable"]
        )
        let draft = try recognition.makeDraft()
        XCTAssertEqual(draft.schemaVersion, MealDraft.currentSchemaVersion)
        XCTAssertEqual(draft.components.map(\.name), ["Salmon", "Lettuce"])
        XCTAssertEqual(draft.estimatedWeightGrams, 320)
        XCTAssertEqual(draft.calories, 420)
        XCTAssertEqual(draft.proteinGrams, 32)
        XCTAssertEqual(draft.fatGrams, 21)
        XCTAssertEqual(draft.carbsGrams, 18)
        XCTAssertEqual(draft.components[0].estimatedGrams, 160)
        XCTAssertEqual(draft.components[0].calories, 280)
        XCTAssertEqual(draft.components[0].proteinGrams, 30)
        XCTAssertEqual(draft.components[0].fatGrams, 17)
        XCTAssertEqual(draft.components[0].carbsGrams, 0)
        XCTAssertEqual(draft.uncertainties, recognition.uncertainties)
        XCTAssertFalse(draft.notes.isEmpty)
        XCTAssertEqual(draft.confidence, .low)
        let roundTrip = try JSONDecoder().decode(MealDraft.self, from: JSONEncoder().encode(draft))
        XCTAssertEqual(roundTrip, draft)
    }

    func testNonFoodAndInvalidGeneratedDraftsAreRejected() throws {
        guard #available(macOS 27, iOS 27, *) else { throw XCTSkip("Requires the OS 27 API") }
        var result = AppleMealRecognition(
            containsFood: false,
            dishName: "",
            estimatedWeightGrams: 1,
            calories: 1,
            proteinGrams: 0,
            fatGrams: 0,
            carbsGrams: 0,
            components: [],
            uncertainties: []
        )
        XCTAssertThrowsError(try result.makeDraft()) { error in
            XCTAssertEqual(error as? AppleIntelligenceError, .noFoodDetected)
        }
        result.containsFood = true
        XCTAssertThrowsError(try result.makeDraft())
        result.dishName = "Salad"
        result.components = [AppleMealComponentRecognition(
            name: " ", estimatedGrams: 1, calories: 1, proteinGrams: 0, fatGrams: 0, carbsGrams: 0
        )]
        XCTAssertThrowsError(try result.makeDraft())
        result.components = Array(repeating: AppleMealComponentRecognition(
            name: "Salad", estimatedGrams: 1, calories: 1, proteinGrams: 0, fatGrams: 0, carbsGrams: 0
        ), count: 21)
        XCTAssertThrowsError(try result.makeDraft())
    }

    func testSystemFailuresBecomeSpecificUserFacingErrors() throws {
        guard #available(macOS 27, iOS 27, *) else { throw XCTSkip("Requires the OS 27 API") }
        let cases: [(Error, AppleIntelligenceError)] = [
            (LanguageModelError.contextSizeExceeded(.init(contextSize: 10, tokenCount: 20, debugDescription: "test")), .contextTooLarge),
            (LanguageModelError.refusal(.init(explanation: "Test refusal", debugDescription: "test")), .refused),
            (LanguageModelError.guardrailViolation(.init(debugDescription: "test")), .refused),
            (LanguageModelError.rateLimited(.init(resetDate: nil, debugDescription: "test")), .busy),
            (MealDraftError.emptyDishName, .invalidResult)
        ]
        for (error, expected) in cases {
            XCTAssertEqual(SystemAppleMealRecognizer.userFacingError(error) as? AppleIntelligenceError, expected)
        }
        XCTAssertTrue(SystemAppleMealRecognizer.userFacingError(CancellationError()) is CancellationError)
    }

    func testProviderChoiceKeepsGeminiAndAppleSeparateAndDefaultsToAppleWhenAvailable() {
        XCTAssertEqual(AIProviderChoice.gemini.makeProvider().displayName, "Gemini 3.5 Flash-Lite")
        XCTAssertTrue(AIProviderChoice.appleIntelligence.makeProvider() is AppleIntelligenceProvider)
        XCTAssertEqual(AIProviderChoice.defaultChoice(for: .available), .appleIntelligence)
        XCTAssertEqual(AIProviderChoice.defaultChoice(for: .deviceNotEligible), .gemini)
    }

    func testDescriptionPromptContainsUserTextAsDelimitedData() {
        let prompt = SystemAppleMealRecognizer.descriptionPrompt(
            for: "200 grams of oatmeal and one banana"
        )

        XCTAssertTrue(prompt.contains("200 grams of oatmeal and one banana"))
        XCTAssertTrue(prompt.contains("<food_description>"))
        XCTAssertTrue(prompt.contains("</food_description>"))
    }
}

@MainActor
final class PhotoAnalysisStateTests: XCTestCase {
    func testCancellationDiscardsEvenANonCooperatingProviderResponse() async throws {
        let started = expectation(description: "Analysis started")
        let provider = ControlledPhotoProvider(onStart: { started.fulfill() })
        let state = PhotoAnalysisState()
        let task = state.analyze(data: Data([1]), mimeType: "image/png", provider: provider)
        await fulfillment(of: [started], timeout: 2)
        XCTAssertTrue(state.isAnalyzing)
        state.cancel()
        await provider.complete(try MealDraft(dishName: "Old meal"))
        await task.value
        XCTAssertFalse(state.isAnalyzing)
        XCTAssertFalse(state.isDraftReady)
        XCTAssertNil(state.failure)
    }

    func testOlderResponseCannotReplaceNewDraftOrProviderAttribution() async throws {
        let started = expectation(description: "First analysis started")
        let oldProvider = ControlledPhotoProvider(onStart: { started.fulfill() })
        let state = PhotoAnalysisState()
        let first = state.analyze(data: Data([1]), mimeType: "image/png", provider: oldProvider)
        await fulfillment(of: [started], timeout: 2)
        let latest = ImmediatePhotoProvider(result: .success(try MealDraft(dishName: "New meal")))
        let second = state.analyze(data: Data([2]), mimeType: "image/png", provider: latest)
        await second.value
        await oldProvider.complete(try MealDraft(dishName: "Old meal"))
        await first.value
        XCTAssertEqual(state.form.name, "New meal")
        XCTAssertEqual(state.draftProviderName, latest.displayName)
        XCTAssertTrue(state.isDraftReady)
        XCTAssertFalse(state.isAnalyzing)
    }

    func testTextDescriptionUsesTheSameEditableDraftState() async throws {
        let state = PhotoAnalysisState()
        let provider = ImmediateDescriptionProvider(result: .success(try MealDraft(
            dishName: "Гречка с яйцами",
            calories: 520,
            uncertainties: ["Количество масла неизвестно"],
            notes: "Проверить количество масла"
        )))

        await state.analyze(
            description: "200 г гречки, два яйца и немного масла",
            provider: provider
        ).value

        XCTAssertTrue(state.isDraftReady)
        XCTAssertEqual(state.form.name, "Гречка с яйцами")
        XCTAssertEqual(state.form.calories, "520.0")
        XCTAssertEqual(state.uncertainties, ["Количество масла неизвестно"])
        XCTAssertEqual(state.draftProviderName, provider.displayName)
    }

    func testCompletedComponentsRecalculateTotalsWhenDraftArrives() async throws {
        let state = PhotoAnalysisState()
        let provider = ImmediatePhotoProvider(result: .success(try MealDraft(
            dishName: "Овсянка с бананом",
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
        )))

        await state.analyze(data: Data([1]), mimeType: "image/png", provider: provider).value

        XCTAssertEqual(state.form.calories, "420.0")
        XCTAssertEqual(state.form.protein, "11.0")
        XCTAssertEqual(state.form.fat, "8.0")
        XCTAssertEqual(state.form.carbs, "77.0")
    }

    func testFailureDoesNotCreateDraftAndRetryClearsError() async throws {
        let state = PhotoAnalysisState()
        await state.analyze(data: Data([1]), mimeType: "image/png", provider: ImmediatePhotoProvider(
            result: .failure(AppleIntelligenceError.unavailable(.modelNotReady))
        )).value
        XCTAssertFalse(state.isDraftReady)
        XCTAssertFalse(state.isAnalyzing)
        XCTAssertNotNil(state.failure)
        await state.analyze(data: Data([1]), mimeType: "image/png", provider: ImmediatePhotoProvider(
            result: .success(try MealDraft(dishName: "Salad"))
        )).value
        XCTAssertTrue(state.isDraftReady)
        XCTAssertNil(state.failure)
    }

    func testProviderCancellationStopsSpinnerWithoutError() async {
        let state = PhotoAnalysisState()
        await state.analyze(data: Data([1]), mimeType: "image/png", provider: ImmediatePhotoProvider(
            result: .failure(CancellationError())
        )).value
        XCTAssertFalse(state.isAnalyzing)
        XCTAssertFalse(state.isDraftReady)
        XCTAssertNil(state.failure)
    }

    func testRepeatedIdenticalFailuresHaveDistinctPresentationIDs() async throws {
        let state = PhotoAnalysisState()
        let provider = ImmediatePhotoProvider(result: .failure(AIProviderError.apiKeyMissing))
        await state.analyze(data: Data([1]), mimeType: "image/png", provider: provider).value
        let firstFailure = try XCTUnwrap(state.failure)
        await state.analyze(data: Data([1]), mimeType: "image/png", provider: provider).value
        let secondFailure = try XCTUnwrap(state.failure)
        XCTAssertEqual(firstFailure.message, secondFailure.message)
        XCTAssertNotEqual(firstFailure.id, secondFailure.id)
        XCTAssertFalse(state.isAnalyzing)
    }

    func testRecognitionRequiresUserCaloriesAndConfirmationBeforePersistence() async throws {
        let container = try ModelContainer(
            for: Schema([MealEntry.self, FoodComponent.self, DailyGoals.self]),
            configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
        )
        let state = PhotoAnalysisState()
        await state.analyze(data: Data([1]), mimeType: "image/png", provider: ImmediatePhotoProvider(
            result: .success(try MealDraft(dishName: "Salad"))
        )).value
        XCTAssertTrue(try container.mainContext.fetch(FetchDescriptor<MealEntry>()).isEmpty)
        XCTAssertThrowsError(try MealEntryFactory.makePhotoAIEntry(
            from: state.form.makeDraft(), mealType: .lunch, consumedAt: .now,
            imageLocalPath: nil, providerName: try XCTUnwrap(state.draftProviderName)
        )) { error in
            XCTAssertEqual(error as? MealDraftError, .missingCalories)
        }
        state.form.calories = "250"
        state.form.protein = "12,5"
        let meal = try MealEntryFactory.makePhotoAIEntry(
            from: state.form.makeDraft(), mealType: .lunch, consumedAt: .now,
            imageLocalPath: "MealPhotos/test.png", providerName: try XCTUnwrap(state.draftProviderName)
        )
        container.mainContext.insert(meal)
        try container.mainContext.save()
        let saved = try XCTUnwrap(container.mainContext.fetch(FetchDescriptor<MealEntry>()).first)
        XCTAssertEqual(saved.calories, 250)
        XCTAssertEqual(saved.protein, 12.5)
        XCTAssertEqual(saved.aiProvider, "Apple Intelligence")
        XCTAssertEqual(saved.source, .photoAI)
    }

    func testNewComponentsHaveIndependentIdentities() {
        var form = MealDraftEditorState.empty
        form.components.append(.empty)
        form.components.append(.empty)
        XCTAssertNotEqual(form.components[0].id, form.components[1].id)
        let firstID = form.components[0].id
        form.components.removeAll { $0.id == firstID }
        XCTAssertEqual(form.components.count, 1)
    }
}

// Separate from deterministic contract tests: a skip is NOT a successful model evaluation.
final class AppleIntelligenceLiveTests: XCTestCase {
    func testRealModelRecognizesBundledMealPhotos() async throws {
        guard #available(macOS 27, iOS 27, *) else { throw XCTSkip("Photo input requires OS 27") }
        let status = AppleIntelligenceAvailability.current
        guard status == .available else { throw XCTSkip("Real Apple model unavailable: \(status)") }
        executionTimeAllowance = 180
        let provider = AppleIntelligenceProvider()
        let samples = [
            ("foodie-test-oatmeal", ["oat", "porridge", "banana", "berr"]),
            ("foodie-test-pasta-chicken", ["pasta", "noodle", "chicken"]),
            ("foodie-test-salmon-salad", ["salmon", "fish", "salad"])
        ]
        for (name, expectedVisibleFoods) in samples {
            let data = try Data(contentsOf: testPhotoURL(name))
            let draft = try await provider.analyzeMealPhoto(data: data, mimeType: "image/png")
            try draft.validate()
            let labels = ([draft.dishName] + draft.components.map(\.name)).joined(separator: " ").lowercased()
            XCTAssertTrue(expectedVisibleFoods.contains { labels.contains($0) }, "Unexpected food recognition for \(name): \(labels)")
            XCTAssertGreaterThan(draft.estimatedWeightGrams ?? 0, 0)
            XCTAssertGreaterThan(draft.calories ?? 0, 0)
            XCTAssertGreaterThanOrEqual(draft.proteinGrams ?? -1, 0)
            XCTAssertGreaterThanOrEqual(draft.fatGrams ?? -1, 0)
            XCTAssertGreaterThanOrEqual(draft.carbsGrams ?? -1, 0)
            XCTAssertTrue(draft.components.allSatisfy {
                $0.estimatedGrams != nil &&
                    $0.calories != nil &&
                    $0.proteinGrams != nil &&
                    $0.fatGrams != nil &&
                    $0.carbsGrams != nil
            })
        }
    }

    func testRealModelAnalyzesTextDescriptionWithCompleteNutrition() async throws {
        guard #available(macOS 27, iOS 27, *) else { throw XCTSkip("Text input requires OS 27") }
        let status = AppleIntelligenceAvailability.current(requiresImages: false)
        guard status == .available else { throw XCTSkip("Real Apple text model unavailable: \(status)") }
        executionTimeAllowance = 120

        let draft = try await AppleIntelligenceProvider().analyzeMealDescription(
            text: "200 grams of oatmeal with one banana and a few berries"
        )

        try draft.validate()
        XCTAssertFalse(draft.dishName.isEmpty)
        XCTAssertGreaterThan(draft.estimatedWeightGrams ?? 0, 0)
        XCTAssertGreaterThan(draft.calories ?? 0, 0)
        XCTAssertGreaterThanOrEqual(draft.proteinGrams ?? -1, 0)
        XCTAssertGreaterThanOrEqual(draft.fatGrams ?? -1, 0)
        XCTAssertGreaterThanOrEqual(draft.carbsGrams ?? -1, 0)
        XCTAssertTrue(draft.components.allSatisfy {
            $0.estimatedGrams != nil &&
                $0.calories != nil &&
                $0.proteinGrams != nil &&
                $0.fatGrams != nil &&
                $0.carbsGrams != nil
        })
    }
}

private func testPhotoURL(_ name: String) throws -> URL {
    try XCTUnwrap(Bundle(for: AppleIntelligenceProviderTests.self).url(
        forResource: name, withExtension: "png", subdirectory: "TestPhotos"
    ))
}

private actor RecordingAppleRecognizer: AppleMealRecognizing {
    private(set) var callCount = 0
    private(set) var receivedData: Data?
    private(set) var receivedDescription: String?

    func recognize(imageData: Data) async throws -> MealDraft {
        callCount += 1
        receivedData = imageData
        return try MealDraft(
            dishName: "Salad",
            estimatedWeightGrams: 250,
            calories: 300,
            proteinGrams: 15,
            fatGrams: 10,
            carbsGrams: 30
        )
    }

    func recognize(description: String) async throws -> MealDraft {
        callCount += 1
        receivedDescription = description
        return try MealDraft(
            dishName: "Salad",
            estimatedWeightGrams: 250,
            calories: 300,
            proteinGrams: 15,
            fatGrams: 10,
            carbsGrams: 30
        )
    }
}

private struct ImmediatePhotoProvider: AIProvider {
    let displayName = "Apple Intelligence"
    let result: Result<MealDraft, Error>

    func analyzeMealPhoto(data: Data, mimeType: String) async throws -> MealDraft {
        try result.get()
    }

    func analyzeMealDescription(text: String) async throws -> MealDraft {
        try result.get()
    }
}

private struct ImmediateDescriptionProvider: AIProvider {
    let displayName = "Gemini 3.5 Flash-Lite"
    let result: Result<MealDraft, Error>

    func analyzeMealDescription(text: String) async throws -> MealDraft {
        try result.get()
    }

    func analyzeMealPhoto(data: Data, mimeType: String) async throws -> MealDraft {
        try result.get()
    }
}

private actor ControlledPhotoProvider: AIProvider {
    nonisolated let displayName = "Old provider"
    let onStart: @Sendable () -> Void
    private var continuation: CheckedContinuation<MealDraft, Error>?

    init(onStart: @escaping @Sendable () -> Void) { self.onStart = onStart }

    func analyzeMealPhoto(data: Data, mimeType: String) async throws -> MealDraft {
        try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            onStart()
        }
    }

    func analyzeMealDescription(text: String) async throws -> MealDraft {
        try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            onStart()
        }
    }

    func complete(_ draft: MealDraft) {
        continuation?.resume(returning: draft)
        continuation = nil
    }
}
