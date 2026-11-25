import SwiftData
import SwiftUI

private struct MealFavoriteEditorInput: Identifiable {
    let id = UUID()
    let name: String
    let nutrition: NutritionValues
    let suggestedPortionGrams: Double?
}

struct MealDetailEditorState: Equatable {
    var name: String
    var weight: String
    var calories: String
    var protein: String
    var fat: String
    var carbs: String
    var mealType: MealType
    var consumedAt: Date
    private var editedFields: Set<PartialKeyPath<MealDetailEditorState>> = []

    init(entry: MealEntry) {
        name = entry.name
        weight = entry.estimatedWeight?.foodieEditableNumber ?? ""
        calories = entry.calories.foodieEditableNumber
        protein = entry.protein.foodieEditableNumber
        fat = entry.fat.foodieEditableNumber
        carbs = entry.carbs.foodieEditableNumber
        mealType = entry.mealType
        consumedAt = entry.consumedAt
    }

    mutating func refreshUneditedFields(from previous: inout Self, to current: Self) {
        if Self.refresh(&name, previous: &previous.name, current: current.name, edited: editedFields.contains(\.name)) {
            editedFields.remove(\.name)
        }
        if Self.refresh(&weight, previous: &previous.weight, current: current.weight, edited: editedFields.contains(\.weight)) {
            editedFields.remove(\.weight)
        }
        if Self.refresh(&calories, previous: &previous.calories, current: current.calories, edited: editedFields.contains(\.calories)) {
            editedFields.remove(\.calories)
        }
        if Self.refresh(&protein, previous: &previous.protein, current: current.protein, edited: editedFields.contains(\.protein)) {
            editedFields.remove(\.protein)
        }
        if Self.refresh(&fat, previous: &previous.fat, current: current.fat, edited: editedFields.contains(\.fat)) {
            editedFields.remove(\.fat)
        }
        if Self.refresh(&carbs, previous: &previous.carbs, current: current.carbs, edited: editedFields.contains(\.carbs)) {
            editedFields.remove(\.carbs)
        }
        if Self.refresh(&mealType, previous: &previous.mealType, current: current.mealType, edited: editedFields.contains(\.mealType)) {
            editedFields.remove(\.mealType)
        }
        if Self.refresh(&consumedAt, previous: &previous.consumedAt, current: current.consumedAt, edited: editedFields.contains(\.consumedAt)) {
            editedFields.remove(\.consumedAt)
        }
    }

    func hasConflictingChanges(from previous: Self, to current: Self) -> Bool {
        Self.conflicts(name, previous: previous.name, current: current.name, edited: editedFields.contains(\.name))
            || Self.conflicts(weight, previous: previous.weight, current: current.weight, edited: editedFields.contains(\.weight))
            || Self.conflicts(calories, previous: previous.calories, current: current.calories, edited: editedFields.contains(\.calories))
            || Self.conflicts(protein, previous: previous.protein, current: current.protein, edited: editedFields.contains(\.protein))
            || Self.conflicts(fat, previous: previous.fat, current: current.fat, edited: editedFields.contains(\.fat))
            || Self.conflicts(carbs, previous: previous.carbs, current: current.carbs, edited: editedFields.contains(\.carbs))
            || Self.conflicts(mealType, previous: previous.mealType, current: current.mealType, edited: editedFields.contains(\.mealType))
            || Self.conflicts(consumedAt, previous: previous.consumedAt, current: current.consumedAt, edited: editedFields.contains(\.consumedAt))
    }

    mutating func update<Value: Equatable>(
        _ value: Value,
        for keyPath: WritableKeyPath<Self, Value>,
        previousValue: Value,
        currentValue: Value
    ) {
        guard self[keyPath: keyPath] != value else { return }
        self[keyPath: keyPath] = value
        // A match with a newer live value may be a transient keystroke, so only a return to the unchanged baseline clears the edit.
        if value == previousValue && previousValue == currentValue {
            editedFields.remove(keyPath)
        } else {
            editedFields.insert(keyPath)
        }
    }

    private static func refresh<Value: Equatable>(
        _ value: inout Value,
        previous: inout Value,
        current: Value,
        edited: Bool
    ) -> Bool {
        if !edited { value = current }
        guard value == current else { return false }
        previous = current
        return true
    }

    private static func conflicts<Value: Equatable>(_ value: Value, previous: Value, current: Value, edited: Bool) -> Bool {
        edited && current != previous && value != current
    }
}

