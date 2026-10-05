import SwiftData
import SwiftUI

private struct MealFavoriteEditorInput: Identifiable {
    let id = UUID()
    let name: String
    let nutrition: NutritionValues
    let suggestedPortionGrams: Double?
}

struct MealDetailView: View {
    private enum ValidationField: Equatable {
        case name, weight, calories, protein, fat, carbs, save
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let entry: MealEntry
    private let initialNutrition: NutritionValues
    private let initialName: String
    private let initialWeight: Double?

    @State private var name: String
    @State private var weight: String
    @State private var calories: String
    @State private var protein: String
    @State private var fat: String
    @State private var carbs: String
    @State private var mealType: MealType
    @State private var consumedAt: Date
    @State private var validationMessage: String?
    @State private var validationField: ValidationField?
    @AccessibilityFocusState(for: .voiceOver) private var isValidationFocused: Bool
    @State private var isDeleteConfirmationPresented = false
    @State private var favoriteEditorInput: MealFavoriteEditorInput?
    @State private var deletionMessage: String?
    @State private var dismissAfterDeletionMessage = false

    init(entry: MealEntry) {
        self.entry = entry
        initialNutrition = entry.nutritionValues
        initialName = entry.name
        initialWeight = entry.estimatedWeight
        _name = State(initialValue: entry.name)
        _weight = State(initialValue: entry.estimatedWeight?.foodieEditableNumber ?? "")
        _calories = State(initialValue: entry.calories.foodieEditableNumber)
        _protein = State(initialValue: entry.protein.foodieEditableNumber)
        _fat = State(initialValue: entry.fat.foodieEditableNumber)
        _carbs = State(initialValue: entry.carbs.foodieEditableNumber)
        _mealType = State(initialValue: entry.mealType)
        _consumedAt = State(initialValue: entry.consumedAt)
    }

