import SwiftData
import SwiftUI

struct MealDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let entry: MealEntry

    @State private var name: String
    @State private var weight: String
    @State private var calories: String
    @State private var protein: String
    @State private var fat: String
    @State private var carbs: String
    @State private var mealType: MealType
    @State private var consumedAt: Date
    @State private var validationMessage: String?
    @State private var isDeleteConfirmationPresented = false

    init(entry: MealEntry) {
        self.entry = entry
        _name = State(initialValue: entry.name)
        _weight = State(initialValue: entry.estimatedWeight.map { String($0) } ?? "")
        _calories = State(initialValue: String(entry.calories))
        _protein = State(initialValue: String(entry.protein))
        _fat = State(initialValue: String(entry.fat))
        _carbs = State(initialValue: String(entry.carbs))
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

                    if let validationMessage {
                        macOSFormSection("Проверка") {
                            Label(validationMessage, systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                        }
                    }

                    macOSFormSection("Опасная зона") {
                        Button("Удалить запись", role: .destructive) {
                            isDeleteConfirmationPresented = true
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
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

            if let validationMessage {
                Section {
                    Label(validationMessage, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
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
                modelContext.delete(entry)
                try? modelContext.save()
                dismiss()
            }
            Button("Отмена", role: .cancel) {}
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
        guard let caloriesValue = positiveOrZero(calories, field: "калорий"),
              let proteinValue = optionalMacroValue(protein, field: "белка"),
              let fatValue = optionalMacroValue(fat, field: "жиров"),
              let carbsValue = optionalMacroValue(carbs, field: "углеводов"),
              let weightValue = optionalPositiveOrZero(weight, field: "веса") else {
            return
        }

        entry.name = trimmedName
        entry.consumedAt = consumedAt
        entry.mealType = mealType
        entry.calories = caloriesValue
        entry.protein = proteinValue
        entry.fat = fatValue
        entry.carbs = carbsValue
        entry.estimatedWeight = weightValue

        if let component = entry.components.first {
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
            validationMessage = AppLocalization.string("Не удалось сохранить изменения. Попробуйте ещё раз.")
        }
    }

    private func positiveOrZero(_ text: String, field: String) -> Double? {
        guard let value = FoodieNumberParser.double(from: text), value >= 0 else {
            validationMessage = AppLocalization.invalidValue(field: field)
            return nil
        }
        return value
    }

    private func optionalMacroValue(_ text: String, field: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return 0 }
        guard let value = FoodieNumberParser.double(from: trimmed), value >= 0 else {
            validationMessage = AppLocalization.invalidValue(field: field)
            return nil
        }
        return value
    }

    private func optionalPositiveOrZero(_ text: String, field: String) -> Double?? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .some(nil) }
        guard let value = FoodieNumberParser.double(from: trimmed), value >= 0 else {
            validationMessage = AppLocalization.invalidValue(field: field)
            return nil
        }
        return .some(value)
    }
}

#Preview {
    NavigationStack {
        MealDetailView(entry: PreviewData.sampleMeal)
    }
    .modelContainer(PreviewData.container)
}
