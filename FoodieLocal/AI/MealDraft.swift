import Foundation

struct MealComponentDraft: Codable, Equatable, Sendable {
    var name: String
    var estimatedGrams: Double?
    var calories: Double?
    var proteinGrams: Double?
    var fatGrams: Double?
    var carbsGrams: Double?

    enum CodingKeys: String, CodingKey, CaseIterable {
        case name
        case estimatedGrams = "estimated_grams"
        case calories
        case proteinGrams = "protein_grams"
        case fatGrams = "fat_grams"
        case carbsGrams = "carbs_grams"
    }

    init(
        name: String,
        estimatedGrams: Double? = nil,
        calories: Double? = nil,
        proteinGrams: Double? = nil,
        fatGrams: Double? = nil,
        carbsGrams: Double? = nil
    ) {
        self.name = name
        self.estimatedGrams = estimatedGrams
        self.calories = calories
        self.proteinGrams = proteinGrams
        self.fatGrams = fatGrams
        self.carbsGrams = carbsGrams
    }

    init(from decoder: Decoder) throws {
        try ensureKnownKeys(in: decoder, for: CodingKeys.self)
        let container = try decoder.container(keyedBy: CodingKeys.self)

        name = try container.decode(String.self, forKey: .name)
        estimatedGrams = try container.decode(NullableValue<Double>.self, forKey: .estimatedGrams).value
        calories = try container.decode(NullableValue<Double>.self, forKey: .calories).value
        proteinGrams = try container.decode(NullableValue<Double>.self, forKey: .proteinGrams).value
        fatGrams = try container.decode(NullableValue<Double>.self, forKey: .fatGrams).value
        carbsGrams = try container.decode(NullableValue<Double>.self, forKey: .carbsGrams).value
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try encodeNullable(estimatedGrams, into: &container, forKey: .estimatedGrams)
        try encodeNullable(calories, into: &container, forKey: .calories)
        try encodeNullable(proteinGrams, into: &container, forKey: .proteinGrams)
        try encodeNullable(fatGrams, into: &container, forKey: .fatGrams)
        try encodeNullable(carbsGrams, into: &container, forKey: .carbsGrams)
    }

    fileprivate func validate() throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw MealDraftError.emptyComponentName
        }
        guard name.count <= NutritionInputLimits.maximumNameLength else {
            throw MealDraftError.componentNameTooLong
        }

        let inputs: [(Double?, NutritionInputField, String)] = [
            (estimatedGrams, .portionWeight, "веса компонента"),
            (calories, .mealCalories, "калорий компонента"),
            (proteinGrams, .mealMacroGrams, "белка компонента"),
            (fatGrams, .mealMacroGrams, "жиров компонента"),
            (carbsGrams, .mealMacroGrams, "углеводов компонента")
        ]
        for (value, field, label) in inputs {
            guard FoodieNumberParser.isValid(value, for: field) else {
                throw MealDraftError.invalidNutritionValue(field: label, rule: field)
            }
        }
    }
}

