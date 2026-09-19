import Foundation

enum GeminiPrompt {
    static var mealPhotoAnalysis: String {
        mealPhotoAnalysis(for: .current)
    }

    static func mealPhotoAnalysis(for language: AppLanguage) -> String {
        switch language {
        case .russian:
            return russianMealPhotoAnalysis
        case .english:
            return englishMealPhotoAnalysis
        }
    }

    private static let russianMealPhotoAnalysis = """
    Ты анализируешь фотографию еды для локального дневника питания.

    Правила анализа:
    1. Описывай только то, что визуально видно на фотографии. Не придумывай скрытые ингредиенты, рецепт, бренд или способ приготовления.
    2. Если значение нельзя разумно оценить по фото, возвращай null. Не подставляй ноль вместо неизвестного.
    3. Калории, вес и макронутриенты являются приблизительной оценкой, а не медицинской рекомендацией.
    4. В components перечисляй только видимые основные компоненты блюда. Не создавай фиктивные компоненты.
    5. confidence оценивай по уверенности в визуальной идентификации блюда и количества.
    6. uncertainties заполни короткими конкретными причинами неопределённости, например «размер порции неизвестен».
    7. Верни только один JSON-объект по заданной схеме: без Markdown, пояснений, комментариев и лишних полей.

    Поля с единицами измерения:
    - estimated_weight_grams, protein_grams, fat_grams и carbs_grams — граммы.
    - calories — килокалории.
    """

    private static let englishMealPhotoAnalysis = """
    You analyze a food photo for a local food diary.

    Analysis rules:
    1. Describe only what is visibly present in the photo. Do not invent hidden ingredients, a recipe, a brand, or a cooking method.
    2. If a value cannot be reasonably estimated from the photo, return null. Do not use zero for an unknown value.
    3. Calories, weight, and macronutrients are approximate estimates, not medical advice.
    4. In components, list only the main food components that are visible. Do not create fictional components.
    5. Set confidence according to how certain the visual identification and quantity estimate are.
    6. Fill uncertainties with short, concrete reasons for uncertainty, such as "serving size is unknown".
    7. Return exactly one JSON object matching the given schema: no Markdown, explanations, comments, or extra fields.

    Units:
    - estimated_weight_grams, protein_grams, fat_grams, and carbs_grams are grams.
    - calories are kilocalories.
    """

    static let responseSchema = GeminiJSONSchema(
        type: .single("object"),
        description: "Strict editable meal draft produced from visible food in one photo.",
        properties: [
            "schema_version": .init(type: .single("integer"), description: "Contract version."),
            "dish_name": .init(type: .single("string"), description: "Short visible dish name."),
            "estimated_weight_grams": .init(type: .nullable("number"), description: "Estimated serving weight in grams, or null when unknown."),
            "calories": .init(type: .nullable("number"), description: "Estimated kilocalories, or null when unknown."),
            "protein_grams": .init(type: .nullable("number"), description: "Estimated protein in grams, or null when unknown."),
            "fat_grams": .init(type: .nullable("number"), description: "Estimated fat in grams, or null when unknown."),
            "carbs_grams": .init(type: .nullable("number"), description: "Estimated carbohydrates in grams, or null when unknown."),
            "components": .init(
                type: .single("array"),
                description: "Visible main food components.",
                items: .init(
                    type: .single("object"),
                    properties: [
                        "name": .init(type: .single("string")),
                        "estimated_grams": .init(type: .nullable("number")),
                        "calories": .init(type: .nullable("number")),
                        "protein_grams": .init(type: .nullable("number")),
                        "fat_grams": .init(type: .nullable("number")),
                        "carbs_grams": .init(type: .nullable("number"))
                    ],
                    required: [
                        "name",
                        "estimated_grams",
                        "calories",
                        "protein_grams",
                        "fat_grams",
                        "carbs_grams"
                    ],
                    additionalProperties: false
                ),
                maxItems: 20
            ),
            "confidence": .init(
                type: .single("string"),
                description: "Confidence in the visual estimate.",
                enumValues: ["low", "medium", "high"]
            ),
            "uncertainties": .init(
                type: .single("array"),
                description: "Short reasons why the estimate may be uncertain.",
                items: .init(type: .single("string")),
                maxItems: 20
            ),
            "notes": .init(type: .single("string"), description: "Short neutral note for the editable draft.")
        ],
        required: [
            "schema_version",
            "dish_name",
            "estimated_weight_grams",
            "calories",
            "protein_grams",
            "fat_grams",
            "carbs_grams",
            "components",
            "confidence",
            "uncertainties",
            "notes"
        ],
        additionalProperties: false
    )
}

final class GeminiJSONSchema: Encodable {
    enum SchemaType: Encodable {
        case single(String)
        case nullable(String)

        func encode(to encoder: Encoder) throws {
            switch self {
            case let .single(value):
                var container = encoder.singleValueContainer()
                try container.encode(value)
            case let .nullable(value):
                var container = encoder.unkeyedContainer()
                try container.encode(value)
                try container.encode("null")
            }
        }
    }

    let type: SchemaType
    let description: String?
    let properties: [String: GeminiJSONSchema]?
    let required: [String]?
    let items: GeminiJSONSchema?
    let enumValues: [String]?
    let additionalProperties: Bool?
    let maxItems: Int?

    init(
        type: SchemaType,
        description: String? = nil,
        properties: [String: GeminiJSONSchema]? = nil,
        required: [String]? = nil,
        items: GeminiJSONSchema? = nil,
        enumValues: [String]? = nil,
        additionalProperties: Bool? = nil,
        maxItems: Int? = nil
    ) {
        self.type = type
        self.description = description
        self.properties = properties
        self.required = required
        self.items = items
        self.enumValues = enumValues
        self.additionalProperties = additionalProperties
        self.maxItems = maxItems
    }

    enum CodingKeys: String, CodingKey {
        case type
        case description
        case properties
        case required
        case items
        case enumValues = "enum"
        case additionalProperties
        case maxItems
    }
}
