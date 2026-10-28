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
    @State private var consumedAt: Date
    @State private var isRestartPresented = false
    @State private var didSave = false
    @State private var errorMessage: String?
    @State private var isErrorPresented = false
    @State private var isSaveConfirmationPresented = false
    @State private var isPrivacyConfirmationPresented = false

    init(targetDate: Date = .now, onSaved: @escaping () -> Void = {}) {
        _consumedAt = State(initialValue: targetDate.foodieSettingTime(of: .now))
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
            .navigationTitle(AppLocalization.string("Описание"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(AppLocalization.string("Закрыть")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isDraftReady {
                        Button(AppLocalization.string("Сохранить")) { save() }
                            .fontWeight(.semibold)
                            .disabled(isAnalyzing || didSave)
                    }
                }
            }
#endif
#if os(macOS)
        .navigationBarBackButtonHidden(true)
#endif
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
        .onDisappear { analysis.cancel() }
        .confirmationDialog(
            AppLocalization.string("Удалить этот черновик и описать еду снова?"),
            isPresented: $isRestartPresented
        ) {
            Button(AppLocalization.string("Discard draft"), role: .destructive) {
                analysis.resetDraft()
            }
            Button(AppLocalization.string("Отмена"), role: .cancel) {}
        }
        .alert(AppLocalization.string("Не удалось выполнить действие"), isPresented: $isErrorPresented) {
            Button(AppLocalization.string("Понятно"), role: .cancel) {}
        } message: {
            Text(errorMessage ?? AppLocalization.string("Попробуйте ещё раз."))
        }
        .alert(AppLocalization.string("Запись сохранена"), isPresented: $isSaveConfirmationPresented) {
            Button(AppLocalization.string("Готово")) { onSaved() }
        } message: {
            Text(AppLocalization.string("Проверьте запись в дневнике или истории."))
        }
        .alert(AppLocalization.string("Анализ с Gemini"), isPresented: $isPrivacyConfirmationPresented) {
            Button(AppLocalization.string("Продолжить")) {
                hasConfirmedGeminiPrivacy = true
                startAnalysis()
            }
            Button(AppLocalization.string("Отмена"), role: .cancel) {}
        } message: {
            Text(AppLocalization.string("Для анализа выбранное фото или текст будут отправлены в Gemini API. Данные дневника, которые не относятся к запросу, не отправляются."))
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
                        .disabled(isAnalyzing)
                        .padding(8)
                        .background(fieldBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .accessibilityLabel(AppLocalization.string("Описание"))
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
                .accessibilityHint(AppLocalization.string(
                    "Analyzes the description with the selected provider and creates an editable draft"
                ))

                if isAnalyzing {
                    Button(AppLocalization.string("Cancel analysis")) { analysis.cancel() }
                        .buttonStyle(.bordered)
                }
            }
        }
    }

    private var draftSection: some View {
        formSection("2. Проверьте и исправьте") {
            MealDraftEditorView(
                form: $analysis.form,
                mealType: $mealType,
                consumedAt: $consumedAt,
                providerName: analysis.draftProviderName ?? "",
                uncertainties: analysis.uncertainties,
                restartTitle: "Рассчитать заново",
                isRestartDisabled: didSave,
                onRestart: { isRestartPresented = true }
            )
        }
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

        let meal: MealEntry
        do {
            let draft = try analysis.form.makeDraft()
            meal = try MealEntryFactory.makeTextAIEntry(
                from: draft,
                mealType: mealType,
                consumedAt: consumedAt,
                providerName: providerName
            )
        } catch {
            present(error)
            return
        }

        modelContext.insert(meal)
        do {
            try modelContext.save()
            didSave = true
            isSaveConfirmationPresented = true
        } catch {
            modelContext.delete(meal)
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