struct MealDraft: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var dishName: String
    var estimatedWeightGrams: Double?
    var calories: Double?
    var proteinGrams: Double?
    var fatGrams: Double?
    var carbsGrams: Double?
    var components: [MealComponentDraft]
    var confidence: AIConfidence
    var uncertainties: [String]
    var notes: String

    enum CodingKeys: String, CodingKey, CaseIterable {
        case schemaVersion = "schema_version"
        case dishName = "dish_name"
        case estimatedWeightGrams = "estimated_weight_grams"
        case calories
        case proteinGrams = "protein_grams"
        case fatGrams = "fat_grams"
        case carbsGrams = "carbs_grams"
        case components
        case confidence
        case uncertainties
        case notes
    }

    init(
        schemaVersion: Int = MealDraft.currentSchemaVersion,
        dishName: String,
        estimatedWeightGrams: Double? = nil,
        calories: Double? = nil,
        proteinGrams: Double? = nil,
        fatGrams: Double? = nil,
        carbsGrams: Double? = nil,
        components: [MealComponentDraft] = [],
        confidence: AIConfidence = .low,
        uncertainties: [String] = [],
        notes: String = ""
    ) throws {
        self.schemaVersion = schemaVersion
        self.dishName = dishName
        self.estimatedWeightGrams = estimatedWeightGrams
        self.calories = calories
        self.proteinGrams = proteinGrams
        self.fatGrams = fatGrams
        self.carbsGrams = carbsGrams
        self.components = components
        self.confidence = confidence
        self.uncertainties = uncertainties
        self.notes = notes
        try validate()
    }

    init(from decoder: Decoder) throws {
        try ensureKnownKeys(in: decoder, for: CodingKeys.self)
        let container = try decoder.container(keyedBy: CodingKeys.self)

        schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
        dishName = try container.decode(String.self, forKey: .dishName)
        estimatedWeightGrams = try container.decode(NullableValue<Double>.self, forKey: .estimatedWeightGrams).value
        calories = try container.decode(NullableValue<Double>.self, forKey: .calories).value
        proteinGrams = try container.decode(NullableValue<Double>.self, forKey: .proteinGrams).value
        fatGrams = try container.decode(NullableValue<Double>.self, forKey: .fatGrams).value
        carbsGrams = try container.decode(NullableValue<Double>.self, forKey: .carbsGrams).value
        components = try container.decode([MealComponentDraft].self, forKey: .components)
        confidence = try container.decode(AIConfidence.self, forKey: .confidence)
        uncertainties = try container.decode([String].self, forKey: .uncertainties)
        notes = try container.decode(String.self, forKey: .notes)
        try validate()
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encode(dishName, forKey: .dishName)
        try encodeNullable(estimatedWeightGrams, into: &container, forKey: .estimatedWeightGrams)
        try encodeNullable(calories, into: &container, forKey: .calories)
        try encodeNullable(proteinGrams, into: &container, forKey: .proteinGrams)
        try encodeNullable(fatGrams, into: &container, forKey: .fatGrams)
        try encodeNullable(carbsGrams, into: &container, forKey: .carbsGrams)
        try container.encode(components, forKey: .components)
        try container.encode(confidence, forKey: .confidence)
        try container.encode(uncertainties, forKey: .uncertainties)
        try container.encode(notes, forKey: .notes)
    }

    func validate() throws {
        guard schemaVersion == Self.currentSchemaVersion else {
            throw MealDraftError.unsupportedSchemaVersion(schemaVersion)
        }
        guard !dishName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw MealDraftError.emptyDishName
        }
        guard dishName.count <= NutritionInputLimits.maximumNameLength else {
            throw MealDraftError.mealNameTooLong
        }
        let inputs: [(Double?, NutritionInputField, String)] = [
            (estimatedWeightGrams, .portionWeight, "веса"),
            (calories, .mealCalories, "калорий"),
            (proteinGrams, .mealMacroGrams, "белка"),
            (fatGrams, .mealMacroGrams, "жиров"),
            (carbsGrams, .mealMacroGrams, "углеводов")
        ]
        for (value, field, label) in inputs {
            guard FoodieNumberParser.isValid(value, for: field) else {
                throw MealDraftError.invalidNutritionValue(field: label, rule: field)
            }
        }
        guard components.count <= NutritionInputLimits.maximumComponents else {
            throw MealDraftError.tooManyComponents
        }
        for component in components {
            try component.validate()
        }
        guard uncertainties.count <= 20 else {
            throw MealDraftError.tooManyUncertainties
        }
        guard uncertainties.allSatisfy({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            throw MealDraftError.invalidValue("uncertainties")
        }
        guard notes.count <= NutritionInputLimits.maximumNotesLength else {
            throw MealDraftError.notesTooLong
        }
    }
}

enum MealDraftError: LocalizedError, Equatable {
    case unsupportedSchemaVersion(Int)
    case emptyDishName
    case emptyComponentName
    case mealNameTooLong
    case componentNameTooLong
    case notesTooLong
    case invalidValue(String)
    case invalidNutritionValue(field: String, rule: NutritionInputField)
    case ambiguousNumber(field: String, componentNumber: Int?, componentName: String?)
    case tooManyComponents
    case tooManyUncertainties
    case missingCalories