    var body: some View {
        Group {
#if os(macOS)
        VStack(spacing: 0) {
            MobileMacNavigationBar(title: "Запись", onBack: { dismiss() })

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    macOSFormSection("Блюдо") {
                        macOSFormRow(label: "Название") {
                            MobileMacTextField(text: $name, placeholder: "Название блюда")
                                .accessibilityLabel(AppLocalization.string("Название блюда"))
                        }
                        macOSFormRow(label: "Вес порции, г") {
                            MobileMacTextField(text: $weight, placeholder: "Вес порции")
                                .accessibilityLabel(AppLocalization.string("Вес порции, г"))
                        }
                        macOSFormRow(label: "Дата и время") {
                            MobileMacDateField(date: $consumedAt)
                        }
                    }

                    macOSFormSection("Тип приёма пищи") {
                        macOSFormRow(label: "Приём пищи") {
                            MobileMacMealTypePicker(selection: $mealType)
                        }
                    }

                    macOSFormSection("Пищевая ценность") {
                        nutritionField("Калории", text: $calories, unit: "ккал")
                        nutritionField("Белки", text: $protein, unit: "г")
                        nutritionField("Жиры", text: $fat, unit: "г")
                        nutritionField("Углеводы", text: $carbs, unit: "г")
                    }

                    macOSFormSection("Избранное") {
                        favoriteActionButton
                    }

                    macOSFormSection("Опасная зона") {
                        Button(role: .destructive) {
                            isDeleteConfirmationPresented = true
                        } label: {
                            Label(AppLocalization.string("Удалить запись"), systemImage: "trash")
                                .labelStyle(.titleAndIcon)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.red)
                                .frame(maxWidth: .infinity)
                                .frame(height: 42)
                                .background(
                                    .red.opacity(0.1),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                                .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 24)
                .frame(width: 390, alignment: .topLeading)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    if let validationMessage {
                        Label(validationMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityAddTraits(.isStaticText)
                            .accessibilityFocused($isValidationFocused)
                            .accessibilityIdentifier("meal-detail.validation")
                    }

                    MobileMacPrimaryButton(title: "Сохранить") {
                        save()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.thinMaterial)
            }
        }
        .navigationBarBackButtonHidden(true)
#else
        Form {
            Section("Блюдо") {
                TextField("Название блюда", text: $name)
                TextField("Вес порции, г", text: $weight)
#if os(iOS)
                    .keyboardType(.decimalPad)
#endif
                DatePicker("Дата и время", selection: $consumedAt, displayedComponents: [.date, .hourAndMinute])
            }

            Section("Тип приёма пищи") {
                Picker(selection: $mealType) {
                    ForEach(MealType.allCases) { type in
                        Text(type.title).tag(type)
                    }
                } label: {
                    Text("Тип приёма пищи")
                }
            }

            Section("Пищевая ценность") {
                nutritionField("Калории", text: $calories, unit: "ккал")
                nutritionField("Белки", text: $protein, unit: "г")
                nutritionField("Жиры", text: $fat, unit: "г")
                nutritionField("Углеводы", text: $carbs, unit: "г")
            }

            Section {
                favoriteActionButton
            }

            if let validationMessage {
                Section {
                    Label(validationMessage, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .accessibilityFocused($isValidationFocused)
                }
            }

            Section {
                Button("Удалить запись", role: .destructive) {
                    isDeleteConfirmationPresented = true
                }
            }
        }
        .navigationTitle("Запись")
        .navigationBarTitleDisplayMode(.inline)
#endif
        }
        .sheet(item: $favoriteEditorInput) { input in
            NavigationStack {
                MealFavoriteEditorView(
                    name: input.name,
                    nutrition: input.nutrition,
                    suggestedPortionGrams: input.suggestedPortionGrams
                )
            }
            .presentationDragIndicator(.visible)
#if os(macOS)
            .frame(width: MobileMacLayout.windowWidth, height: MobileMacLayout.windowHeight)
#endif
        }
        .onChange(of: name) { _, value in updateNameValidation(value) }
        .onChange(of: weight) { _, value in
            clearValidationIfCorrected(.weight, isValid: isValidNumericEdit(
                value, rule: .portionWeight, previousValue: initialWeight, allowsBlank: true
            ))
        }
        .onChange(of: calories) { _, value in
            clearValidationIfCorrected(.calories, isValid: isValidNumericEdit(
                value, rule: .mealCalories, previousValue: initialNutrition.calories, allowsBlank: false
            ))
        }
        .onChange(of: protein) { _, value in
            clearValidationIfCorrected(.protein, isValid: isValidNumericEdit(
                value, rule: .mealMacroGrams, previousValue: initialNutrition.protein, allowsBlank: true
            ))
        }
        .onChange(of: fat) { _, value in
            clearValidationIfCorrected(.fat, isValid: isValidNumericEdit(
                value, rule: .mealMacroGrams, previousValue: initialNutrition.fat, allowsBlank: true
            ))
        }
        .onChange(of: carbs) { _, value in
            clearValidationIfCorrected(.carbs, isValid: isValidNumericEdit(
                value, rule: .mealMacroGrams, previousValue: initialNutrition.carbs, allowsBlank: true
            ))
        }
#if os(iOS)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Сохранить") {
                    save()
                }
                .fontWeight(.semibold)
            }
        }
#endif
        .confirmationDialog(
            "Удалить эту запись?",
            isPresented: $isDeleteConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("Удалить", role: .destructive) {
                deleteEntry()
            }
            Button("Отмена", role: .cancel) {}
        }
        .alert("Удалить запись", isPresented: Binding(
            get: { deletionMessage != nil },
            set: { if !$0 { deletionMessage = nil } }
        )) {
            Button("Готово", role: .cancel) {
                let shouldDismiss = dismissAfterDeletionMessage
                deletionMessage = nil
                dismissAfterDeletionMessage = false
                if shouldDismiss { dismiss() }
            }
        } message: {
            Text(deletionMessage ?? "")
        }
    }

