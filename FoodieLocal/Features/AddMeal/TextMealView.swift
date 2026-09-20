import SwiftData
import SwiftUI

struct TextMealView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let onSaved: () -> Void

    @AppStorage(AIProviderChoice.defaultsKey) private var selectedProvider: AIProviderChoice = AIProviderChoice.defaultChoice(requiresImages: false)
    @AppStorage(FoodieSettings.geminiPrivacyConfirmationKey) private var hasConfirmedGeminiPrivacy = false
    @State private var appleAvailability = AppleIntelligenceAvailability.current(requiresImages: false)
    @StateObject private var analysis = PhotoAnalysisState()
    @State private var description = ""
    @State private var mealType: MealType = .lunch
    @State private var consumedAt = Date.now
    @State private var isRestartPresented = false
    @State private var didSave = false
    @State private var errorMessage: String?
    @State private var isErrorPresented = false
    @State private var isSaveConfirmationPresented = false
    @State private var isPrivacyConfirmationPresented = false

    init(onSaved: @escaping () -> Void = {}) {
        self.onSaved = onSaved
    }

    private var isDraftReady: Bool { analysis.isDraftReady }
    private var isAnalyzing: Bool { analysis.isAnalyzing }
    private var canAnalyze: Bool {
        !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !isAnalyzing
            && (selectedProvider != .appleIntelligence || appleAvailability == .available)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
#if os(macOS)
                MobileMacNavigationBar(title: "Описание", onBack: { dismiss() })
#endif

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if isDraftReady {
                            draftSection
                        } else {
                            descriptionSection
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 24)
#if os(macOS)
                    .frame(width: 390, alignment: .topLeading)
#endif
                }
#if os(macOS)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if isDraftReady {
                        MobileMacPrimaryButton(title: "Подтвердить и сохранить") {
                            save()
                        }
                        .accessibilityIdentifier("text-meal.save")
                        .disabled(isAnalyzing || didSave)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.thinMaterial)
                    }
                }
#endif
            }
#if os(iOS)
            .navigationTitle("Описание")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isDraftReady {
                        Button("Сохранить") { save() }
                            .fontWeight(.semibold)
                            .disabled(isAnalyzing || didSave)
                    }
                }
            }