    var errorDescription: String? {
        switch self {
        case let .unsupportedSchemaVersion(version):
            AppLocalization.format("JSON response version %ld is not supported.", version)
        case .emptyDishName:
            AppLocalization.string("Please enter a meal name.")
        case .emptyComponentName:
            AppLocalization.string("A component must have a name.")
        case .mealNameTooLong:
            AppLocalization.string("Meal name cannot exceed 200 characters.")
        case .componentNameTooLong:
            AppLocalization.string("Component name cannot exceed 200 characters.")
        case .notesTooLong:
            AppLocalization.string("Notes cannot exceed 2,000 characters.")
        case let .invalidValue(field):
            AppLocalization.invalidValue(field: field)
        case let .invalidNutritionValue(field, rule):
            AppLocalization.invalidValue(field: field, rule: rule)
        case let .ambiguousNumber(field, componentNumber, componentName):
            AppLocalization.ambiguousNumber(
                field: field,
                componentNumber: componentNumber,
                componentName: componentName
            )
        case .tooManyComponents:
            AppLocalization.string("The response contains too many meal components.")
        case .tooManyUncertainties:
            AppLocalization.string("The response contains too many uncertainty notes.")
        case .missingCalories:
            AppLocalization.string("Enter calories before saving the meal.")
        }
    }
}

struct MealComponentEditorState: Identifiable, Equatable {
    let id: UUID
    var name: String
    var estimatedGrams: String
    var calories: String
    var proteinGrams: String
    var fatGrams: String
    var carbsGrams: String

    static var empty: MealComponentEditorState {
        MealComponentEditorState(
            id: UUID(),
            name: "",
            estimatedGrams: "",
            calories: "",
            proteinGrams: "",
            fatGrams: "",
            carbsGrams: ""
        )
    }

    init(draft: MealComponentDraft) {
        id = UUID()
        name = draft.name
        estimatedGrams = draft.estimatedGrams?.foodieEditableNumber ?? ""
        calories = draft.calories?.foodieEditableNumber ?? ""
        proteinGrams = draft.proteinGrams?.foodieEditableNumber ?? ""
        fatGrams = draft.fatGrams?.foodieEditableNumber ?? ""
        carbsGrams = draft.carbsGrams?.foodieEditableNumber ?? ""
    }

    private init(
        id: UUID,
        name: String,
        estimatedGrams: String,
        calories: String,
        proteinGrams: String,
        fatGrams: String,
        carbsGrams: String
    ) {
        self.id = id
        self.name = name
        self.estimatedGrams = estimatedGrams
        self.calories = calories
        self.proteinGrams = proteinGrams
        self.fatGrams = fatGrams
        self.carbsGrams = carbsGrams
    }

    func makeDraft(componentNumber: Int) throws -> MealComponentDraft {
        MealComponentDraft(
            name: name,
            estimatedGrams: try parseOptional(estimatedGrams, field: "веса компонента", rule: .portionWeight, componentNumber: componentNumber, componentName: name),
            calories: try parseOptional(calories, field: "калорий компонента", rule: .mealCalories, componentNumber: componentNumber, componentName: name),
            proteinGrams: try parseOptional(proteinGrams, field: "белка компонента", rule: .mealMacroGrams, componentNumber: componentNumber, componentName: name),
            fatGrams: try parseOptional(fatGrams, field: "жиров компонента", rule: .mealMacroGrams, componentNumber: componentNumber, componentName: name),
            carbsGrams: try parseOptional(carbsGrams, field: "углеводов компонента", rule: .mealMacroGrams, componentNumber: componentNumber, componentName: name)
        )
    }

    var nutritionValues: NutritionValues? {
        parsedNutritionValues(
            calories: calories,
            protein: proteinGrams,
            fat: fatGrams,
            carbs: carbsGrams
        )
    }
}

private struct MealComponentNutritionContribution: Equatable {
    var calories: Double?
    var protein: Double?
    var fat: Double?
    var carbs: Double?

    static let zero = MealComponentNutritionContribution(calories: 0, protein: 0, fat: 0, carbs: 0)
}

private struct MealDraftNutritionTotals: Equatable {
    var calories: Double?
    var protein: Double?
    var fat: Double?
    var carbs: Double?
}

