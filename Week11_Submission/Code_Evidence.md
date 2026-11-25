# Code Evidence — Занятие 11 (FoodieLocal)

Ниже приведены реальные фрагменты итогового кода проекта, реализующие сценарий ручного добавления блюда и временный учебный режим хранения для 11-й недели.

## 1. Объявление `@State` для полей формы
Файл: `FoodieLocal/Features/AddMeal/ManualMealView.swift`

```swift
@State private var name = ""
@State private var weight = ""
@State private var calories = ""
@State private var protein = ""
@State private var fat = ""
@State private var carbs = ""
@State private var mealType: MealType = .lunch
@State private var consumedAt: Date
@State private var isSaveConfirmationPresented = false
```
Хранит локальное состояние всех полей формы ручного ввода и состояния подтверждения сохранения.

## 2. `TextField`, `Picker` и `DatePicker`
Файл: `FoodieLocal/Features/AddMeal/ManualMealView.swift` и `FoodieLocal/Shared/MobileMacComponents.swift`

```swift
// iOS-ветка в ManualMealView.swift:
TextField("Название блюда *", text: $name)
    .textInputAutocapitalization(.sentences)
    .accessibilityLabel(AppLocalization.string("Название блюда, обязательное поле"))
TextField("Вес порции, г", text: $weight)
DatePicker("Дата и время", selection: $consumedAt, displayedComponents: [.date, .hourAndMinute])

Picker(selection: $mealType) {
    ForEach(MealType.allCases) { type in
        Text(type.title).tag(type)
    }
} label: {
    Text("Тип приёма пищи")
}

// macOS-ветка (мобильный стиль): MobileMacTextField (оборачивает TextField), MobileMacDateField (оборачивает DatePicker) и MobileMacMealTypePicker
```
Форма содержит поля названия, веса порции, даты и времени, типа приёма пищи, калорий, белков, жиров и углеводов.

## 3. Свойство `canSave`
Файл: `FoodieLocal/Features/AddMeal/ManualMealView.swift`

```swift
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
```
Блокирует сохранение при пустом или состоящем только из пробелов названии, пустых/отрицательных/некорректных калориях, некорректных необязательных числовых полях и во время показа окна подтверждения.

## 4. Модификатор `.disabled`
Файл: `FoodieLocal/Features/AddMeal/ManualMealView.swift` и `FoodieLocal/Shared/MobileMacComponents.swift`

```swift
// ManualMealView.swift (macOS):
MobileMacPrimaryButton(title: "Сохранить") {
    save()
}
.disabled(!canSave)
.accessibilityIdentifier("manual-meal.save")

// ManualMealView.swift (iOS):
Button("Сохранить") {
    save()
}
.fontWeight(.semibold)
.disabled(!canSave)

// MobileMacComponents.swift:
struct MobileMacPrimaryButton: View {
    @Environment(\.isEnabled) private var isEnabled
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(AppLocalization.string(title))
                .font(.headline)
                .foregroundStyle(isEnabled ? .black : .secondary)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(
                    isEnabled ? Color.orange : Color.gray.opacity(0.25),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppLocalization.string(title))
    }
}
```
Делает кнопку `Save` неактивной и визуально приглушённой (серой) при `!canSave`, и активной оранжевой после заполнения корректных данных.

## 5. Массив `@State` для добавленных блюд
Файл: `FoodieLocal/Features/Today/TodayView.swift`

```swift
@State private var week11Meals: [MealEntry]

init(initialWeek11Meals: [MealEntry] = []) {
    _week11Meals = State(initialValue: initialWeek11Meals)
}
```
И используется в отображении списка дня и расчёте итогов:
```swift
private var selectedDayEntries: [MealEntry] {
    let persisted = entries.filter { $0.consumedAt.foodieIsSameDay(as: selectedDate) }
    guard Week11Mode.isEnabled else { return persisted }
    let persistedIDs = Set(persisted.map(\.id))
    let temporary = week11Meals.filter {
        !persistedIDs.contains($0.id) && $0.consumedAt.foodieIsSameDay(as: selectedDate)
    }
    return (temporary + persisted).sorted { $0.consumedAt > $1.consumedAt }
}
```

## 6. Вызов `append`
Файл: `FoodieLocal/Features/Today/TodayView.swift`

```swift
.sheet(isPresented: $isAddMealPresented) {
    AddMealSheet(targetDate: selectedDate) { meal in
        week11Meals.append(meal)
    }
}
```
Добавляет созданную вручную запись в `@State`-массив `week11Meals`, сразу обновляя секции дневника и сводку калорий/БЖУ.

## 7. Передача записи из `ManualMealView` в `TodayView`
Файлы: `FoodieLocal/Features/AddMeal/ManualMealView.swift` → `AddMealSheet.swift` → `TodayView.swift`

```swift
// ManualMealView.swift:
let onManualMealCreated: ((MealEntry) -> Void)?
...
if Week11Mode.isEnabled, let onManualMealCreated {
    onManualMealCreated(meal)
    isSaveConfirmationPresented = true
    return
}

// AddMealSheet.swift:
let onManualMealCreated: ((MealEntry) -> Void)?
...
ManualMealView(
    targetDate: targetDate,
    onManualMealCreated: onManualMealCreated
) {
    dismiss()
}
```

## 8. Открытие формы через `sheet` и `NavigationLink`
Файлы: `FoodieLocal/Features/Today/TodayView.swift` и `FoodieLocal/Features/AddMeal/AddMealSheet.swift`

```swift
// TodayView.swift:
.sheet(isPresented: $isAddMealPresented) {
    AddMealSheet(targetDate: selectedDate) { meal in
        week11Meals.append(meal)
    }
}

// AddMealSheet.swift:
NavigationLink {
    ManualMealView(
        targetDate: targetDate,
        onManualMealCreated: onManualMealCreated
    ) {
        dismiss()
    }
} label: {
    AddMealOptionLabel(
        title: "Вручную",
        subtitle: "Введите данные самостоятельно",
        systemImage: "keyboard"
    )
}
```

## 9. Закрытие формы после сохранения
Файл: `FoodieLocal/Features/AddMeal/ManualMealView.swift`

```swift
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
```
При нажатии «Готово» / `Done` вызывается `onSaved()`, который в `AddMealSheet` вызывает `dismiss()` и возвращает пользователя в дневник.

## 10. Реализация временного режима хранения
Файл: `FoodieLocal/App/FoodieLocalApp.swift`

```swift
enum Week11Mode {
    static let isEnabled = true
}
...
let configuration = ModelConfiguration(isStoredInMemoryOnly: Week11Mode.isEnabled)
modelContainer = try ModelContainer(for: schema, configurations: [configuration])
Self.ensureDefaultGoals(in: modelContainer.mainContext)
if Week11Mode.isEnabled {
    Self.ensureSampleMeals(in: modelContainer.mainContext)
}
```
В учебном режиме (`Week11Mode.isEnabled == true`) используется SwiftData-контейнер в памяти (`isStoredInMemoryOnly: true`) с тремя демонстрационными записями (суммарно 1600 ккал), а добавляемые вручную блюда хранятся в `@State` `week11Meals` и не записываются на диск.
