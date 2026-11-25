import SwiftData
import SwiftUI

struct ManualMealView: View {
    private enum ValidationField: Equatable {
        case name, weight, calories, protein, fat, carbs, save
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let onManualMealCreated: ((MealEntry) -> Void)?
    let onSaved: () -> Void

    @State private var name = ""
    @State private var weight = ""
    @State private var calories = ""
    @State private var protein = ""
    @State private var fat = ""
    @State private var carbs = ""
    @State private var mealType: MealType = .lunch
    @State private var consumedAt: Date
    @State private var validationMessage: String?
    @State private var validationField: ValidationField?
    @AccessibilityFocusState(for: .voiceOver) private var isValidationFocused: Bool
    @State private var isSaveConfirmationPresented = false

    private var canSave: Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty,
              trimmedName.count <= NutritionInputLimits.maximumNameLength,
              FoodieNumberParser.validatedDouble(from: calories, field: .mealCalories) != nil,
              isValidOptionalValue(weight, rule: .portionWeight),
              isValidOptionalValue(protein, rule: .mealMacroGrams),
              isValidOptionalValue(fat, rule: .mealMacroGrams),
              isValidOptionalValue(carbs, rule: .mealMacroGrams) else {
            return false
        }
        return !isSaveConfirmationPresented
    }

    init(
        targetDate: Date = .now,
        initialName: String = "",
        initialWeight: String = "",
        initialCalories: String = "",
        initialProtein: String = "",
        initialFat: String = "",
        initialCarbs: String = "",
        initialMealType: MealType = .lunch,
        initialValidationMessage: String? = nil,
        onManualMealCreated: ((MealEntry) -> Void)? = nil,
        onSaved: @escaping () -> Void = {}
    ) {
        _consumedAt = State(initialValue: targetDate.foodieSettingTime(of: .now))
        _name = State(initialValue: initialName)
        _weight = State(initialValue: initialWeight)
        _calories = State(initialValue: initialCalories)
        _protein = State(initialValue: initialProtein)
        _fat = State(initialValue: initialFat)
        _carbs = State(initialValue: initialCarbs)
        _mealType = State(initialValue: initialMealType)
        _validationMessage = State(initialValue: initialValidationMessage)
        self.onManualMealCreated = onManualMealCreated
        self.onSaved = onSaved
    }

    var body: some View {
        Group {
#if os(macOS)
        VStack(spacing: 0) {
            MobileMacNavigationBar(title: "Вручную", onBack: { dismiss() })

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    macOSFormSection("Блюдо") {
                        macOSFormRow(label: "Название *") {
                            MobileMacTextField(text: $name, placeholder: "Название блюда")
                                .accessibilityLabel(AppLocalization.string("Название блюда, обязательное поле"))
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
                        nutritionField("Калории *", text: $calories, unit: "ккал")
                        nutritionField("Белки", text: $protein, unit: "г")
                        nutritionField("Жиры", text: $fat, unit: "г")
                        nutritionField("Углеводы", text: $carbs, unit: "г")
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
                            .accessibilityIdentifier("manual-meal.validation")
                    }

                    MobileMacPrimaryButton(title: "Сохранить") {
                        save()
                    }
                    .disabled(!canSave)
                    .accessibilityIdentifier("manual-meal.save")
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
                TextField("Название блюда *", text: $name)
                    .textInputAutocapitalization(.sentences)
                    .accessibilityLabel(AppLocalization.string("Название блюда, обязательное поле"))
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
                nutritionField("Калории *", text: $calories, unit: "ккал")
                nutritionField("Белки", text: $protein, unit: "г")
                nutritionField("Жиры", text: $fat, unit: "г")
                nutritionField("Углеводы", text: $carbs, unit: "г")
            }

        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let validationMessage {
                Label(validationMessage, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isStaticText)
                    .accessibilityFocused($isValidationFocused)
                    .padding()
                    .background(.thinMaterial)
            }
        }
        .navigationTitle("Вручную")
        .navigationBarTitleDisplayMode(.inline)
#endif
        }
#if os(iOS)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Сохранить") {
                    save()
                }
                .fontWeight(.semibold)
                .disabled(!canSave)
            }
        }