struct MealDraftEditorState: Equatable {
    var name: String
    var weight: String
    var calories: String
    var protein: String
    var fat: String
    var carbs: String
    var notes: String
    var components: [MealComponentEditorState]
    var confidence: AIConfidence
    // Existing nil fields stay unknown; new IDs are seeded with zero for every nutrient.
    private var appliedComponentNutrition: [UUID: MealComponentNutritionContribution] = [:]
    private var lastAccountedNutritionTotals = MealDraftNutritionTotals(
        calories: nil, protein: nil, fat: nil, carbs: nil
    )

    private typealias NutritionFieldMapping = (
        KeyPath<MealComponentEditorState, String>,
        WritableKeyPath<MealDraftEditorState, String>,
        WritableKeyPath<MealComponentNutritionContribution, Double?>,
        WritableKeyPath<MealDraftNutritionTotals, Double?>,
        NutritionInputField
    )

    private static let nutritionFieldMappings: [NutritionFieldMapping] = [
        (\.calories, \.calories, \.calories, \.calories, .mealCalories),
        (\.proteinGrams, \.protein, \.protein, \.protein, .mealMacroGrams),
        (\.fatGrams, \.fat, \.fat, \.fat, .mealMacroGrams),
        (\.carbsGrams, \.carbs, \.carbs, \.carbs, .mealMacroGrams)
    ]

    static var empty: MealDraftEditorState {
        MealDraftEditorState(
            name: "",
            weight: "",
            calories: "",
            protein: "",
            fat: "",
            carbs: "",
            notes: "",
            components: [],
            confidence: .low
        )
    }

    init(draft: MealDraft) {
        name = draft.dishName
        weight = draft.estimatedWeightGrams?.foodieEditableNumber ?? ""
        calories = draft.calories?.foodieEditableNumber ?? ""
        protein = draft.proteinGrams?.foodieEditableNumber ?? ""
        fat = draft.fatGrams?.foodieEditableNumber ?? ""
        carbs = draft.carbsGrams?.foodieEditableNumber ?? ""
        notes = draft.notes
        components = draft.components.map(MealComponentEditorState.init)
        confidence = draft.confidence
        appliedComponentNutrition = Self.componentNutritionContributions(for: components)
        lastAccountedNutritionTotals = Self.parsedNutritionTotals(
            calories: calories,
            protein: protein,
            fat: fat,
            carbs: carbs
        )
    }

    private init(
        name: String,
        weight: String,
        calories: String,
        protein: String,
        fat: String,
        carbs: String,
        notes: String,
        components: [MealComponentEditorState],
        confidence: AIConfidence
    ) {
        self.name = name
        self.weight = weight
        self.calories = calories
        self.protein = protein
        self.fat = fat
        self.carbs = carbs
        self.notes = notes
        self.components = components
        self.confidence = confidence
        appliedComponentNutrition = [:]
        lastAccountedNutritionTotals = MealDraftNutritionTotals(
            calories: nil, protein: nil, fat: nil, carbs: nil
        )
    }

    var nutritionValues: NutritionValues? {
        parsedNutritionValues(
            calories: calories,
            protein: protein,
            fat: fat,
            carbs: carbs
        )
    }

    private var completeComponentNutrition: NutritionValues? {
        guard !components.isEmpty else { return nil }
        let values = components.compactMap(\.nutritionValues)
        guard values.count == components.count else { return nil }
        return NutritionCalculator.total(for: values)
    }

    mutating func recalculateNutritionFromComponents() {
        guard let total = completeComponentNutrition else { return }
        calories = total.calories.foodieEditableNumber
        protein = total.protein.foodieEditableNumber
        fat = total.fat.foodieEditableNumber
        carbs = total.carbs.foodieEditableNumber
        appliedComponentNutrition = Self.componentNutritionContributions(for: components)
        lastAccountedNutritionTotals = Self.parsedNutritionTotals(
            calories: calories,
            protein: protein,
            fat: fat,
            carbs: carbs
        )
    }

