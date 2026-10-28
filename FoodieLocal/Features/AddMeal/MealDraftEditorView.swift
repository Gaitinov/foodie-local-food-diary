import SwiftUI

struct MealDraftEditorView: View {
    @Binding var form: MealDraftEditorState
    @Binding var mealType: MealType
    @Binding var consumedAt: Date

    let providerName: String
    let uncertainties: [String]
    let restartTitle: String
    let isRestartDisabled: Bool
    let onRestart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(providerName, systemImage: "sparkles")
                .font(.subheadline.weight(.semibold))

            Text(AppLocalization.string("Результат приблизительный. Исправьте значения перед сохранением."))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if form.calories.isEmpty {
                Text(AppLocalization.string("Enter calories before saving the meal."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            mealDraftField("Название блюда", text: $form.name)
            mealDraftField("Вес порции, г", text: $form.weight)
            nutritionField("Калории", text: $form.calories, unit: "ккал")
            nutritionField("Белки", text: $form.protein, unit: "г")
            nutritionField("Жиры", text: $form.fat, unit: "г")
            nutritionField("Углеводы", text: $form.carbs, unit: "г")

            mealTypeField
            consumedAtField

            if !form.components.isEmpty {
                Text(AppLocalization.string("Компоненты"))
                    .font(.headline)
                    .padding(.top, 4)

                ForEach($form.components) { $component in
                    componentEditor($component)
                }
            }

            if let total = form.nutritionValues {
                DraftNutritionSummaryView(total: total)
            }

            Button {
                form.components.append(.empty)
            } label: {
                Label(AppLocalization.string("Добавить компонент"), systemImage: "plus.circle")
            }
            .buttonStyle(.borderless)
            .disabled(form.components.count >= NutritionInputLimits.maximumComponents)

            if form.components.count >= NutritionInputLimits.maximumComponents {
                Text(AppLocalization.string("Maximum 20 components."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Text(AppLocalization.string("Заметка"))
                .font(.headline)
            TextEditor(text: $form.notes)
                .frame(minHeight: 70)
                .padding(8)
                .background(fieldBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityLabel(AppLocalization.string("Заметка"))

            if !uncertainties.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text(AppLocalization.string("Что осталось неопределённым"))
                        .font(.headline)
                    ForEach(Array(uncertainties.enumerated()), id: \.offset) { _, uncertainty in
                        Label(uncertainty, systemImage: "info.circle")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Button(AppLocalization.string(restartTitle), action: onRestart)
                .buttonStyle(.bordered)
                .disabled(isRestartDisabled)
                .accessibilityLabel(AppLocalization.string(restartTitle))
        }
        .onChange(of: form.components) { previousComponents, _ in
            form.recalculateNutritionIfNeeded(previousComponents: previousComponents)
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
                    form.components.removeAll { $0.id == component.wrappedValue.id }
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
        Picker(AppLocalization.string("Тип приёма пищи"), selection: $mealType) {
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
        DatePicker(
            AppLocalization.string("Дата и время"),
            selection: $consumedAt,
            displayedComponents: [.date, .hourAndMinute]
        )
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

    private var fieldBackground: Color {
#if os(macOS)
        Color(nsColor: .textBackgroundColor)
#else
        Color(uiColor: .secondarySystemBackground)
#endif
    }
}
