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

        for value in [estimatedGrams, calories, proteinGrams, fatGrams, carbsGrams].compactMap({ $0 }) {
            guard value.isFinite, value >= 0 else {
                throw MealDraftError.invalidValue("component nutrition")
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
        guard dishName.count <= 200 else {
            throw MealDraftError.invalidValue("dish_name")
        }
        for value in [estimatedWeightGrams, calories, proteinGrams, fatGrams, carbsGrams].compactMap({ $0 }) {
            guard value.isFinite, value >= 0 else {
                throw MealDraftError.invalidValue("nutrition")
            }
        }
        guard components.count <= 20 else {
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
        guard notes.count <= 2_000 else {
            throw MealDraftError.invalidValue("notes")
        }
    }
}

enum MealDraftError: LocalizedError, Equatable {
    case unsupportedSchemaVersion(Int)
    case emptyDishName
    case emptyComponentName
    case invalidValue(String)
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
        case let .invalidValue(field):
            AppLocalization.invalidValue(field: field)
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
        estimatedGrams = draft.estimatedGrams.map { String(describing: $0) } ?? ""
        calories = draft.calories.map { String(describing: $0) } ?? ""
        proteinGrams = draft.proteinGrams.map { String(describing: $0) } ?? ""
        fatGrams = draft.fatGrams.map { String(describing: $0) } ?? ""
        carbsGrams = draft.carbsGrams.map { String(describing: $0) } ?? ""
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

    func makeDraft() throws -> MealComponentDraft {
        MealComponentDraft(
            name: name,
            estimatedGrams: try parseOptional(estimatedGrams, field: "веса компонента"),
            calories: try parseOptional(calories, field: "калорий компонента"),
            proteinGrams: try parseOptional(proteinGrams, field: "белка компонента"),
            fatGrams: try parseOptional(fatGrams, field: "жиров компонента"),
            carbsGrams: try parseOptional(carbsGrams, field: "углеводов компонента")
        )
    }

    var nutritionValues: NutritionValues? {
        guard
            let calories = FoodieNumberParser.double(from: calories),
            let protein = FoodieNumberParser.double(from: proteinGrams),
            let fat = FoodieNumberParser.double(from: fatGrams),
            let carbs = FoodieNumberParser.double(from: carbsGrams)
        else { return nil }

        let values = NutritionValues(calories: calories, protein: protein, fat: fat, carbs: carbs)
        return values.isValid ? values : nil
    }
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
        weight = draft.estimatedWeightGrams.map { String(describing: $0) } ?? ""
        calories = draft.calories.map { String(describing: $0) } ?? ""
        protein = draft.proteinGrams.map { String(describing: $0) } ?? ""
        fat = draft.fatGrams.map { String(describing: $0) } ?? ""
        carbs = draft.carbsGrams.map { String(describing: $0) } ?? ""
        notes = draft.notes
        components = draft.components.map(MealComponentEditorState.init)
        confidence = draft.confidence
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
    }

    var nutritionValues: NutritionValues? {
        guard
            let calories = FoodieNumberParser.double(from: calories),
            let protein = FoodieNumberParser.double(from: protein),
            let fat = FoodieNumberParser.double(from: fat),
            let carbs = FoodieNumberParser.double(from: carbs)
        else { return nil }

        let values = NutritionValues(calories: calories, protein: protein, fat: fat, carbs: carbs)
        return values.isValid ? values : nil
    }

    private var completeComponentNutrition: NutritionValues? {
        guard !components.isEmpty else { return nil }
        let values = components.compactMap(\.nutritionValues)
        guard values.count == components.count else { return nil }
        return NutritionCalculator.total(for: values)
    }

    mutating func recalculateNutritionFromComponents() {
        guard let total = completeComponentNutrition else { return }
        calories = String(describing: total.calories)
        protein = String(describing: total.protein)
        fat = String(describing: total.fat)
        carbs = String(describing: total.carbs)
    }

    func makeDraft() throws -> MealDraft {
        let componentDrafts = try components.map { try $0.makeDraft() }
        let calories = try parseOptional(calories, field: "калорий")
        let protein = try parseOptional(protein, field: "белка")
        let fat = try parseOptional(fat, field: "жиров")
        let carbs = try parseOptional(carbs, field: "углеводов")

        return try MealDraft(
            dishName: name,
            estimatedWeightGrams: try parseOptional(weight, field: "веса"),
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

private func parseOptional(_ text: String, field: String) throws -> Double? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return nil }
    guard let value = FoodieNumberParser.double(from: trimmed), value.isFinite, value >= 0 else {
        throw MealDraftError.invalidValue(field)
    }
    return value
}