    mutating func recalculateNutritionIfNeeded(previousComponents: [MealComponentEditorState]) {
        accountForManualNutritionTotals(from: previousComponents)
        guard !components.isEmpty else {
            appliedComponentNutrition.removeAll()
            return
        }
        let structureChanged = previousComponents.map(\.id) != components.map(\.id)
        let currentIDs = Set(components.map(\.id))
        let previousIDs = Set(previousComponents.map(\.id))
        let removedComponents = previousComponents.filter { !currentIDs.contains($0.id) }
        let onlyRemovedComponents = !removedComponents.isEmpty && currentIDs.isSubset(of: previousIDs)
        seedUntrackedComponentContributions(in: components)
        for (componentField, totalField, contributionField, accountedTotalField, rule) in Self.nutritionFieldMappings {
            let oldValues = previousComponents.map {
                FoodieNumberParser.validatedDouble(from: $0[keyPath: componentField], field: rule)
            }
            let newValues = components.map {
                FoodieNumberParser.validatedDouble(from: $0[keyPath: componentField], field: rule)
            }
            guard structureChanged || oldValues != newValues else { continue }

            let values = newValues.compactMap { $0 }
            let removalNeedsDelta = onlyRemovedComponents || (!removedComponents.isEmpty && values.count != components.count)
            if removalNeedsDelta {
                guard let total = FoodieNumberParser.validatedDouble(from: self[keyPath: totalField], field: rule),
                      var updatedTotal = Self.decimalValue(total) else {
                    continue
                }

                var canApplyDelta = true
                var updatedContributions = appliedComponentNutrition
                for (component, value) in zip(components, newValues) {
                    guard let value else { continue }
                    guard let previouslyApplied = updatedContributions[component.id]?[keyPath: contributionField] else {
                        continue
                    }
                    guard let currentValue = Self.decimalValue(value),
                          let previousValue = Self.decimalValue(previouslyApplied) else {
                        canApplyDelta = false
                        break
                    }
                    updatedTotal += currentValue - previousValue
                    var contribution = updatedContributions[component.id] ?? MealComponentNutritionContribution(
                        calories: nil, protein: nil, fat: nil, carbs: nil
                    )
                    contribution[keyPath: contributionField] = value
                    updatedContributions[component.id] = contribution
                }

                if canApplyDelta {
                    for removedComponent in removedComponents {
                        guard var contribution = updatedContributions[removedComponent.id] else { continue }
                        if let removedValue = contribution[keyPath: contributionField] {
                            guard let removedDecimal = Self.decimalValue(removedValue) else {
                                canApplyDelta = false
                                break
                            }
                            updatedTotal -= removedDecimal
                        }
                        contribution[keyPath: contributionField] = nil
                        updatedContributions[removedComponent.id] = contribution
                    }
                }

                guard canApplyDelta else { continue }
                let updatedValue = NSDecimalNumber(decimal: updatedTotal).doubleValue
                guard rule.accepts(updatedValue) else { continue }
                if updatedValue != total {
                    self[keyPath: totalField] = updatedValue.foodieEditableNumber
                }
                lastAccountedNutritionTotals[keyPath: accountedTotalField] = updatedValue
                appliedComponentNutrition = updatedContributions
                continue
            }

            guard values.count == components.count else { continue }
            let updatedTotal = values.reduce(0, +)
            self[keyPath: totalField] = updatedTotal.foodieEditableNumber
            lastAccountedNutritionTotals[keyPath: accountedTotalField] = updatedTotal
            for (component, value) in zip(components, newValues) {
                guard let value else { continue }
                var contribution = appliedComponentNutrition[component.id] ?? MealComponentNutritionContribution(
                    calories: nil, protein: nil, fat: nil, carbs: nil
                )
                contribution[keyPath: contributionField] = value
                appliedComponentNutrition[component.id] = contribution
            }
        }

        for removedComponent in removedComponents {
            appliedComponentNutrition.removeValue(forKey: removedComponent.id)
        }
    }