    private func nutritionField(_ title: String, text: Binding<String>, unit: String) -> some View {
#if os(macOS)
        macOSFormRow(label: title) {
            HStack(spacing: 8) {
                MobileMacTextField(text: text, placeholder: title)
                    .accessibilityLabel(AppLocalization.string(title))
                Text(AppLocalization.string(unit))
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 24, alignment: .trailing)
            }
            .frame(maxWidth: .infinity)
        }
#else
        HStack {
            TextField(AppLocalization.string(title), text: text)
#if os(iOS)
                .keyboardType(.decimalPad)
#endif
            Text(AppLocalization.string(unit))
                .foregroundStyle(.secondary)
        }
#endif
    }

    private var favoriteActionButton: some View {
        Button {
            presentFavoriteEditor()
        } label: {
            Label(
                AppLocalization.string("Добавить в избранное"),
                systemImage: "star"
            )
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityIdentifier("meal-detail.add-favorite")
    }

    private func presentFavoriteEditor() {
        guard let caloriesValue = validValue(
                  from: calories,
                  field: "калорий",
                  rule: .mealCalories,
                  previousValue: initialNutrition.calories,
                  validationField: .calories
              ),
              let proteinValue = optionalMacroValue(
                  protein,
                  field: "белка",
                  previousValue: initialNutrition.protein,
                  validationField: .protein
              ),
              let fatValue = optionalMacroValue(
                  fat,
                  field: "жиров",
                  previousValue: initialNutrition.fat,
                  validationField: .fat
              ),
              let carbsValue = optionalMacroValue(
                  carbs,
                  field: "углеводов",
                  previousValue: initialNutrition.carbs,
                  validationField: .carbs
              ),
              let weightValue = optionalWeightValue(weight) else {
            return
        }

        favoriteEditorInput = MealFavoriteEditorInput(
            name: name,
            nutrition: NutritionValues(
                calories: caloriesValue,
                protein: proteinValue,
                fat: fatValue,
                carbs: carbsValue
            ),
            suggestedPortionGrams: FavoriteFood.suggestedPortionGrams(
                estimatedWeight: weightValue,
                componentWeights: entry.components.map(\.estimatedGrams)
            )
        )
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            setValidation(AppLocalization.string("Введите название блюда."), for: .name)
            return
        }
        if trimmedName != initialName, trimmedName.count > NutritionInputLimits.maximumNameLength {
            setValidation(AppLocalization.string("Meal name cannot exceed 200 characters."), for: .name)
            return
        }
        guard let caloriesValue = validValue(
                  from: calories,
                  field: "калорий",
                  rule: .mealCalories,
                  previousValue: initialNutrition.calories,
                  validationField: .calories
              ),
              let proteinValue = optionalMacroValue(
                  protein,
                  field: "белка",
                  previousValue: initialNutrition.protein,
                  validationField: .protein
              ),
              let fatValue = optionalMacroValue(
                  fat,
                  field: "жиров",
                  previousValue: initialNutrition.fat,
                  validationField: .fat
              ),
              let carbsValue = optionalMacroValue(
                  carbs,
                  field: "углеводов",
                  previousValue: initialNutrition.carbs,
                  validationField: .carbs
              ),
              let weightValue = optionalWeightValue(weight) else {
            return
        }

        let originalName = entry.name
        let originalConsumedAt = entry.consumedAt
        let originalMealType = entry.mealType
        let originalCalories = entry.calories
        let originalProtein = entry.protein
        let originalFat = entry.fat
        let originalCarbs = entry.carbs
        let originalWeight = entry.estimatedWeight
        let component = entry.components.count == 1 ? entry.components.first : nil
        let originalComponentValues = component.map {
            ($0.name, $0.estimatedGrams, $0.calories, $0.protein, $0.fat, $0.carbs)
        }

        entry.name = trimmedName
        entry.consumedAt = consumedAt
        entry.mealType = mealType
        entry.calories = caloriesValue
        entry.protein = proteinValue
        entry.fat = fatValue
        entry.carbs = carbsValue
        entry.estimatedWeight = weightValue

        if let component {
            component.name = trimmedName
            component.estimatedGrams = weightValue ?? 0
            component.calories = caloriesValue
            component.protein = proteinValue
            component.fat = fatValue
            component.carbs = carbsValue
        }

        do {
            try modelContext.save()
            dismiss()
        } catch {
            entry.name = originalName
            entry.consumedAt = originalConsumedAt
            entry.mealType = originalMealType
            entry.calories = originalCalories
            entry.protein = originalProtein
            entry.fat = originalFat
            entry.carbs = originalCarbs
            entry.estimatedWeight = originalWeight
            if let component, let originalComponentValues {
                component.name = originalComponentValues.0
                component.estimatedGrams = originalComponentValues.1
                component.calories = originalComponentValues.2
                component.protein = originalComponentValues.3
                component.fat = originalComponentValues.4
                component.carbs = originalComponentValues.5
            }
            setValidation(AppLocalization.string("Не удалось сохранить изменения. Попробуйте ещё раз."), for: .save)
        }
    }

    private func validValue(
        from text: String,
        field: String,
        rule: NutritionInputField,
        previousValue: Double? = nil,
        validationField: ValidationField
    ) -> Double? {
        guard let value = FoodieNumberParser.double(from: text), value >= 0 else {
            setValidation(AppLocalization.invalidValue(field: field, rule: rule), for: validationField)
            return nil
        }
        guard rule.accepts(value, preserving: previousValue) else {
            setValidation(AppLocalization.invalidValue(field: field, rule: rule), for: validationField)
            return nil
        }
        return value
    }

    private func optionalMacroValue(
        _ text: String,
        field: String,
        previousValue: Double,
        validationField: ValidationField
    ) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return 0 }
        return validValue(
            from: trimmed,
            field: field,
            rule: .mealMacroGrams,
            previousValue: previousValue,
            validationField: validationField
        )
    }

    private func optionalWeightValue(_ text: String) -> Double?? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .some(nil) }
        guard let value = validValue(
            from: trimmed,
            field: "веса",
            rule: .portionWeight,
            previousValue: initialWeight,
            validationField: .weight
        ) else { return nil }
        return .some(value)
    }

    private func isValidNumericEdit(
        _ text: String,
        rule: NutritionInputField,
        previousValue: Double?,
        allowsBlank: Bool
    ) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if allowsBlank, trimmed.isEmpty { return true }
        guard let value = FoodieNumberParser.double(from: trimmed), value >= 0 else { return false }
        return rule.accepts(value, preserving: previousValue)
    }

    private func setValidation(_ message: String, for field: ValidationField) {
        validationMessage = message
        validationField = field
        isValidationFocused = true
    }

    private func updateNameValidation(_ value: String) {
        guard validationField == .name else { return }

        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            validationMessage = AppLocalization.string("Введите название блюда.")
        } else if trimmed != initialName, trimmed.count > NutritionInputLimits.maximumNameLength {
            validationMessage = AppLocalization.string("Meal name cannot exceed 200 characters.")
        } else {
            clearValidation()
        }
    }

    private func clearValidationIfCorrected(_ field: ValidationField, isValid: Bool) {
        guard validationField == field, isValid else { return }
        clearValidation()
    }

    private func clearValidation() {
        validationMessage = nil
        validationField = nil
        isValidationFocused = false
    }

    private func deleteEntry() {
        do {
            switch try MealEntryDeletion.delete(entry, in: modelContext) {
            case .deleted:
                dismiss()
            case .deletedButPhotoCleanupFailed:
                deletionMessage = AppLocalization.string("Запись удалена, но сохранённую фотографию не удалось удалить.")
                dismissAfterDeletionMessage = true
            }
        } catch {
            deletionMessage = AppLocalization.string("Не удалось удалить запись. Попробуйте ещё раз.")
        }
    }
}

