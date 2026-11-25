# Итоговый отчёт — Занятие 11: App Design (FoodieLocal)

## Среда сборки и запуска
- **Версия Xcode:** Xcode 27.0 (Build `27A266a`), SDK `MacOSX27.0.sdk` (запуск через `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`).
- **Устройство / платформа:** нативная сборка под **macOS (arm64, `My Mac`)** с компактным мобильным окном шириной `390 pt` (`MobileMacLayout`), выполненная по прямому запросу пользователя.
- **Результат сборки:** `** BUILD SUCCEEDED **` (`Debug`, `CODE_SIGNING_ALLOWED=NO`, отдельный `build/DerivedData`). Полный лог сохранён в [Build_Log.txt](Build_Log.txt).
- **Результат запуска:** приложение `build/DerivedData/Build/Products/Debug/FoodieLocal.app` успешно запущено с аргументами `-AppleLanguages (en) -AppleLocale en_US` и проверено вживую через macOS Accessibility (`AXUIElement`).

## Список изменённых файлов
- `FoodieLocal/App/FoodieLocalApp.swift` — добавлен `Week11Mode` (`isEnabled = true`), `ModelConfiguration(isStoredInMemoryOnly: Week11Mode.isEnabled)`, обновление `ensureSampleMeals` (3 учебные записи за 10-ю неделю: 420 + 670 + 510 = 1600 ккал только при `Week11Mode.isEnabled`).
- `FoodieLocal/Features/Today/TodayView.swift` — добавлен `@State private var week11Meals: [MealEntry]`, объединение в `selectedDayEntries` без дубликатов, передача `week11Meals.append(meal)` в `AddMealSheet`, безопасное удаление временных записей.
- `FoodieLocal/Features/AddMeal/AddMealSheet.swift` — проброс `onManualMealCreated` в `ManualMealView`.
- `FoodieLocal/Features/AddMeal/ManualMealView.swift` — свойство `canSave`, `.disabled(!canSave)` для macOS и iOS, защита от двойного нажатия в `save()`, передача новой записи через `onManualMealCreated` в `Week11Mode`.
- `FoodieLocal/Shared/MobileMacComponents.swift` — визуальное отображение неактивного состояния в `MobileMacPrimaryButton` через `@Environment(\.isEnabled)`.
- `FoodieLocal/Features/MealDetail/MealDetailView.swift` — обработка удаления временной записи (`entry.modelContext == nil`) через `onDeleted`.
- `FoodieLocalTests/FoodieLocalTests.swift` — добавлен `testGenerateWeek11Screenshots()` для генерации скриншотов 11-й недели.

## Что было реализовано ранее vs что исправлено
### Реализовано ранее
- Экраны `TodayView`, `AddMealSheet`, `ManualMealView`, `MealDetailView`, `MealRowView`, `HistoryView`, `SettingsView`.
- Модели `MealEntry`, `FoodComponent`, `DailyGoals`, `NutritionValues`, `MealType`.
- Парсинг и диапазонная валидация через `FoodieNumberParser` и `NutritionInputField`.
- Окно подтверждения сохранения («Запись сохранена» / `Entry saved`), подтверждение удаления («Удалить эту запись?» / `Delete this entry?`), локализация RU/EN, AI-режимы и macOS mobile shell (`390 pt`).

### Исправлено и доработано
1. Добавлен `Week11Mode` с хранением SwiftData в памяти (`isStoredInMemoryOnly: true`) и 3 учебными записями на 1600 ккал (ранее в локальном diff было 4 записи на 1820 ккал в постоянном хранилище).
2. Добавлены `canSave` и `.disabled(!canSave)` на кнопке сохранения в `ManualMealView` + серый неактивный стиль `MobileMacPrimaryButton`.
3. Реализовано временное хранение ручных записей в `TodayView` через `@State week11Meals` и `append` с пробросом из `ManualMealView` без записи на диск и без дублирования в `@Query`.