#endif
        }
        .onChange(of: analysis.failure) { _, failure in
            guard let failure else { return }
            errorMessage = failure.message
            isErrorPresented = true
            appleAvailability = .current(requiresImages: false)
        }
        .onChange(of: selectedProvider) { _, _ in
            analysis.cancel()
            appleAvailability = .current(requiresImages: false)
        }
        .onChange(of: analysis.form.components) { _, _ in
            analysis.form.recalculateNutritionFromComponents()
        }
        .onDisappear { analysis.cancel() }
        .confirmationDialog("Удалить этот черновик и описать еду снова?", isPresented: $isRestartPresented) {
            Button(AppLocalization.string("Discard draft"), role: .destructive) {
                analysis.resetDraft()
            }
            Button("Отмена", role: .cancel) {}
        }
        .alert("Не удалось выполнить действие", isPresented: $isErrorPresented) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text(errorMessage ?? AppLocalization.string("Попробуйте ещё раз."))
        }
        .alert("Запись сохранена", isPresented: $isSaveConfirmationPresented) {
            Button("Готово") { onSaved() }
        } message: {
            Text("Проверьте запись в дневнике или истории.")
        }
        .alert("Анализ с Gemini", isPresented: $isPrivacyConfirmationPresented) {
            Button("Продолжить") {
                hasConfirmedGeminiPrivacy = true
                startAnalysis()
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Для анализа выбранное фото или текст будут отправлены в Gemini API. Данные дневника, которые не относятся к запросу, не отправляются.")
        }
#if os(macOS)
        .frame(width: MobileMacLayout.windowWidth, height: MobileMacLayout.windowHeight)
#endif
    }

    private var descriptionSection: some View {
        formSection("1. Описание") {
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .topLeading) {
                    TextEditor(text: $description)
                        .frame(minHeight: 170)
                        .padding(8)
                        .background(fieldBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
#if os(iOS)
                        .textInputAutocapitalization(.sentences)
#endif
                        .accessibilityIdentifier("text-meal.description")

                    if description.isEmpty {
                        Text(AppLocalization.string("Например: 200 г гречки, два жареных яйца и половина авокадо"))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 16)
                            .allowsHitTesting(false)
                    }
                }

                AIProviderPicker(
                    selection: $selectedProvider,
                    appleAvailability: $appleAvailability,
                    requiresImages: false
                )

                Label(selectedProvider.title, systemImage: selectedProvider == .gemini ? "cloud" : "iphone")
                    .font(.subheadline.weight(.semibold))
                Text(AppLocalization.string(
                    selectedProvider == .gemini
                        ? "Текст отправится в Gemini только после нажатия «Рассчитать с AI». Результат можно проверить и исправить перед сохранением."
                        : "Apple Intelligence обработает описание на устройстве. Результат можно проверить и исправить перед сохранением."
                ))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    analyze()
                } label: {
                    HStack {
                        if isAnalyzing {
                            ProgressView().controlSize(.small)
                        }
                        Text(AppLocalization.string(isAnalyzing ? "Анализируем…" : "Рассчитать с AI"))
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canAnalyze)
                .accessibilityIdentifier("text-meal.analyze")
                .accessibilityHint("Analyzes the description with the selected provider and creates an editable draft")

                if isAnalyzing {
                    Button(AppLocalization.string("Cancel analysis")) { analysis.cancel() }
                        .buttonStyle(.bordered)
                }
            }
        }
    }

    private var draftSection: some View {
        formSection("3. Проверьте и исправьте") {
            VStack(alignment: .leading, spacing: 14) {
                Label(analysis.draftProviderName ?? "Gemini 3.5 Flash-Lite", systemImage: "sparkles")
                    .font(.subheadline.weight(.semibold))
                Text(AppLocalization.string("Результат приблизительный. Исправьте значения перед сохранением."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if analysis.form.calories.isEmpty {
                    Text(AppLocalization.string("Укажите калории перед сохранением записи."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                mealDraftField("Название блюда", text: $analysis.form.name)
                mealDraftField("Вес порции, г", text: $analysis.form.weight)
                nutritionField("Калории", text: $analysis.form.calories, unit: "ккал")
                nutritionField("Белки", text: $analysis.form.protein, unit: "г")
                nutritionField("Жиры", text: $analysis.form.fat, unit: "г")
                nutritionField("Углеводы", text: $analysis.form.carbs, unit: "г")

                mealTypeField
                consumedAtField

                if !analysis.form.components.isEmpty {
                    Text(AppLocalization.string("Компоненты"))
                        .font(.headline)
                        .padding(.top, 4)

                    ForEach($analysis.form.components) { $component in
                        componentEditor($component)
                    }
                }

                if let total = analysis.form.nutritionValues {
                    DraftNutritionSummaryView(total: total)
                }

                Button {
                    analysis.form.components.append(.empty)
                } label: {
                    Label(AppLocalization.string("Добавить компонент"), systemImage: "plus.circle")
                }
                .buttonStyle(.borderless)

                Text(AppLocalization.string("Заметка"))
                    .font(.headline)
                TextEditor(text: $analysis.form.notes)
                    .frame(minHeight: 70)
                    .padding(8)
                    .background(fieldBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button(AppLocalization.string("Рассчитать заново")) {
                    isRestartPresented = true
                }
                .buttonStyle(.bordered)
                .disabled(didSave)
            }
        }
    }

    @ViewBuilder
    private func componentEditor(_ component: Binding<MealComponentEditorState>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(
                    component.wrappedValue.name.isEmpty
                        ? AppLocalization.string("Новый компонент")
                        : component.wrappedValue.name
                )
                .font(.subheadline.weight(.semibold))
                Spacer()
                Button(AppLocalization.string("Удалить"), role: .destructive) {
                    analysis.form.components.removeAll { $0.id == component.wrappedValue.id }
                }
                .buttonStyle(.borderless)
            }

            mealDraftField("Название", text: component.name)
            nutritionField("Вес", text: component.estimatedGrams, unit: "г")
            nutritionField("Калории", text: component.calories, unit: "ккал")
            nutritionField("Белки", text: component.proteinGrams, unit: "г")
            nutritionField("Жиры", text: component.fatGrams, unit: "г")
            nutritionField("Углеводы", text: component.carbsGrams, unit: "г")
        }
        .padding(12)
        .background(fieldBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private var mealTypeField: some View {
#if os(macOS)
        MobileMacMealTypePicker(selection: $mealType)
#else
        Picker("Тип приёма пищи", selection: $mealType) {
            ForEach(MealType.allCases) { type in
                Text(type.title).tag(type)
            }
        }
#endif
    }

    @ViewBuilder
    private var consumedAtField: some View {
#if os(macOS)
        MobileMacDateField(date: $consumedAt)
#else
        DatePicker("Дата и время", selection: $consumedAt, displayedComponents: [.date, .hourAndMinute])
#endif
    }

    @ViewBuilder
    private func mealDraftField(_ title: String, text: Binding<String>) -> some View {
#if os(macOS)
        VStack(alignment: .leading, spacing: 6) {
            Text(AppLocalization.string(title))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            MobileMacTextField(text: text, placeholder: title)
                .accessibilityLabel(AppLocalization.string(title))
        }
#else
        TextField(AppLocalization.string(title), text: text)
            .textInputAutocapitalization(.sentences)
#endif
    }

    @ViewBuilder
    private func nutritionField(_ title: String, text: Binding<String>, unit: String) -> some View {
#if os(macOS)
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                Text(AppLocalization.string(title))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                MobileMacTextField(text: text, placeholder: title)
                    .accessibilityLabel(AppLocalization.string(title))
            }
            Text(AppLocalization.string(unit))
                .foregroundStyle(.secondary)
                .frame(minWidth: 30, alignment: .trailing)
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

    @ViewBuilder
    private func formSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(AppLocalization.string(title))
                .font(.headline)
            content()
        }
        .padding(16)
#if os(macOS)
        .frame(width: 358, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
#else
        .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        }
#endif
    }

    private var fieldBackground: some ShapeStyle {
#if os(macOS)
        Color(nsColor: .textBackgroundColor)
#else
        Color(uiColor: .secondarySystemBackground)
#endif
    }

    private func analyze() {
        guard canAnalyze else { return }
        errorMessage = nil
        if selectedProvider == .gemini && !hasConfirmedGeminiPrivacy {
            isPrivacyConfirmationPresented = true
            return
        }
        startAnalysis()
    }

    private func startAnalysis() {
        analysis.analyze(
            description: description,
            provider: selectedProvider.makeProvider()
        )
    }

    private func save() {
        guard isDraftReady, !isAnalyzing, !didSave,
              let providerName = analysis.draftProviderName else { return }

        do {
            let draft = try analysis.form.makeDraft()
            let meal = try MealEntryFactory.makeTextAIEntry(
                from: draft,
                mealType: mealType,
                consumedAt: consumedAt,
                providerName: providerName
            )
            modelContext.insert(meal)
            try modelContext.save()
            didSave = true
            isSaveConfirmationPresented = true
        } catch {
            present(error)
        }
    }

    private func present(_ error: Error) {
        errorMessage = error.localizedDescription
        isErrorPresented = true
    }
}

#Preview {
    NavigationStack {
        TextMealView()
    }
    .modelContainer(PreviewData.container)
}