    private mutating func accountForManualNutritionTotals(from previousComponents: [MealComponentEditorState]) {
        for (componentField, totalField, contributionField, accountedTotalField, rule) in Self.nutritionFieldMappings {
            guard let currentTotal = FoodieNumberParser.validatedDouble(
                from: self[keyPath: totalField],
                field: rule
            ), lastAccountedNutritionTotals[keyPath: accountedTotalField] != currentTotal else {
                continue
            }

            for component in previousComponents {
                if appliedComponentNutrition[component.id] == nil {
                    appliedComponentNutrition[component.id] = .zero
                }
                guard let componentValue = FoodieNumberParser.validatedDouble(
                    from: component[keyPath: componentField],
                    field: rule
                ) else {
                    continue
                }
                var contribution = appliedComponentNutrition[component.id] ?? .zero
                contribution[keyPath: contributionField] = componentValue
                appliedComponentNutrition[component.id] = contribution
            }
            lastAccountedNutritionTotals[keyPath: accountedTotalField] = currentTotal
        }
    }

    private mutating func seedUntrackedComponentContributions(in components: [MealComponentEditorState]) {
        for component in components where appliedComponentNutrition[component.id] == nil {
            appliedComponentNutrition[component.id] = .zero
        }
    }

    private static func parsedNutritionTotals(
        calories: String,
        protein: String,
        fat: String,
        carbs: String
    ) -> MealDraftNutritionTotals {
        MealDraftNutritionTotals(
            calories: FoodieNumberParser.validatedDouble(from: calories, field: .mealCalories),
            protein: FoodieNumberParser.validatedDouble(from: protein, field: .mealMacroGrams),
            fat: FoodieNumberParser.validatedDouble(from: fat, field: .mealMacroGrams),
            carbs: FoodieNumberParser.validatedDouble(from: carbs, field: .mealMacroGrams)
        )
    }

    private static func componentNutritionContributions(
        for components: [MealComponentEditorState]
    ) -> [UUID: MealComponentNutritionContribution] {
        Dictionary(uniqueKeysWithValues: components.map { component in
            (component.id, MealComponentNutritionContribution(
                calories: FoodieNumberParser.validatedDouble(from: component.calories, field: .mealCalories),
                protein: FoodieNumberParser.validatedDouble(from: component.proteinGrams, field: .mealMacroGrams),
                fat: FoodieNumberParser.validatedDouble(from: component.fatGrams, field: .mealMacroGrams),
                carbs: FoodieNumberParser.validatedDouble(from: component.carbsGrams, field: .mealMacroGrams)
            ))
        })
    }

    private static func decimalValue(_ value: Double) -> Decimal? {
        Decimal(string: value.foodieEditableNumber, locale: Locale(identifier: "en_US_POSIX"))
    }

    func makeDraft() throws -> MealDraft {
        let componentDrafts = try components.enumerated().map { index, component in
            try component.makeDraft(componentNumber: index + 1)
        }
        let calories = try parseOptional(calories, field: "калорий", rule: .mealCalories)
        let protein = try parseOptional(protein, field: "белка", rule: .mealMacroGrams)
        let fat = try parseOptional(fat, field: "жиров", rule: .mealMacroGrams)
        let carbs = try parseOptional(carbs, field: "углеводов", rule: .mealMacroGrams)

        return try MealDraft(
            dishName: name,
            estimatedWeightGrams: try parseOptional(weight, field: "веса", rule: .portionWeight),
            calories: calories,
            proteinGrams: protein,
            fatGrams: fat,
            carbsGrams: carbs,
            components: componentDrafts,
            confidence: confidence,
            notes: notes
        )
    }
}

enum MealEntryFactory {
    static func makePhotoAIEntry(
        from draft: MealDraft,
        mealType: MealType,
        consumedAt: Date,
        imageLocalPath: String?,
        providerName: String
    ) throws -> MealEntry {
        try makeAIEntry(
            from: draft,
            mealType: mealType,
            consumedAt: consumedAt,
            imageLocalPath: imageLocalPath,
            providerName: providerName,
            source: .photoAI
        )
    }

    static func makeTextAIEntry(
        from draft: MealDraft,
        mealType: MealType,
        consumedAt: Date,
        providerName: String
    ) throws -> MealEntry {
        try makeAIEntry(
            from: draft,
            mealType: mealType,
            consumedAt: consumedAt,
            imageLocalPath: nil,
            providerName: providerName,
            source: .textAI
        )
    }

