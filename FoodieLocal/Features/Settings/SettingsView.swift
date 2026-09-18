import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var goals: [DailyGoals]

    @State private var calories = "2100"
    @State private var protein = "140"
    @State private var fat = "70"
    @State private var carbs = "250"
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
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Статус")
                                Spacer(minLength: 8)
                                Text("Не подключено")
                                    .foregroundStyle(.secondary)
                            }

                            Text("Gemini подключится на следующем этапе. Дневник и ручной ввод уже работают без интернета.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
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
                            HStack(spacing: 10) {
                                Image(systemName: "lock.fill")
                                    .foregroundStyle(.secondary)
                                Text("Сохранять фотографии еды")
                                Spacer(minLength: 8)
                                Text("Недоступно")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            Text("Настройка появится вместе с AI-анализом фотографий.")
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

                    MobileMacPrimaryButton(title: "Сохранить") {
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
                    LabeledContent("Статус", value: "Не подключено")
                    Text("Gemini подключится на следующем этапе. Дневник и ручной ввод уже работают без интернета.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("AI Provider")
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
                    Toggle("Сохранять фотографии еды", isOn: .constant(false))
                        .disabled(true)
                    Text("Настройка появится вместе с AI-анализом фотографий.")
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
                Button("Сохранить") {
                    saveGoals()
                }
                .fontWeight(.semibold)
            }
        }
#endif
        .onAppear(perform: loadGoals)
    }

#if os(macOS)
    @ViewBuilder
    private func macSettingsSection<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
            content()
        }
        .padding(16)
        .frame(width: 358, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func macGoalField(_ title: String, text: Binding<String>, unit: String) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .frame(width: 84, alignment: .leading)
            MobileMacTextField(text: text, placeholder: title)
                .accessibilityLabel(title)
            Text(unit)
                .foregroundStyle(.secondary)
                .frame(width: 32, alignment: .trailing)
        }
    }
#endif

    private func goalField(_ title: String, text: Binding<String>, unit: String) -> some View {
        HStack {
            TextField(title, text: text)
#if os(iOS)
                .keyboardType(.decimalPad)
#endif
            Text(unit)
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
            message = "Цели сохранены."
            messageIsError = false
        } catch {
            message = "Не удалось сохранить цели. Попробуйте ещё раз."
            messageIsError = true
        }
    }

    private func nonNegative(_ text: String, title: String) -> Double? {
        guard let value = FoodieNumberParser.double(from: text), value >= 0 else {
            message = "Укажите неотрицательное значение \(title)."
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
