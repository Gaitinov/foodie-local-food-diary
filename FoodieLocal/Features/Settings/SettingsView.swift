import SwiftData
import SwiftUI

struct SettingsView: View {
    private enum GoalField: Equatable {
        case calories, protein, fat, carbs, save
    }

    let isVisible: Bool

    init(isVisible: Bool = true) {
        self.isVisible = isVisible
    }

    @Environment(\.modelContext) private var modelContext
    @Query private var goals: [DailyGoals]

    @AppStorage(AIProviderChoice.defaultsKey) private var selectedProvider: AIProviderChoice = AIProviderChoice.defaultChoice(requiresImages: false)
    @AppStorage(FoodieSettings.saveMealPhotosKey) private var saveMealPhotos = false
    @State private var appleAvailability = AppleIntelligenceAvailability.current(requiresImages: false)
    @State private var calories = "2100"
    @State private var protein = "140"
    @State private var fat = "70"
    @State private var carbs = "250"
    @State private var loadedGoals: NutritionValues?
    @State private var geminiAPIKey = ""
    @State private var hasGeminiAPIKey = false
    @State private var geminiKeyMessage: String?
    @State private var geminiKeyMessageIsError = false
    @State private var message: String?
    @State private var messageIsError = false
    @State private var messageField: GoalField?
    @AccessibilityFocusState(for: .voiceOver) private var isMessageFocused: Bool

