import SwiftData
import SwiftUI

struct FavoriteFoodsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(FavoriteFoodStore.storageKey) private var favoritesData = Data()

    let targetDate: Date
    let onSaved: () -> Void

    @State private var editorRoute: FavoriteFoodEditorRoute?
    @State private var pendingDeletion: FavoriteFood?
    @State private var message: String?

    private var favorites: [FavoriteFood] {
        FavoriteFoodStore.decode(favoritesData)
    }

    var body: some View {
        Group {
#if os(macOS)
        VStack(spacing: 0) {
            MobileMacNavigationBar(title: "Избранные продукты", onBack: { dismiss() })
            favoriteList
        }
        .navigationBarBackButtonHidden(true)
#else
        favoriteList
            .navigationTitle(AppLocalization.string("Избранные продукты"))
            .navigationBarTitleDisplayMode(.inline)
#endif
        }
            .sheet(item: $editorRoute) { route in
                NavigationStack {
                    FavoriteFoodEditorView(food: route.food) { food in
                        save(food)
                    }
                }
                .presentationDragIndicator(.visible)
#if os(macOS)
                .frame(width: MobileMacLayout.windowWidth, height: MobileMacLayout.windowHeight)
#endif
            }
            .confirmationDialog(
                AppLocalization.string("Удалить продукт из избранного?"),
                isPresented: Binding(
                    get: { pendingDeletion != nil },
                    set: { if !$0 { pendingDeletion = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button(AppLocalization.string("Удалить"), role: .destructive) {
                    deletePendingFavorite()
                }
                Button(AppLocalization.string("Отмена"), role: .cancel) {
                    pendingDeletion = nil
                }
            } message: {
                if let pendingDeletion {
                    Text(pendingDeletion.name)
                }
            }
            .alert(
                AppLocalization.string("Избранные продукты"),
                isPresented: Binding(
                    get: { message != nil },
                    set: { if !$0 { message = nil } }
                )
            ) {
                Button(AppLocalization.string("Понятно"), role: .cancel) { message = nil }
            } message: {
                Text(message ?? "")
            }
    }

    private var favoriteList: some View {
        List {
            Section {
                Button {
                    editorRoute = .create
                } label: {
                    Label(AppLocalization.string("Добавить свой продукт"), systemImage: "plus")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityIdentifier("favorites.add")
            }

            if favorites.isEmpty {
                ContentUnavailableView(
                    AppLocalization.string("Пока нет избранных продуктов"),
                    systemImage: "star",
                    description: Text(AppLocalization.string("Добавьте продукт с пищевой ценностью на 100 г, чтобы быстро заносить его в дневник."))
                )
                .listRowBackground(Color.clear)
            } else {
                Section(AppLocalization.string("Ваши продукты")) {
                    ForEach(favorites) { food in
                        HStack(spacing: 8) {
                            NavigationLink {
                                FavoriteFoodQuickAddView(
                                    food: food,
                                    targetDate: targetDate,
                                    onSaved: onSaved
                                )
                            } label: {
                                FavoriteFoodRow(food: food)
                            }
                            .buttonStyle(.plain)

                            Menu {
                                Button {
                                    editorRoute = .edit(food)
                                } label: {
                                    Label(AppLocalization.string("Изменить"), systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    pendingDeletion = food
                                } label: {
                                    Label(AppLocalization.string("Удалить"), systemImage: "trash")
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                                    .font(.body)
                                    .foregroundStyle(.secondary)
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .menuStyle(.borderlessButton)
#if os(macOS)
                            .padding(.trailing, 32)
#endif
                            .accessibilityLabel(AppLocalization.format("Действия для %@", food.name))
                        }
                        .accessibilityIdentifier("favorites.item.\(food.id.uuidString)")
                    }
                }
            }
        }
#if os(iOS)
        .listStyle(.insetGrouped)
#else
        .listStyle(.inset)
#endif
    }

    private func save(_ food: FavoriteFood) {
        var updated = favorites
        if let index = updated.firstIndex(where: { $0.id == food.id }) {
            updated[index] = food
        } else {
            updated.insert(food, at: 0)
        }
        do {
            favoritesData = try FavoriteFoodStore.encode(updated)
        } catch {
            message = AppLocalization.string("Не удалось сохранить избранный продукт. Попробуйте ещё раз.")
        }
    }

    private func deletePendingFavorite() {
        guard let pendingDeletion else { return }
        do {
            favoritesData = try FavoriteFoodStore.encode(favorites.filter { $0.id != pendingDeletion.id })
        } catch {
            message = AppLocalization.string("Не удалось удалить избранный продукт. Попробуйте ещё раз.")
        }
        self.pendingDeletion = nil
    }
}

private struct FavoriteFoodRow: View {
    let food: FavoriteFood

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "star.fill")
                .foregroundStyle(.orange)
                .frame(width: 36, height: 36)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(food.name)
                    .font(.headline)
                    .lineLimit(2)
                Text(AppLocalization.favoriteFoodRow(
                    calories: food.caloriesPer100Grams.foodieWholeNumber,
                    portion: food.defaultPortionGrams.foodieNumber
                ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

private enum FavoriteFoodEditorRoute: Identifiable {
    case create
    case edit(FavoriteFood)

    var id: String {
        switch self {
        case .create:
            "create"
        case .edit(let food):
            food.id.uuidString
        }
    }

    var food: FavoriteFood? {
        if case .edit(let food) = self { return food }
        return nil
    }
}

private struct FavoriteFoodEditorView: View {
    @Environment(\.dismiss) private var dismiss

    let food: FavoriteFood?
    let onSave: (FavoriteFood) -> Void

    @State private var name: String
    @State private var calories: String
    @State private var protein: String
    @State private var fat: String
    @State private var carbs: String
    @State private var portion: String
    @State private var validationMessage: String?
    @AccessibilityFocusState(for: .voiceOver) private var isValidationFocused: Bool

    init(food: FavoriteFood?, onSave: @escaping (FavoriteFood) -> Void) {
        self.food = food
        self.onSave = onSave
        _name = State(initialValue: food?.name ?? "")
        _calories = State(initialValue: food?.caloriesPer100Grams.foodieEditableNumber ?? "")
        _protein = State(initialValue: food?.proteinPer100Grams.foodieEditableNumber ?? "0")
        _fat = State(initialValue: food?.fatPer100Grams.foodieEditableNumber ?? "0")
        _carbs = State(initialValue: food?.carbsPer100Grams.foodieEditableNumber ?? "0")
        _portion = State(initialValue: food?.defaultPortionGrams.foodieEditableNumber ?? "100")
    }

    var body: some View {
        Group {
#if os(macOS)
        VStack(spacing: 0) {
            MobileMacNavigationBar(
                title: food == nil ? "Новый продукт" : "Изменить продукт",
                onBack: { dismiss() }
            )
            editorForm
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                if let validationMessage {
                    FavoriteFoodValidationNotice(message: validationMessage)
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityFocused($isValidationFocused)
                        .accessibilityIdentifier("favorite-food.validation")
                }
                MobileMacPrimaryButton(title: "Сохранить", action: save)
            }
            .padding(16)
            .background(.thinMaterial)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationBarBackButtonHidden(true)
#else
        editorForm
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let validationMessage {
                    FavoriteFoodValidationNotice(message: validationMessage)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityFocused($isValidationFocused)
                        .accessibilityIdentifier("favorite-food.validation")
                        .padding()
                        .background(.thinMaterial)
                }
            }
            .navigationTitle(AppLocalization.string(food == nil ? "Новый продукт" : "Изменить продукт"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(AppLocalization.string("Отмена")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(AppLocalization.string("Сохранить"), action: save)
                    .fontWeight(.semibold)
                }
            }
#endif
        }
            .onChange(of: [name, calories, protein, fat, carbs, portion]) { _, _ in clearValidation() }
    }

#if os(macOS)
    private var editorForm: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                macOSFormSection("Продукт") {
                    macOSFormRow(label: "Название продукта") {
                        MobileMacTextField(text: $name, placeholder: "")
                            .accessibilityLabel(AppLocalization.string("Название продукта"))
                    }
                    numericField("Калории на 100 г", text: $calories)
                }

                macOSFormSection("На 100 г") {
                    numericField("Белки, г", text: $protein)
                    numericField("Жиры, г", text: $fat)
                    numericField("Углеводы, г", text: $carbs)
                }

                macOSFormSection("Быстрая порция") {
                    numericField("Порция по умолчанию, г", text: $portion)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 24)
            .frame(width: MobileMacLayout.windowWidth, alignment: .topLeading)
        }
    }

    private func numericField(_ title: String, text: Binding<String>) -> some View {
        macOSFormRow(label: title) {
            MobileMacTextField(text: text, placeholder: "")
                .accessibilityLabel(AppLocalization.string(title))
        }
    }
#else
    private var editorForm: some View {
        Form {
            Section(AppLocalization.string("Продукт")) {
                TextField(AppLocalization.string("Название продукта"), text: $name)
                    .textInputAutocapitalization(.sentences)
                numericField("Калории на 100 г", text: $calories)
            }

            Section(AppLocalization.string("На 100 г")) {
                numericField("Белки, г", text: $protein)
                numericField("Жиры, г", text: $fat)
                numericField("Углеводы, г", text: $carbs)
            }

            Section(AppLocalization.string("Быстрая порция")) {
                numericField("Порция по умолчанию, г", text: $portion)
            }
        }
    }

    private func numericField(_ title: String, text: Binding<String>) -> some View {
        TextField(AppLocalization.string(title), text: text)
            .keyboardType(.decimalPad)
    }
#endif

    private func save() {
        do {
            let food = try FavoriteFood.validated(
                id: food?.id ?? UUID(),
                name: name,
                caloriesPer100Grams: try value(calories, required: true, error: .invalidCalories),
                proteinPer100Grams: try value(protein, required: false, error: .invalidProtein),
                fatPer100Grams: try value(fat, required: false, error: .invalidFat),
                carbsPer100Grams: try value(carbs, required: false, error: .invalidCarbs),
                defaultPortionGrams: try value(portion, required: true, error: .invalidPortion)
            )
            onSave(food)
            dismiss()
        } catch let error as FavoriteFoodValidationError {
            showValidation(error.localizedDescription)
        } catch {
            showValidation(AppLocalization.string("Проверьте введённые значения."))
        }
    }

    private func showValidation(_ message: String) {
        validationMessage = message
        isValidationFocused = true
    }

    private func clearValidation() {
        if validationMessage == AppLocalization.ambiguousNumber,
           [calories, protein, fat, carbs, portion].contains(where: { FoodieNumberParser.isAmbiguousDecimal($0) }) {
            return
        }
        validationMessage = nil
        isValidationFocused = false
    }

    private func value(
        _ text: String,
        required: Bool,
        error: FavoriteFoodValidationError
    ) throws -> Double {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !required && trimmed.isEmpty { return 0 }
        if FoodieNumberParser.isAmbiguousDecimal(trimmed) {
            throw FavoriteFoodValidationError.ambiguousNumber
        }
        guard let value = FoodieNumberParser.double(from: trimmed) else {
            throw error
        }
        return value
    }
}

private struct FavoriteFoodQuickAddView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let food: FavoriteFood
    let onSaved: () -> Void

    @State private var portion: String
    @State private var mealType: MealType = .lunch
    @State private var consumedAt: Date
    @State private var validationMessage: String?
    @AccessibilityFocusState(for: .voiceOver) private var isValidationFocused: Bool

    init(food: FavoriteFood, targetDate: Date, onSaved: @escaping () -> Void) {
        self.food = food
        self.onSaved = onSaved
        _portion = State(initialValue: food.defaultPortionGrams.foodieEditableNumber)
        _consumedAt = State(initialValue: targetDate.foodieSettingTime(of: .now))
    }

    private var servingGrams: Double? {
        FoodieNumberParser.double(from: portion)
    }

    private var servingNutrition: NutritionValues? {
        guard let servingGrams, servingGrams > 0 else { return nil }
        return food.nutrition(for: servingGrams)
    }

    var body: some View {
        Group {
#if os(macOS)
        VStack(spacing: 0) {
            MobileMacNavigationBar(title: "Добавить продукт", onBack: { dismiss() })
            quickAddForm
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                if let validationMessage {
                    FavoriteFoodValidationNotice(message: validationMessage)
                        .font(.footnote)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityFocused($isValidationFocused)
                        .accessibilityIdentifier("favorite-quick-add.validation")
                }
                MobileMacPrimaryButton(title: "Добавить в дневник", action: save)
            }
            .padding(16)
            .background(.thinMaterial)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationBarBackButtonHidden(true)
#else
        quickAddForm
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let validationMessage {
                    FavoriteFoodValidationNotice(message: validationMessage)
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityFocused($isValidationFocused)
                        .padding()
                        .background(.thinMaterial)
                }
            }
            .navigationTitle(AppLocalization.string("Добавить продукт"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(AppLocalization.string("Назад")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(AppLocalization.string("Добавить"), action: save)
                        .fontWeight(.semibold)
                }
            }
#endif
        }
            .onChange(of: portion) { _, _ in clearValidation() }
            .onChange(of: consumedAt) { _, _ in clearValidation() }
    }

#if os(macOS)
    private var quickAddForm: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                macOSFormSection("Продукт") {
                    macOSFormRow(label: "Название") {
                        Text(food.name)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    favoriteFoodMacValueRow(
                        "Калории на 100 г",
                        value: AppLocalization.mealCalories(calories: food.caloriesPer100Grams.foodieWholeNumber)
                    )
                    macOSFormRow(label: "Порция, г") {
                        MobileMacTextField(text: $portion, placeholder: "")
                            .accessibilityLabel(AppLocalization.string("Порция, г"))
                    }
                }

                if let servingNutrition {
                    macOSFormSection("Пищевая ценность порции") {
                        favoriteFoodMacValueRow(
                            "Калории",
                            value: AppLocalization.mealCalories(calories: servingNutrition.calories.foodieWholeNumber)
                        )
                        favoriteFoodMacValueRow(
                            "Белки",
                            value: "\(servingNutrition.protein.foodieNumber) \(AppLocalization.string("г"))"
                        )
                        favoriteFoodMacValueRow(
                            "Жиры",
                            value: "\(servingNutrition.fat.foodieNumber) \(AppLocalization.string("г"))"
                        )
                        favoriteFoodMacValueRow(
                            "Углеводы",
                            value: "\(servingNutrition.carbs.foodieNumber) \(AppLocalization.string("г"))"
                        )
                    }
                }

                macOSFormSection("Тип приёма пищи") {
                    macOSFormRow(label: "Приём пищи") {
                        MobileMacMealTypePicker(selection: $mealType)
                    }
                    macOSFormRow(label: "Дата и время") {
                        MobileMacDateField(date: $consumedAt)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 24)
            .frame(width: MobileMacLayout.windowWidth, alignment: .topLeading)
        }
    }
#else
    private var quickAddForm: some View {
        Form {
            Section(AppLocalization.string("Продукт")) {
                LabeledContent(AppLocalization.string("Название"), value: food.name)
                LabeledContent(
                    AppLocalization.string("Калории на 100 г"),
                    value: AppLocalization.mealCalories(calories: food.caloriesPer100Grams.foodieWholeNumber)
                )
                TextField(AppLocalization.string("Порция, г"), text: $portion)
                    .keyboardType(.decimalPad)
            }

            if let servingNutrition {
                Section(AppLocalization.string("Пищевая ценность порции")) {
                    LabeledContent(AppLocalization.string("Калории"), value: AppLocalization.mealCalories(calories: servingNutrition.calories.foodieWholeNumber))
                    LabeledContent(AppLocalization.string("Белки"), value: "\(servingNutrition.protein.foodieNumber) \(AppLocalization.string("г"))")
                    LabeledContent(AppLocalization.string("Жиры"), value: "\(servingNutrition.fat.foodieNumber) \(AppLocalization.string("г"))")
                    LabeledContent(AppLocalization.string("Углеводы"), value: "\(servingNutrition.carbs.foodieNumber) \(AppLocalization.string("г"))")
                }
            }

            Section(AppLocalization.string("Тип приёма пищи")) {
#if os(macOS)
                MobileMacMealTypePicker(selection: $mealType)
#else
                Picker(AppLocalization.string("Тип приёма пищи"), selection: $mealType) {
                    ForEach(MealType.allCases) { type in
                        Text(type.title).tag(type)
                    }
                }
#endif
                DatePicker(
                    AppLocalization.string("Дата и время"),
                    selection: $consumedAt,
                    displayedComponents: [.date, .hourAndMinute]
                )
            }

        }
    }
#endif

    private func save() {
        if FoodieNumberParser.isAmbiguousDecimal(portion) {
            showValidation(AppLocalization.ambiguousNumber)
            return
        }
        guard let servingGrams, servingGrams > 0,
              NutritionInputField.portionWeight.accepts(servingGrams) else {
            showValidation(FavoriteFoodValidationError.invalidPortion.localizedDescription)
            return
        }
        let nutrition = food.nutrition(for: servingGrams)
        guard NutritionInputField.mealCalories.accepts(nutrition.calories) else {
            showValidation(AppLocalization.invalidValue(field: "Калории", rule: .mealCalories))
            return
        }
        for (value, field, rule) in [
            (nutrition.protein, "Белки", NutritionInputField.mealMacroGrams),
            (nutrition.fat, "Жиры", NutritionInputField.mealMacroGrams),
            (nutrition.carbs, "Углеводы", NutritionInputField.mealMacroGrams)
        ] where !rule.accepts(value) {
            showValidation(AppLocalization.invalidValue(field: field, rule: rule))
            return
        }

        let component = FoodComponent(
            name: food.name,
            estimatedGrams: servingGrams,
            calories: nutrition.calories,
            protein: nutrition.protein,
            fat: nutrition.fat,
            carbs: nutrition.carbs
        )
        let entry = MealEntry(
            consumedAt: consumedAt,
            name: food.name,
            mealType: mealType,
            calories: nutrition.calories,
            protein: nutrition.protein,
            fat: nutrition.fat,
            carbs: nutrition.carbs,
            estimatedWeight: servingGrams,
            components: [component]
        )
        modelContext.insert(entry)
        do {
            try modelContext.save()
            onSaved()
            dismiss()
        } catch {
            modelContext.delete(entry)
            showValidation(AppLocalization.string("Не удалось сохранить запись. Проверьте данные и попробуйте ещё раз."))
        }
    }

    private func showValidation(_ message: String) {
        validationMessage = message
        isValidationFocused = true
    }

    private func clearValidation() {
        if validationMessage == AppLocalization.ambiguousNumber,
           FoodieNumberParser.isAmbiguousDecimal(portion) {
            return
        }
        validationMessage = nil
        isValidationFocused = false
    }
}

#if os(macOS)
private func favoriteFoodMacValueRow(_ label: String, value: String) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 12) {
        Text(AppLocalization.string(label))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        Spacer(minLength: 8)
        Text(value)
            .multilineTextAlignment(.trailing)
            .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
}
#endif

private struct FavoriteFoodValidationNotice: View {
    let message: String

    var body: some View {
        Label {
            Text(message)
                .foregroundStyle(.primary)
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
        }
        .accessibilityAddTraits(.isStaticText)
    }
}