#endif
        .onChange(of: name) { _, value in updateNameValidation(value) }
        .onChange(of: weight) { _, value in
            updateNumericValidation(
                .weight,
                text: value,
                isValid: isValidOptionalValue(value, rule: .portionWeight),
                invalidMessage: AppLocalization.invalidValue(field: "веса", rule: .portionWeight)
            )
        }
        .onChange(of: calories) { _, value in
            updateNumericValidation(
                .calories,
                text: value,
                isValid: FoodieNumberParser.validatedDouble(from: value, field: .mealCalories) != nil,
                invalidMessage: AppLocalization.invalidValue(field: "калорий", rule: .mealCalories)
            )
        }
        .onChange(of: protein) { _, value in
            updateNumericValidation(
                .protein,
                text: value,
                isValid: isValidOptionalValue(value, rule: .mealMacroGrams),
                invalidMessage: AppLocalization.invalidValue(field: "белка", rule: .mealMacroGrams)
            )
        }
        .onChange(of: fat) { _, value in
            updateNumericValidation(
                .fat,
                text: value,
                isValid: isValidOptionalValue(value, rule: .mealMacroGrams),
                invalidMessage: AppLocalization.invalidValue(field: "жиров", rule: .mealMacroGrams)
            )
        }
        .onChange(of: carbs) { _, value in
            updateNumericValidation(
                .carbs,
                text: value,
                isValid: isValidOptionalValue(value, rule: .mealMacroGrams),
                invalidMessage: AppLocalization.invalidValue(field: "углеводов", rule: .mealMacroGrams)
            )
        }
        .alert("Запись сохранена", isPresented: $isSaveConfirmationPresented) {
            Button("Готово") {
                onSaved()
            }
        } message: {
            if consumedAt.foodieIsSameDay(as: .now) {
                Text("Запись добавлена в дневник за сегодня.")
            } else {
                Text(AppLocalization.historyEntryAdded(date: consumedAt.foodieShortDate))
            }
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

#if os(macOS)
    @ViewBuilder
    private func macOSFormSection<Content: View>(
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
    private func macOSFormRow<Content: View>(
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

    private func save() {
        guard !isSaveConfirmationPresented else { return }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            setValidation(AppLocalization.string("Введите название блюда."), for: .name)
            return
        }
        guard trimmedName.count <= NutritionInputLimits.maximumNameLength else {
            setValidation(AppLocalization.string("Meal name cannot exceed 200 characters."), for: .name)
            return
        }

        guard let caloriesValue = validValue(
            from: calories,
            field: "калорий",
            rule: .mealCalories,
            validationField: .calories
        ) else {
            return
        }

        guard let proteinValue = optionalMacroValue(from: protein, field: "белка", validationField: .protein),
              let fatValue = optionalMacroValue(from: fat, field: "жиров", validationField: .fat),
              let carbsValue = optionalMacroValue(from: carbs, field: "углеводов", validationField: .carbs),
              let weightValue = optionalWeightValue(from: weight) else {
            return
        }

        let component = FoodComponent(
            name: trimmedName,
            estimatedGrams: weightValue ?? 0,
            calories: caloriesValue,
            protein: proteinValue,
            fat: fatValue,
            carbs: carbsValue
        )
        let meal = MealEntry(
            consumedAt: consumedAt,
            name: trimmedName,
            mealType: mealType,
            calories: caloriesValue,
            protein: proteinValue,
            fat: fatValue,
            carbs: carbsValue,
            estimatedWeight: weightValue,
            source: .manual,
            components: [component]
        )

        if Week11Mode.isEnabled, let onManualMealCreated {
            onManualMealCreated(meal)
            isSaveConfirmationPresented = true
            return
        }

        modelContext.insert(meal)
        do {
            try modelContext.save()
            isSaveConfirmationPresented = true
        } catch {
            modelContext.delete(meal)
            setValidation(AppLocalization.string("Не удалось сохранить запись. Попробуйте ещё раз."), for: .save)
        }
    }

    private func validValue(
        from text: String,
        field: String,
        rule: NutritionInputField,
        validationField: ValidationField
    ) -> Double? {
        guard let value = FoodieNumberParser.validatedDouble(from: text, field: rule) else {
            let message = FoodieNumberParser.isAmbiguousDecimal(text)
                ? AppLocalization.ambiguousNumber
                : AppLocalization.invalidValue(field: field, rule: rule)
            setValidation(message, for: validationField)
            return nil
        }
        return value
    }

    private func optionalMacroValue(
        from text: String,
        field: String,
        validationField: ValidationField
    ) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return 0 }
        return validValue(from: trimmed, field: field, rule: .mealMacroGrams, validationField: validationField)
    }

    private func optionalWeightValue(from text: String) -> Double?? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .some(nil) }
        guard let value = validValue(
            from: trimmed,
            field: "веса",
            rule: .portionWeight,
            validationField: .weight
        ) else { return nil }
        return .some(value)
    }

    private func isValidOptionalValue(_ value: String, rule: NutritionInputField) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || FoodieNumberParser.validatedDouble(from: trimmed, field: rule) != nil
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
        } else if trimmed.count > NutritionInputLimits.maximumNameLength {
            validationMessage = AppLocalization.string("Meal name cannot exceed 200 characters.")
        } else {
            clearValidation()
        }
    }

    private func updateNumericValidation(
        _ field: ValidationField,
        text: String,
        isValid: Bool,
        invalidMessage: String
    ) {
        guard validationField == field else { return }
        if FoodieNumberParser.isAmbiguousDecimal(text) {
            validationMessage = AppLocalization.ambiguousNumber
        } else if isValid {
            clearValidation()
        } else {
            validationMessage = invalidMessage
        }
    }

    private func clearValidation() {
        validationMessage = nil
        validationField = nil
        isValidationFocused = false
    }
}

#Preview {
    NavigationStack {
        ManualMealView()
    }
    .modelContainer(PreviewData.container)
}