### Обнаруженные ошибки и ограничения среды
- Системный `xcode-select` указывает на `CommandLineTools`; проблема решена запуском `xcodebuild` с `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.
- В headless-сессии macOS у процесса отсутствует разрешение **Screen Recording (TCC)**, из-за чего `screencapture` возвращает ошибку `could not create image from window`, а `xcrun simctl` в фоне зависал на инициализации дисплея. Поэтому:
  - функциональный E2E-сценарий проверен на живом запущенном `FoodieLocal.app` через `AXUIElement`;
  - скриншоты UI (`01`–`09`, кроме системного алерта `05`) получены рендерингом реальных SwiftUI-экранов приложения через `NSHostingView` в `FoodieLocalTests` в едином разрешении `390×780` на английском языке.

## Как работает учебный режим (`Week11Mode`)
- При `Week11Mode.isEnabled == true`:
  - `ModelConfiguration(isStoredInMemoryOnly: true)` изолирует базу в памяти и не затрагивает пользовательские данные на диске;
  - при запуске создаются 3 демонстрационные записи (1600 ккал);
  - добавленные через `ManualMealView` блюда передаются через `onManualMealCreated` в `TodayView`, добавляются в `@State week11Meals` методом `append`, сразу отображаются в дневнике и полностью исчезают после завершения процесса.
- При `Week11Mode.isEnabled == false` возвращается обычное постоянное хранилище SwiftData.

## Результаты проверок
1. **Сборка и запуск:** `xcodebuild build` → `BUILD SUCCEEDED`; приложение `FoodieLocal.app` запускается без сбоев.
2. **Пустая форма:** `Save` неактивна (`AXEnabled = false`), кнопка визуально серая.
3. **Обязательные поля:** при названии `"   "` (одни пробелы) и `350` ккал, а также при отрицательных калориях (`-100`) `Save` остаётся неактивной (`AXEnabled = false`); после заполнения валидных данных `Save` становится активной (`AXEnabled = true`).
4. **Добавление записи:** блюдо «Овсянка с бананом» (`250` г, `Breakfast`, `350` ккал, Б `12`, Ж `8`, У `57`) сохранено через форму и окно подтверждения «Entry saved» (`Done`); в дневнике отображаются 4 блюда и `1,950 / 2,100 kcal` без дубликатов.
5. **Отмена:** после ввода произвольных данных в новой форме и возврата назад без сохранения лишняя запись не появилась (`1,950 / 2,100 kcal`).
6. **Навигация:** открыта карточка «Овсянка с бананом» в `MealDetailView`, проверены значения `["Овсянка с бананом", "250", "350", "12", "8", "57"]`, выполнен возврат назад.
7. **Временное хранение:** после принудительного завершения (`pkill`) и повторного запуска «Овсянка с бананом» исчезла, дневник снова показывает `1,600 / 2,100 kcal`.
8. **Регрессия и автотесты:** проверено окно подтверждения удаления (`Delete this entry?` + `Cancel`). `xcodebuild test` с `-skip-testing:FoodieLocalTests/AppleIntelligenceLiveTests` выполнил **107 тестов, 0 ошибок** (`TEST SUCCEEDED`). Live-тесты `AppleIntelligenceLiveTests` исключены флагом `-skip-testing`, как предусмотрено в корневом `README.md`.

## Полученные материалы
- `Screenshots/01_Diary_Before.png` — дневник до добавления (3 записи, 1600 ккал).
- `Screenshots/02_AddMeal_Menu.png` — меню `+` с пунктом `Manually`.
- `Screenshots/03_Empty_Form_Disabled_Save.png` — пустая форма с неактивной серой кнопкой `Save`.
- `Screenshots/04_Filled_Form.png` — заполненная форма («Овсянка с бананом») с активной оранжевой кнопкой `Save`.
- `Screenshots/04_Filled_Form_Nutrition.png` — нижняя часть заполненной формы с полями КБЖУ (`350`, `12`, `8`, `57`).
- `Screenshots/06_Diary_After.png` — дневник после добавления (4 записи, 1950 ккал).
- `Screenshots/07_Meal_Detail.png` — карточка добавленного блюда.
- `Screenshots/08_Diary_After_Cancel.png` — дневник после выхода из новой формы без сохранения.
- `Screenshots/09_Diary_After_Relaunch.png` — дневник после перезапуска (добавленное блюдо исчезло, 1600 ккал).
- `Code_Evidence.md` — реальные фрагменты кода.
- `Task_Card.md` — карточка задачи и 5-шаговый сценарий.
- `AI_Agent_Log.md` — журнал работы с ИИ-агентом (4 задачи).
- `Build_Log.txt` — полный лог сборки macOS.

## Видео и известные ограничения
- **Видео (`FoodieLocal_Week11_Demo.mp4`) и скриншот нативного алерта `05_Save_Confirmation.png` / скриншоты кода в Xcode (`10–12`):** не записаны из-за системного ограничения macOS (отсутствует разрешение Screen Recording TCC для CLI-сессии агента) и зависания фонового запуска iOS Simulator. При этом нативное окно подтверждения `Entry saved` проверено в живом процессе через `AXUIElement`, а весь код приведён в `Code_Evidence.md`.
