import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var goals: [DailyGoals]

    @AppStorage(AIProviderChoice.defaultsKey) private var selectedProvider: AIProviderChoice = AIProviderChoice.defaultChoice(requiresImages: false)
    @AppStorage(FoodieSettings.saveMealPhotosKey) private var saveMealPhotos = false
    @State private var appleAvailability = AppleIntelligenceAvailability.current(requiresImages: false)
    @State private var calories = "2100"
    @State private var protein = "140"
    @State private var fat = "70"
    @State private var carbs = "250"
    @State private var geminiAPIKey = ""
    @State private var hasGeminiAPIKey = false
    @State private var geminiKeyMessage: String?
    @State private var geminiKeyMessageIsError = false
    @State private var message: String?
    @State private var messageIsError = false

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

                                if let message {
                                    Text(message)
                                        .font(.footnote)
                                        .foregroundStyle(messageIsError ? .red : .green)
                                        .fixedSize(horizontal: false, vertical: true)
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

                    if let message {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(messageIsError ? .red : .green)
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
            loadGoals()
            loadGeminiAPIKeyStatus()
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
                    Button("Удалить", role: .destructive) {
                        deleteGeminiAPIKey()
                    }
                    .buttonStyle(.bordered)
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

    private func loadGoals() {
        guard let current = goals.first else { return }
        calories = String(current.calories)
        protein = String(current.protein)
        fat = String(current.fat)
        carbs = String(current.carbs)
    }

    private func saveGoals() {
        guard let caloriesValue = nonNegative(calories, title: "калорий"),
              let proteinValue = nonNegative(protein, title: "белка"),
              let fatValue = nonNegative(fat, title: "жиров"),
              let carbsValue = nonNegative(carbs, title: "углеводов") else {
            return
        }

        let current = goals.first ?? DailyGoals()
        if goals.isEmpty {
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
        } catch {
            message = AppLocalization.string("Не удалось сохранить цели. Попробуйте ещё раз.")
            messageIsError = true
        }
    }

    private func loadGeminiAPIKeyStatus() {
        do {
            hasGeminiAPIKey = try KeychainStore.default.read()?.isEmpty == false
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

    private func nonNegative(_ text: String, title: String) -> Double? {
        guard let value = FoodieNumberParser.double(from: text), value.isFinite, value >= 0 else {
            message = AppLocalization.nonNegativeGoal(field: title)
            messageIsError = true
            return nil
        }
        return value
    }
}

#Preview {
    SettingsView()
        .modelContainer(PreviewData.container)
}
