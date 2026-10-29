import Foundation

enum AppLanguage: String, Equatable, Sendable {
    case russian = "ru"
    case english = "en"

    static var current: AppLanguage {
        resolve(from: Locale.preferredLanguages)
    }

    static func resolve(from identifiers: [String]) -> AppLanguage {
        let identifier = identifiers.first?.lowercased()
            ?? Locale.current.identifier.lowercased()
        return identifier.hasPrefix("ru") ? .russian : .english
    }

    var locale: Locale {
        switch self {
        case .russian:
            Locale(identifier: "ru_RU")
        case .english:
            Locale(identifier: "en_US")
        }
    }
}

enum AppLocalization {
    static func string(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: key, table: "Localizable")
    }

    static func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(
            format: string(key),
            locale: AppLanguage.current.locale,
            arguments: arguments
        )
    }

    static var ambiguousNumber: String {
        string("Неоднозначное число. Например: 1.234 или 1,2340 — дробь; 1234 — целое.")
    }

    static func ambiguousNumber(
        field: String,
        componentNumber: Int?,
        componentName: String? = nil
    ) -> String {
        if let componentNumber {
            let localizedFieldName = localizedField(field)
            let trimmedComponentName = componentName?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let trimmedComponentName, !trimmedComponentName.isEmpty {
                return format(
                    "В компоненте №%ld «%@» неоднозначно указано число в поле «%@». Например: 1.234 или 1,2340 — дробь; 1234 — целое.",
                    componentNumber,
                    trimmedComponentName,
                    localizedFieldName
                )
            }

            return format(
                "В компоненте №%ld неоднозначно записано число в поле «%@». Например: 1.234 или 1,2340 — дробь; 1234 — целое.",
                componentNumber,
                localizedFieldName
            )
        }

        return format(
            "В итоговом блюде неоднозначно записано число в поле «%@». Например: 1.234 или 1,2340 — дробь; 1234 — целое.",
            localizedField(field)
        )
    }

    static func invalidValue(field: String, rule: NutritionInputField) -> String {
        let formatter = NumberFormatter()
        formatter.locale = AppLanguage.current.locale
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        let maximum = formatter.string(from: NSNumber(value: rule.maximum))
            ?? String(Int(rule.maximum))
        let key = rule.maximumIsExclusive
            ? "Проверьте значение %@: оно должно быть неотрицательным и меньше %@."
            : "Проверьте значение %@: оно должно быть от 0 до %@."
        return format(key, localizedField(field), maximum)
    }

    static func invalidValue(field: String) -> String {
        format(
            "Проверьте значение %@: оно должно быть конечным, неотрицательным числом в допустимом диапазоне.",
            localizedField(field)
        )
    }

    static func unavailableModeMessage(modeKey: String) -> String {
        format(
            "%@ подключится на следующем этапе после завершения offline-milestone.",
            string(modeKey)
        )
    }

    static func historyEntryAdded(date: String) -> String {
        format("Запись добавлена. Откройте «Историю», чтобы увидеть её за %@.", date)
    }

    static func calorieProgress(current: String, goal: String) -> String {
        format("%@ / %@ ккал", current, goal)
    }

    static func calorieAccessibility(current: String, goal: String) -> String {
        format("%@ из %@ килокалорий", current, goal)
    }

    static func nutrientAccessibility(value: String, goal: String, unit: String) -> String {
        format("%@ из %@ %@", value, goal, string(unit))
    }

    static func nutrientProgress(value: String, goal: String, unit: String) -> String {
        format("%@ / %@ %@", value, goal, string(unit))
    }

    static func mealCalories(calories: String) -> String {
        format("%@ ккал", calories)
    }

    static func mealAccessibility(name: String, calories: String, time: String) -> String {
        format("%@, %@ килокалорий, %@", name, calories, time)
    }

    static func averageCalories(value: String) -> String {
        format("%@ ккал", value)
    }

    static func averageMacros(protein: String, fat: String, carbs: String) -> String {
        format(
            "Белки %@ г · Жиры %@ г · Углеводы %@ г",
            protein,
            fat,
            carbs
        )
    }

    static func favoriteFoodRow(calories: String, portion: String) -> String {
        format("%@ ккал на 100 г · порция %@ г", calories, portion)
    }

    static func dayTransferStatus(count: Int, date: String) -> String {
        format("Скопировано: %@ · %@", dayEntryCount(count), date)
    }

    static func dayTransferPastePrompt(count: Int, date: String) -> String {
        format("Добавить %@ за %@? Существующие записи сохранятся.", dayEntryCount(count), date)
    }

    static func dayCopied(count: Int) -> String {
        format("Скопировано: %@.", dayEntryCount(count))
    }

    static func dayPasted(count: Int) -> String {
        format("Добавлено в дневник: %@.", dayEntryCount(count))
    }

    static func dayEntryNounKey(for count: Int, language: AppLanguage) -> String {
        switch language {
        case .english:
            return count == 1 ? "запись" : "записей"
        case .russian:
            let lastTwoDigits = count % 100
            let lastDigit = count % 10
            if (11...14).contains(lastTwoDigits) {
                return "записей"
            } else {
                switch lastDigit {
                case 1: return "запись"
                case 2...4: return "записи"
                default: return "записей"
                }
            }
        }
    }

    private static func dayEntryCount(_ count: Int) -> String {
        format("%@ %@", count.foodieWholeNumber, string(dayEntryNounKey(for: count, language: .current)))
    }

    static func calendarCalories(value: String) -> String {
        format("%@ ккал", value)
    }

    static func localizedField(_ field: String) -> String {
        switch field {
        case "Калории":
            string("калорий")
        case "Белки":
            string("белка")
        case "Жиры":
            string("жиров")
        case "Углеводы":
            string("углеводов")
        case "dish_name":
            string("dish name")
        case "nutrition":
            string("nutrition")
        case "uncertainties":
            string("uncertainties")
        default:
            string(field)
        }
    }
}