    private static func makeAIEntry(
        from draft: MealDraft,
        mealType: MealType,
        consumedAt: Date,
        imageLocalPath: String?,
        providerName: String,
        source: EntrySource
    ) throws -> MealEntry {
        try draft.validate()
        guard let calories = draft.calories else {
            throw MealDraftError.missingCalories
        }

        let components = draft.components.isEmpty
            ? [MealComponentDraft(
                name: draft.dishName,
                estimatedGrams: draft.estimatedWeightGrams,
                calories: draft.calories,
                proteinGrams: draft.proteinGrams,
                fatGrams: draft.fatGrams,
                carbsGrams: draft.carbsGrams
            )]
            : draft.components

        let foodComponents = components.map {
            FoodComponent(
                name: $0.name,
                estimatedGrams: $0.estimatedGrams ?? 0,
                calories: $0.calories ?? 0,
                protein: $0.proteinGrams ?? 0,
                fat: $0.fatGrams ?? 0,
                carbs: $0.carbsGrams ?? 0
            )
        }

        return MealEntry(
            consumedAt: consumedAt,
            name: draft.dishName,
            mealType: mealType,
            calories: calories,
            protein: draft.proteinGrams ?? 0,
            fat: draft.fatGrams ?? 0,
            carbs: draft.carbsGrams ?? 0,
            estimatedWeight: draft.estimatedWeightGrams,
            source: source,
            aiConfidence: draft.confidence,
            aiProvider: providerName,
            imageLocalPath: imageLocalPath,
            notes: draft.notes,
            components: foodComponents
        )
    }
}

private struct NullableValue<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        value = container.decodeNil() ? nil : try container.decode(Value.self)
    }
}

private func encodeNullable<Value: Encodable, Key: CodingKey>(
    _ value: Value?,
    into container: inout KeyedEncodingContainer<Key>,
    forKey key: Key
) throws {
    if let value {
        try container.encode(value, forKey: key)
    } else {
        try container.encodeNil(forKey: key)
    }
}

private func ensureKnownKeys<Key: CodingKey & CaseIterable>(
    in decoder: Decoder,
    for keyType: Key.Type
) throws where Key.AllCases: Collection {
    let container = try decoder.container(keyedBy: AnyCodingKey.self)
    let known = Set(keyType.allCases.map(\.stringValue))
    let actual = Set(container.allKeys.map(\.stringValue))
    let unknown = actual.subtracting(known)
    guard unknown.isEmpty else {
        throw DecodingError.dataCorrupted(.init(
            codingPath: container.codingPath,
            debugDescription: "Unknown JSON fields: \(unknown.sorted().joined(separator: ", "))",
            underlyingError: nil
        ))
    }
}

private struct AnyCodingKey: CodingKey {
    let stringValue: String
    let intValue: Int?

    init?(stringValue: String) {
        self.stringValue = stringValue
        intValue = nil
    }

    init?(intValue: Int) {
        stringValue = String(intValue)
        self.intValue = intValue
    }
}

private func parseOptional(
    _ text: String,
    field: String,
    rule: NutritionInputField,
    componentNumber: Int? = nil,
    componentName: String? = nil
) throws -> Double? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return nil }
    if FoodieNumberParser.isAmbiguousDecimal(trimmed) {
        throw MealDraftError.ambiguousNumber(
            field: field,
            componentNumber: componentNumber,
            componentName: componentName
        )
    }
    guard let value = FoodieNumberParser.validatedDouble(from: trimmed, field: rule) else {
        throw MealDraftError.invalidNutritionValue(field: field, rule: rule)
    }
    return value
}

private func parsedNutritionValues(
    calories: String,
    protein: String,
    fat: String,
    carbs: String
) -> NutritionValues? {
    guard
        let calories = FoodieNumberParser.validatedDouble(from: calories, field: .mealCalories),
        let protein = FoodieNumberParser.validatedDouble(from: protein, field: .mealMacroGrams),
        let fat = FoodieNumberParser.validatedDouble(from: fat, field: .mealMacroGrams),
        let carbs = FoodieNumberParser.validatedDouble(from: carbs, field: .mealMacroGrams)
    else { return nil }

    let values = NutritionValues(calories: calories, protein: protein, fat: fat, carbs: carbs)
    return values.isValid ? values : nil
}