    var body: some View {
        NavigationStack {
#if os(macOS)
            VStack(spacing: 0) {
                MobileMacNavigationBar(title: "Настройки")

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        macSettingsSection("AI Provider") {
                            AIProviderPicker(
                                selection: $selectedProvider,
                                appleAvailability: $appleAvailability,
                                requiresImages: false
                            )
                            if selectedProvider == .gemini {
                                aiProviderContent
                            }
                        }

                        macSettingsSection("Дневные цели") {
                            VStack(alignment: .leading, spacing: 12) {
                                macGoalField("Калории", text: $calories, unit: "ккал")
                                macGoalField("Белки", text: $protein, unit: "г")
                                macGoalField("Жиры", text: $fat, unit: "г")
                                macGoalField("Углеводы", text: $carbs, unit: "г")

                                if let message, !messageIsError {
                                    Text(message)
                                        .font(.footnote)
                                        .foregroundStyle(.green)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .accessibilityFocused($isMessageFocused)
                                }

                                Text("Цели применяются к прогрессу на экранах дневника и истории.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        macSettingsSection("Приватность") {
                            VStack(alignment: .leading, spacing: 8) {
                                Toggle("Сохранять фотографии еды", isOn: $saveMealPhotos)
                                    .accessibilityLabel(AppLocalization.string("Сохранять фотографии еды"))
                                Text(AppLocalization.string(
                                    saveMealPhotos
                                        ? "Фотография сохраняется локально после подтверждения."
                                        : "Фото используется для анализа, но не сохраняется в дневнике."
                                ))
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        macSettingsSection("О приложении") {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Foodie Local")
                                    Spacer(minLength: 8)
                                    Text("MVP")
                                        .foregroundStyle(.secondary)
                                }

                                Text("AI-оценка пищевой ценности является приблизительной и не является медицинской рекомендацией.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        MobileMacPrimaryButton(title: "Сохранить цели") {
                            saveGoals()
                        }
                        .padding(.top, 2)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 24)
                    .frame(width: 390, alignment: .topLeading)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
#else
            Form {
                Section {
                    AIProviderPicker(
                        selection: $selectedProvider,
                        appleAvailability: $appleAvailability,
                        requiresImages: false
                    )
                    if selectedProvider == .gemini {
                        LabeledContent(
                            "Статус",
                            value: AppLocalization.string(hasGeminiAPIKey ? "Подключено" : "Не подключено")
                        )
                        SecureField("Gemini API key", text: $geminiAPIKey)
                        Button("Сохранить ключ") {
                            saveGeminiAPIKey()
                        }
                        if hasGeminiAPIKey {
                            Button("Удалить ключ", role: .destructive) {
                                deleteGeminiAPIKey()
                            }
                        }
                        if let geminiKeyMessage {
                            Text(geminiKeyMessage)
                                .font(.footnote)
                                .foregroundStyle(geminiKeyMessageIsError ? .red : .green)
                        }
                        Text(AppLocalization.string("Модель: Gemini 3.5 Flash-Lite. Ключ хранится только в Keychain и нужен для отправки фото или текста в Gemini."))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text(AppLocalization.string("AI Provider"))
                }

                Section {
                    goalField("Калории", text: $calories, unit: "ккал")
                    goalField("Белки", text: $protein, unit: "г")
                    goalField("Жиры", text: $fat, unit: "г")
                    goalField("Углеводы", text: $carbs, unit: "г")

                    if let message, !messageIsError {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.green)
                            .accessibilityFocused($isMessageFocused)
                    }
                } header: {
                    Text("Дневные цели")
                } footer: {
                    Text("Цели применяются к прогрессу на экранах дневника и истории.")
                }

                Section("Приватность") {
                    Toggle("Сохранять фотографии еды", isOn: $saveMealPhotos)
                    Text(AppLocalization.string(
                        saveMealPhotos
                            ? "Фотография сохраняется локально после подтверждения."
                            : "Фото используется для анализа, но не сохраняется в дневнике."
                    ))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("О приложении") {
                    LabeledContent("Foodie Local", value: "MVP")
                    Text("AI-оценка пищевой ценности является приблизительной и не является медицинской рекомендацией.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
#endif
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let message, messageIsError {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityFocused($isMessageFocused)
                    .padding()
                    .background(.thinMaterial)
            }
        }
        .navigationTitle("Настройки")
#if os(iOS)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Сохранить цели") {
                    saveGoals()
                }
                .fontWeight(.semibold)
            }
        }
#endif
        .onAppear {
            if let current = goals.first?.nutritionValues { updateGoalFields(from: current) }
            loadGeminiAPIKeyStatus()
        }
        .onChange(of: isVisible) { _, visible in
            if visible {
                if let current = goals.first?.nutritionValues { updateGoalFields(from: current) }
                loadGeminiAPIKeyStatus()
            }
        }
        .onChange(of: goals.first?.nutritionValues) { _, current in
            if let current { updateGoalFields(from: current) }
        }
        .onChange(of: calories) { _, value in
            clearGoalMessageWhenCorrected(
                .calories,
                text: value,
                title: "Калории",
                rule: .dailyCalories,
                previousValue: (goals.first ?? DailyGoals()).calories
            )
        }
        .onChange(of: protein) { _, value in
            clearGoalMessageWhenCorrected(
                .protein,
                text: value,
                title: "Белки",
                rule: .dailyMacroGrams,
                previousValue: (goals.first ?? DailyGoals()).protein
            )
        }
        .onChange(of: fat) { _, value in
            clearGoalMessageWhenCorrected(
                .fat,
                text: value,
                title: "Жиры",
                rule: .dailyMacroGrams,
                previousValue: (goals.first ?? DailyGoals()).fat
            )
        }
        .onChange(of: carbs) { _, value in
            clearGoalMessageWhenCorrected(
                .carbs,
                text: value,
                title: "Углеводы",
                rule: .dailyMacroGrams,
                previousValue: (goals.first ?? DailyGoals()).carbs
            )
        }
    }

#if os(macOS)
    private var aiProviderContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Статус")
                Spacer(minLength: 8)
                Text(AppLocalization.string(hasGeminiAPIKey ? "Подключено" : "Не подключено"))
                    .foregroundStyle(hasGeminiAPIKey ? .green : .secondary)
            }

            SecureField("Gemini API key", text: $geminiAPIKey)
                .textFieldStyle(.plain)
                .padding(.horizontal, 12)
                .frame(height: 42)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(.quaternary, lineWidth: 1)
                }

            HStack(spacing: 8) {
                Button("Сохранить ключ") {
                    saveGeminiAPIKey()
                }
                .buttonStyle(.borderedProminent)

                if hasGeminiAPIKey {
                    Button(role: .destructive) {
                        deleteGeminiAPIKey()
                    } label: {
                        Label {
                            Text("Удалить")
                                .foregroundStyle(.primary)
                        } icon: {
                            Image(systemName: "trash")
                                .foregroundStyle(.red)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            if let geminiKeyMessage {
                Text(geminiKeyMessage)
                    .font(.footnote)
                    .foregroundStyle(geminiKeyMessageIsError ? .red : .green)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(AppLocalization.string("Модель: Gemini 3.5 Flash-Lite. Ключ хранится только в Keychain и нужен для отправки фото или текста в Gemini."))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func macSettingsSection<Content: View>(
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
    }

    private func macGoalField(_ title: String, text: Binding<String>, unit: String) -> some View {
        HStack(spacing: 8) {
            Text(AppLocalization.string(title))
                .frame(width: 84, alignment: .leading)
            MobileMacTextField(text: text, placeholder: title)
                .accessibilityLabel(AppLocalization.string(title))
            Text(AppLocalization.string(unit))
                .foregroundStyle(.secondary)
                .frame(width: 32, alignment: .trailing)
        }
    }
#endif

    private func goalField(_ title: String, text: Binding<String>, unit: String) -> some View {
        HStack {
            TextField(AppLocalization.string(title), text: text)
#if os(iOS)
                .keyboardType(.decimalPad)
#endif
            Text(AppLocalization.string(unit))
                .foregroundStyle(.secondary)
        }
    }

    private func updateGoalFields(from current: NutritionValues) {
        if let loadedGoals {
            calories = Self.updatedGoalText(calories, previous: loadedGoals.calories, current: current.calories)
            protein = Self.updatedGoalText(protein, previous: loadedGoals.protein, current: current.protein)
            fat = Self.updatedGoalText(fat, previous: loadedGoals.fat, current: current.fat)
            carbs = Self.updatedGoalText(carbs, previous: loadedGoals.carbs, current: current.carbs)
        } else {
            calories = current.calories.foodieEditableNumber
            protein = current.protein.foodieEditableNumber
            fat = current.fat.foodieEditableNumber
            carbs = current.carbs.foodieEditableNumber
        }
        loadedGoals = current
    }

    static func updatedGoalText(_ text: String, previous: Double, current: Double) -> String {
        FoodieNumberParser.double(from: text) == previous ? current.foodieEditableNumber : text
    }

    private func saveGoals() {
        let isNewGoal = goals.isEmpty
        let current = goals.first ?? DailyGoals()
        let originalValues = current.nutritionValues
        guard let caloriesValue = goalValue(
                  calories,
                  title: "Калории",
                  rule: .dailyCalories,
                  previousValue: current.calories,
                  field: .calories
              ),
              let proteinValue = goalValue(
                  protein,
                  title: "Белки",
                  rule: .dailyMacroGrams,
                  previousValue: current.protein,
                  field: .protein
              ),
              let fatValue = goalValue(
                  fat,
                  title: "Жиры",
                  rule: .dailyMacroGrams,
                  previousValue: current.fat,
                  field: .fat
              ),
              let carbsValue = goalValue(
                  carbs,
                  title: "Углеводы",
                  rule: .dailyMacroGrams,
                  previousValue: current.carbs,
                  field: .carbs
              ) else {
            return
        }

        if isNewGoal {
            modelContext.insert(current)
        }
        current.calories = caloriesValue
        current.protein = proteinValue
        current.fat = fatValue
        current.carbs = carbsValue

        do {
            try modelContext.save()
            message = AppLocalization.string("Цели сохранены.")
            messageIsError = false
            messageField = nil
            isMessageFocused = false
        } catch {
            if isNewGoal {
                modelContext.delete(current)
            } else {
                current.calories = originalValues.calories
                current.protein = originalValues.protein
                current.fat = originalValues.fat
                current.carbs = originalValues.carbs
            }
            message = AppLocalization.string("Не удалось сохранить цели. Попробуйте ещё раз.")
            messageIsError = true
            messageField = .save
            isMessageFocused = true
        }
    }

    private func loadGeminiAPIKeyStatus() {
        do {
            hasGeminiAPIKey = try KeychainStore.default.read()?.isEmpty == false
            if geminiKeyMessageIsError,
               geminiKeyMessage == AppLocalization.string("Не удалось проверить Keychain.") {
                geminiKeyMessage = nil
                geminiKeyMessageIsError = false
            }
        } catch {
            hasGeminiAPIKey = false
            geminiKeyMessage = AppLocalization.string("Не удалось проверить Keychain.")
            geminiKeyMessageIsError = true
        }
    }

    private func saveGeminiAPIKey() {
        let trimmedKey = geminiAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            geminiKeyMessage = AppLocalization.string("Введите API key.")
            geminiKeyMessageIsError = true
            return
        }

        do {
            try KeychainStore.default.save(trimmedKey)
            geminiAPIKey = ""
            hasGeminiAPIKey = true
            geminiKeyMessage = AppLocalization.string("Ключ сохранён в Keychain.")
            geminiKeyMessageIsError = false
        } catch {
            geminiKeyMessage = AppLocalization.string("Не удалось сохранить ключ в Keychain.")
            geminiKeyMessageIsError = true
        }
    }

    private func deleteGeminiAPIKey() {
        do {
            try KeychainStore.default.delete()
            geminiAPIKey = ""
            hasGeminiAPIKey = false
            geminiKeyMessage = AppLocalization.string("Ключ удалён.")
            geminiKeyMessageIsError = false
        } catch {
            geminiKeyMessage = AppLocalization.string("Не удалось удалить ключ из Keychain.")
            geminiKeyMessageIsError = true
        }
    }

    private func goalValue(
        _ text: String,
        title: String,
        rule: NutritionInputField,
        previousValue: Double,
        field: GoalField
    ) -> Double? {
        guard let value = FoodieNumberParser.double(from: text), value >= 0,
              rule.accepts(value, preserving: previousValue) else {
            message = FoodieNumberParser.isAmbiguousDecimal(text)
                ? AppLocalization.ambiguousNumber
                : AppLocalization.invalidValue(field: title, rule: rule)
            messageIsError = true
            messageField = field
            isMessageFocused = true
            return nil
        }
        return value
    }

    private func clearGoalMessageWhenCorrected(
        _ field: GoalField,
        text: String,
        title: String,
        rule: NutritionInputField,
        previousValue: Double
    ) {
        guard message != nil else { return }
        if messageIsError {
            guard messageField == field else { return }
            if FoodieNumberParser.isAmbiguousDecimal(text) {
                message = AppLocalization.ambiguousNumber
                return
            }
            guard let value = FoodieNumberParser.double(from: text), value >= 0,
                  rule.accepts(value, preserving: previousValue) else {
                message = AppLocalization.invalidValue(field: title, rule: rule)
                return
            }
        }
        message = nil
        messageIsError = false
        messageField = nil
        isMessageFocused = false
    }
}

#Preview {
    SettingsView()
        .modelContainer(PreviewData.container)
}