private struct MealFavoriteEditorView: View {
    @AppStorage(FavoriteFoodStore.storageKey) private var favoritesData = Data()
    @Environment(\.dismiss) private var dismiss

    let nutrition: NutritionValues
    let suggestedPortionGrams: Double?

    @State private var name: String
    @State private var portion: String
    @State private var validationMessage: String?
    @AccessibilityFocusState(for: .voiceOver) private var isValidationFocused: Bool

    init(name: String, nutrition: NutritionValues, suggestedPortionGrams: Double?) {
        self.nutrition = nutrition
        self.suggestedPortionGrams = suggestedPortionGrams
        _name = State(initialValue: name)
        _portion = State(
            initialValue: suggestedPortionGrams?.foodieEditableNumber ?? ""
        )
    }

    private var previewFood: FavoriteFood? {
        guard let portionGrams = FoodieNumberParser.double(from: portion) else { return nil }
        return try? FavoriteFood.from(name: name, nutrition: nutrition, portionGrams: portionGrams)
    }

    var body: some View {
        Group {
#if os(macOS)
            VStack(spacing: 0) {
                MobileMacNavigationBar(
                    title: "Добавить в избранное",
                    onBack: { dismiss() }
                )
                editorForm
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                MobileMacPrimaryButton(title: "Добавить", action: save)
                    .padding(16)
                    .background(.thinMaterial)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationBarBackButtonHidden(true)
#else
            editorForm
                .navigationTitle(AppLocalization.string("Добавить в избранное"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(AppLocalization.string("Отмена")) { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(AppLocalization.string("Добавить"), action: save)
                            .fontWeight(.semibold)
                    }
                }
#endif
        }
        .onChange(of: name) { _, _ in clearValidation() }
        .onChange(of: portion) { _, _ in clearValidation() }
    }

    @ViewBuilder
    private var editorForm: some View {
#if os(macOS)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                macOSFormSection("Блюдо") {
                    macOSFormRow(label: "Название продукта") {
                        TextField("", text: $name)
                            .textFieldStyle(.roundedBorder)
                            .accessibilityLabel(AppLocalization.string("Название продукта"))
                    }
                    macOSFormRow(label: "Вес порции, г") {
                        TextField("", text: $portion)
                            .textFieldStyle(.roundedBorder)
                            .accessibilityLabel(AppLocalization.string("Вес порции, г"))
                    }
                    Text(AppLocalization.string("Укажите вес порции, чтобы пересчитать пищевую ценность на 100 г."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let previewFood {
                    macOSFormSection("На 100 г") {
                        macOSNutritionRow(
                            "Калории",
                            value: AppLocalization.mealCalories(calories: previewFood.caloriesPer100Grams.foodieWholeNumber)
                        )
                        macOSNutritionRow("Белки", value: "\(previewFood.proteinPer100Grams.foodieNumber) г")
                        macOSNutritionRow("Жиры", value: "\(previewFood.fatPer100Grams.foodieNumber) г")
                        macOSNutritionRow("Углеводы", value: "\(previewFood.carbsPer100Grams.foodieNumber) г")
                    }
                }

                if let validationMessage {
                    macOSFormSection("Избранное") {
                        validationNotice(validationMessage)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 24)
            .frame(width: 390, alignment: .topLeading)
        }
#else
        Form {
            Section(AppLocalization.string("Блюдо")) {
                TextField(AppLocalization.string("Название продукта"), text: $name)
                    .textInputAutocapitalization(.sentences)
                TextField(AppLocalization.string("Вес порции, г"), text: $portion)
                    .keyboardType(.decimalPad)
                Text(AppLocalization.string("Укажите вес порции, чтобы пересчитать пищевую ценность на 100 г."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let previewFood {
                Section(AppLocalization.string("На 100 г")) {
                    LabeledContent(
                        AppLocalization.string("Калории"),
                        value: AppLocalization.mealCalories(calories: previewFood.caloriesPer100Grams.foodieWholeNumber)
                    )
                    nutritionRow("Белки", value: previewFood.proteinPer100Grams)
                    nutritionRow("Жиры", value: previewFood.fatPer100Grams)
                    nutritionRow("Углеводы", value: previewFood.carbsPer100Grams)
                }
            }

            if let validationMessage {
                Section {
                    validationNotice(validationMessage)
                }
            }
        }
#endif
    }

    private func validationNotice(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(.red)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityFocused($isValidationFocused)
            .accessibilityIdentifier("meal-favorite.validation")
    }

    private func nutritionRow(_ title: String, value: Double) -> some View {
        LabeledContent(AppLocalization.string(title), value: "\(value.foodieNumber) г")
    }

#if os(macOS)
    private func macOSNutritionRow(_ title: String, value: String) -> some View {
        HStack {
            Text(AppLocalization.string(title))
                .foregroundStyle(.secondary)
            Spacer(minLength: 16)
            Text(value)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
#endif

    private func save() {
        guard let portionGrams = FoodieNumberParser.double(from: portion) else {
            showValidation(FavoriteFoodValidationError.invalidPortion.localizedDescription)
            return
        }

        do {
            let food = try FavoriteFood.from(name: name, nutrition: nutrition, portionGrams: portionGrams)
            let favorites = FavoriteFoodStore.decode(favoritesData)
            guard !favorites.contains(where: { $0.hasSameFoodProfile(as: food) }) else {
                showValidation(AppLocalization.string("Этот продукт уже есть в избранном."))
                return
            }

            favoritesData = try FavoriteFoodStore.encode([food] + favorites)
            dismiss()
        } catch let error as FavoriteFoodValidationError {
            showValidation(error.localizedDescription)
        } catch {
            showValidation(AppLocalization.string("Не удалось сохранить избранный продукт. Попробуйте ещё раз."))
        }
    }

    private func showValidation(_ message: String) {
        validationMessage = message
        isValidationFocused = true
    }

    private func clearValidation() {
        validationMessage = nil
        isValidationFocused = false
    }
}

#if os(macOS)
@ViewBuilder
func macOSFormSection<Content: View>(
    _ title: String,
    @ViewBuilder content: () -> Content
) -> some View {
    VStack(alignment: .leading, spacing: 12) {
        Text(AppLocalization.string(title))
            .font(.headline)
        content()
    }
    .padding(16)
    .frame(width: 358, alignment: .leading)
    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    .overlay {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .stroke(.quaternary, lineWidth: 1)
    }
}

@ViewBuilder
func macOSFormRow<Content: View>(
    label: String,
    @ViewBuilder content: () -> Content
) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Text(AppLocalization.string(label))
            .font(.subheadline)
            .foregroundStyle(.secondary)
        content()
            .frame(maxWidth: .infinity, alignment: .leading)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
}
#endif

#Preview {
    NavigationStack {
        MealDetailView(entry: PreviewData.sampleMeal)
    }
    .modelContainer(PreviewData.container)
}