struct MealDetailView: View {
    private enum ValidationField: Equatable {
        case name, weight, calories, protein, fat, carbs, save
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let entry: MealEntry
    let onDeleted: (() -> Void)?
    @State private var form: MealDetailEditorState
    @State private var loadedForm: MealDetailEditorState
    @State private var validationMessage: String?
    @State private var validationField: ValidationField?
    @AccessibilityFocusState(for: .voiceOver) private var isValidationFocused: Bool
    @State private var isDeleteConfirmationPresented = false
    @State private var isConflictPresented = false
    @State private var conflictSnapshot: MealDetailEditorState?
    @State private var favoriteEditorInput: MealFavoriteEditorInput?
    @State private var deletionMessage: String?
    @State private var dismissAfterDeletionMessage = false
    @State private var storedPhotoData: Data?
    @State private var storedPhotoUnavailable = false
    @State private var didLoadStoredPhoto = false

    init(entry: MealEntry, onDeleted: (() -> Void)? = nil) {
        self.entry = entry
        self.onDeleted = onDeleted
        let initialForm = MealDetailEditorState(entry: entry)
        _form = State(initialValue: initialForm)
        _loadedForm = State(initialValue: initialForm)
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
                            MobileMacTextField(text: fieldBinding(\.name), placeholder: "Название блюда")
                                .accessibilityLabel(AppLocalization.string("Название блюда"))
                        }
                        macOSFormRow(label: "Вес порции, г") {
                            MobileMacTextField(text: fieldBinding(\.weight), placeholder: "Вес порции")
                                .accessibilityLabel(AppLocalization.string("Вес порции, г"))
                        }
                        macOSFormRow(label: "Дата и время") {
                            MobileMacDateField(date: fieldBinding(\.consumedAt))
                        }
                    }

                    macOSFormSection("Тип приёма пищи") {
                        macOSFormRow(label: "Приём пищи") {
                            MobileMacMealTypePicker(selection: fieldBinding(\.mealType))
                        }
                    }

                    macOSFormSection("Пищевая ценность") {
                        nutritionField("Калории", text: fieldBinding(\.calories), unit: "ккал")
                        nutritionField("Белки", text: fieldBinding(\.protein), unit: "г")
                        nutritionField("Жиры", text: fieldBinding(\.fat), unit: "г")
                        nutritionField("Углеводы", text: fieldBinding(\.carbs), unit: "г")
                    }

                    if hasStoredDetails {
                        macOSFormSection("Подробности записи") {
                            storedDetails
                        }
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
                TextField("Название блюда", text: fieldBinding(\.name))
                TextField("Вес порции, г", text: fieldBinding(\.weight))
#if os(iOS)
                    .keyboardType(.decimalPad)
#endif
                DatePicker("Дата и время", selection: fieldBinding(\.consumedAt), displayedComponents: [.date, .hourAndMinute])
            }

            Section("Тип приёма пищи") {
                Picker(selection: fieldBinding(\.mealType)) {
                    ForEach(MealType.allCases) { type in
                        Text(type.title).tag(type)
                    }
                } label: {
                    Text("Тип приёма пищи")
                }
            }

            Section("Пищевая ценность") {
                nutritionField("Калории", text: fieldBinding(\.calories), unit: "ккал")
                nutritionField("Белки", text: fieldBinding(\.protein), unit: "г")
                nutritionField("Жиры", text: fieldBinding(\.fat), unit: "г")
                nutritionField("Углеводы", text: fieldBinding(\.carbs), unit: "г")
            }

            if hasStoredDetails {
                Section(AppLocalization.string("Подробности записи")) {
                    storedDetails
                }
            }

            Section {
                favoriteActionButton
            }

