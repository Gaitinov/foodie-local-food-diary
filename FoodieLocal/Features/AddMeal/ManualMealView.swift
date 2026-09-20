import SwiftData
import SwiftUI

struct ManualMealView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let onSaved: () -> Void

    @State private var name = ""
    @State private var weight = ""
    @State private var calories = ""
    @State private var protein = ""
    @State private var fat = ""
    @State private var carbs = ""
    @State private var mealType: MealType = .lunch
    @State private var consumedAt = Date.now
    @State private var validationMessage: String?
    @State private var isSaveConfirmationPresented = false

    init(onSaved: @escaping () -> Void = {}) {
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

                    if let validationMessage {
                        macOSFormSection("Проверка") {
                            Label(validationMessage, systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                                .accessibilityAddTraits(.isStaticText)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 24)
                .frame(width: 390, alignment: .topLeading)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                MobileMacPrimaryButton(title: "Сохранить") {
                    save()
                }
                .accessibilityIdentifier("manual-meal.save")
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

            if let validationMessage {
                Section {
                    Label(validationMessage, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .accessibilityAddTraits(.isStaticText)
                }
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
            }
        }
#endif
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
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            validationMessage = AppLocalization.string("Введите название блюда.")
            return
        }

        guard let caloriesValue = FoodieNumberParser.double(from: calories), caloriesValue >= 0 else {
            validationMessage = AppLocalization.string("Укажите неотрицательное значение калорий.")
            return
        }

        guard let proteinValue = nonNegativeValue(from: protein, field: "белка"),
              let fatValue = nonNegativeValue(from: fat, field: "жиров"),
              let carbsValue = nonNegativeValue(from: carbs, field: "углеводов"),
              let weightValue = optionalNonNegativeValue(from: weight, field: "веса") else {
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

        modelContext.insert(meal)
        do {
            try modelContext.save()
            isSaveConfirmationPresented = true
        } catch {
            validationMessage = AppLocalization.string("Не удалось сохранить запись. Попробуйте ещё раз.")
        }
    }

    private func nonNegativeValue(from text: String, field: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return 0 }
        guard let value = FoodieNumberParser.double(from: trimmed), value >= 0 else {
            validationMessage = AppLocalization.invalidValue(field: field)
            return nil
        }
        return value
    }

    private func optionalNonNegativeValue(from text: String, field: String) -> Double?? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return .some(nil) }
        guard let value = FoodieNumberParser.double(from: trimmed), value >= 0 else {
            validationMessage = AppLocalization.invalidValue(field: field)
            return nil
        }
        return .some(value)
    }
}

#Preview {
    NavigationStack {
        ManualMealView()
    }
    .modelContainer(PreviewData.container)
}