            Section {
                Button("Удалить запись", role: .destructive) {
                    isDeleteConfirmationPresented = true
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let validationMessage {
                Label(validationMessage, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityFocused($isValidationFocused)
                    .accessibilityIdentifier("meal-detail.validation")
                    .padding()
                    .background(.thinMaterial)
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
        .onAppear { loadStoredPhoto() }
        .onChange(of: MealDetailEditorState(entry: entry)) { _, current in
            refreshForm(using: current)
        }
        .onChange(of: form.name) { _, value in updateNameValidation(value) }
        .onChange(of: form.weight) { _, value in
            updateNumericValidation(
                .weight,
                text: value,
                isValid: isValidNumericEdit(
                    value, rule: .portionWeight, previousValue: entry.estimatedWeight, allowsBlank: true
                ),
                invalidMessage: AppLocalization.invalidValue(field: "веса", rule: .portionWeight)
            )
        }
        .onChange(of: form.calories) { _, value in
            updateNumericValidation(
                .calories,
                text: value,
                isValid: isValidNumericEdit(
                    value, rule: .mealCalories, previousValue: entry.calories, allowsBlank: false
                ),
                invalidMessage: AppLocalization.invalidValue(field: "калорий", rule: .mealCalories)
            )
        }
        .onChange(of: form.protein) { _, value in
            updateNumericValidation(
                .protein,
                text: value,
                isValid: isValidNumericEdit(
                    value, rule: .mealMacroGrams, previousValue: entry.protein, allowsBlank: true
                ),
                invalidMessage: AppLocalization.invalidValue(field: "белка", rule: .mealMacroGrams)
            )
        }
        .onChange(of: form.fat) { _, value in
            updateNumericValidation(
                .fat,
                text: value,
                isValid: isValidNumericEdit(
                    value, rule: .mealMacroGrams, previousValue: entry.fat, allowsBlank: true
                ),
                invalidMessage: AppLocalization.invalidValue(field: "жиров", rule: .mealMacroGrams)
            )
        }
        .onChange(of: form.carbs) { _, value in
            updateNumericValidation(
                .carbs,
                text: value,
                isValid: isValidNumericEdit(
                    value, rule: .mealMacroGrams, previousValue: entry.carbs, allowsBlank: true
                ),
                invalidMessage: AppLocalization.invalidValue(field: "углеводов", rule: .mealMacroGrams)
            )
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
            AppLocalization.string("Запись изменилась в другой вкладке"),
            isPresented: $isConflictPresented,
            titleVisibility: .visible
        ) {
            Button(AppLocalization.string("Сохранить мои изменения"), role: .destructive) {
                save(overwriting: conflictSnapshot)
            }
            Button(AppLocalization.string("Отмена"), role: .cancel) { }
        } message: {
            Text(AppLocalization.string("Одни и те же поля изменены в двух местах. Сохранение заменит другую версию этих полей."))
        }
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

    private func fieldBinding<Value: Equatable>(_ keyPath: WritableKeyPath<MealDetailEditorState, Value>) -> Binding<Value> {
        Binding(
            get: { form[keyPath: keyPath] },
            set: {
                let current = MealDetailEditorState(entry: entry)
                form.update(
                    $0,
                    for: keyPath,
                    previousValue: loadedForm[keyPath: keyPath],
                    currentValue: current[keyPath: keyPath]
                )
            }
        )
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

    private var hasStoredDetails: Bool {
        entry.imageLocalPath != nil || !entry.components.isEmpty || !entry.notes.isEmpty
    }

    private var storedDetails: some View {
        VStack(alignment: .leading, spacing: 12) {
            if entry.imageLocalPath != nil {
                if let storedPhotoData {
                    MealPhotoPreview(data: storedPhotoData)
                        .frame(maxWidth: .infinity)
                        .frame(height: 180)
                        .accessibilityLabel(AppLocalization.string("Фотография блюда"))
                } else if storedPhotoUnavailable {
                    Label(AppLocalization.string("Сохранённая фотография недоступна."), systemImage: "photo")
                        .foregroundStyle(.secondary)
                }
            }

            if !entry.components.isEmpty {
                Text(AppLocalization.string("Компоненты"))
                    .font(.headline)
                ForEach(entry.components) { component in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(component.name)
                            .font(.subheadline.weight(.semibold))
                        if component.estimatedGrams > 0 {
                            Text(AppLocalization.format("Вес: %@ г", component.estimatedGrams.foodieNumber))
                        }
                        componentNutritionRow("Калории", value: component.calories, unit: "ккал")
                        componentNutritionRow("Белки", value: component.protein, unit: "г")
                        componentNutritionRow("Жиры", value: component.fat, unit: "г")
                        componentNutritionRow("Углеводы", value: component.carbs, unit: "г")
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !entry.notes.isEmpty {
                Text(AppLocalization.string("Заметка"))
                    .font(.headline)
                Text(entry.notes)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func componentNutritionRow(_ title: String, value: Double, unit: String) -> some View {
        let localizedUnit = AppLocalization.string(unit)
        let formattedValue = value == 0 && entry.source != .manual
            ? AppLocalization.format("0 %@ или не указано", localizedUnit)
            : "\(value.foodieNumber) \(localizedUnit)"
        return Text("\(AppLocalization.string(title)): \(formattedValue)")
    }

    private func loadStoredPhoto() {
        guard !didLoadStoredPhoto, let imageLocalPath = entry.imageLocalPath else { return }
        didLoadStoredPhoto = true
        do {
            storedPhotoData = try MealPhotoStore().load(relativePath: imageLocalPath)
        } catch {
            storedPhotoUnavailable = true
        }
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

    private func refreshForm(using current: MealDetailEditorState) {
        var previous = loadedForm
        form.refreshUneditedFields(from: &previous, to: current)
        loadedForm = previous
    }

    private func presentFavoriteEditor() {
        refreshForm(using: MealDetailEditorState(entry: entry))
        guard let caloriesValue = validValue(
                  from: form.calories,
                  field: "калорий",
                  rule: .mealCalories,
                  previousValue: entry.calories,
                  validationField: .calories
              ),
              let proteinValue = optionalMacroValue(
                  form.protein,
                  field: "белка",
                  previousValue: entry.protein,
                  validationField: .protein
              ),
              let fatValue = optionalMacroValue(
                  form.fat,
                  field: "жиров",
                  previousValue: entry.fat,
                  validationField: .fat
              ),
              let carbsValue = optionalMacroValue(
                  form.carbs,
                  field: "углеводов",
                  previousValue: entry.carbs,
                  validationField: .carbs
              ),
              let weightValue = optionalWeightValue(form.weight) else {
            return
        }

        favoriteEditorInput = MealFavoriteEditorInput(
            name: form.name,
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

    private func save(overwriting approvedSnapshot: MealDetailEditorState? = nil) {
        let current = MealDetailEditorState(entry: entry)
        refreshForm(using: current)
        if form.hasConflictingChanges(from: loadedForm, to: current), approvedSnapshot != current {
            conflictSnapshot = current
            isConflictPresented = true
            return
        }
        let trimmedName = form.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            setValidation(AppLocalization.string("Введите название блюда."), for: .name)
            return
        }
        if trimmedName != entry.name, trimmedName.count > NutritionInputLimits.maximumNameLength {
            setValidation(AppLocalization.string("Meal name cannot exceed 200 characters."), for: .name)
            return
        }
        guard let caloriesValue = validValue(
                  from: form.calories,
                  field: "калорий",
                  rule: .mealCalories,
                  previousValue: entry.calories,
                  validationField: .calories
              ),
              let proteinValue = optionalMacroValue(
                  form.protein,
                  field: "белка",
                  previousValue: entry.protein,
                  validationField: .protein
              ),
              let fatValue = optionalMacroValue(
                  form.fat,
                  field: "жиров",
                  previousValue: entry.fat,
                  validationField: .fat
              ),
              let carbsValue = optionalMacroValue(
                  form.carbs,
                  field: "углеводов",
                  previousValue: entry.carbs,
                  validationField: .carbs
              ),
              let weightValue = optionalWeightValue(form.weight) else {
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
        let component = entry.components.count == 1
            ? entry.components.first.flatMap { $0.isMirror(of: entry) ? $0 : nil }
            : nil
        let originalComponentValues = component.map {
            ($0.name, $0.estimatedGrams, $0.calories, $0.protein, $0.fat, $0.carbs)
        }

        entry.name = trimmedName
        entry.consumedAt = form.consumedAt
        entry.mealType = form.mealType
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
            let message = FoodieNumberParser.isAmbiguousDecimal(text)
                ? AppLocalization.ambiguousNumber
                : AppLocalization.invalidValue(field: field, rule: rule)
            setValidation(message, for: validationField)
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
            previousValue: entry.estimatedWeight,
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
        } else if trimmed != entry.name, trimmed.count > NutritionInputLimits.maximumNameLength {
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

    private func deleteEntry() {
        if entry.modelContext == nil {
            onDeleted?()
            dismiss()
            return
        }
        do {
            switch try MealEntryDeletion.delete(entry, in: modelContext) {
            case .deleted:
                onDeleted?()
                dismiss()
            case .deletedButPhotoCleanupFailed:
                onDeleted?()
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
                VStack(spacing: 8) {
                    if let validationMessage {
                        validationNotice(validationMessage)
                            .font(.footnote)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    MobileMacPrimaryButton(title: "Добавить", action: save)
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
                        validationNotice(validationMessage)
                            .font(.footnote)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(.thinMaterial)
                    }
                }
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
                        macOSNutritionRow("Белки", value: "\(previewFood.proteinPer100Grams.foodieNumber) \(AppLocalization.string("г"))")
                        macOSNutritionRow("Жиры", value: "\(previewFood.fatPer100Grams.foodieNumber) \(AppLocalization.string("г"))")
                        macOSNutritionRow("Углеводы", value: "\(previewFood.carbsPer100Grams.foodieNumber) \(AppLocalization.string("г"))")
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
        LabeledContent(AppLocalization.string(title), value: "\(value.foodieNumber) \(AppLocalization.string("г"))")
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
            let message = FoodieNumberParser.isAmbiguousDecimal(portion)
                ? AppLocalization.ambiguousNumber
                : FavoriteFoodValidationError.invalidPortion.localizedDescription
            showValidation(message)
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
        if validationMessage == AppLocalization.ambiguousNumber,
           FoodieNumberParser.isAmbiguousDecimal(portion) {
            return
        }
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
