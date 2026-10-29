import Foundation

enum NutritionInputField: Equatable {
    case mealCalories
    case mealMacroGrams
    case portionWeight
    case dailyCalories
    case dailyMacroGrams

    var maximum: Double {
        switch self {
        case .mealCalories:
            10_000
        case .mealMacroGrams:
            1_000
        case .portionWeight, .dailyMacroGrams:
            10_000
        case .dailyCalories:
            100_000
        }
    }

    var maximumIsExclusive: Bool {
        self == .mealCalories
    }

    func accepts(_ value: Double) -> Bool {
        guard value.isFinite, value >= 0 else { return false }
        return maximumIsExclusive ? value < maximum : value <= maximum
    }

    func accepts(_ value: Double, preserving unchangedValue: Double?) -> Bool {
        accepts(value) || value == unchangedValue
    }
}

enum NutritionInputLimits {
    static let maximumNameLength = 200
    static let maximumNotesLength = 2_000
    static let maximumComponents = 20
}

enum FoodieNumberParser {
    static func double(from text: String) -> Double? {
        double(from: text, language: AppLanguage.current)
    }

    static func double(from text: String, language: AppLanguage) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              !isAmbiguousDecimal(trimmed, language: language),
              let normalized = normalizedNumber(from: trimmed, language: language),
              let value = Double(normalized), value.isFinite else {
            return nil
        }
        return value
    }

    static func isAmbiguousDecimal(_ text: String, language: AppLanguage = .current) -> Bool {
        guard language == .english else { return false }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: ",", omittingEmptySubsequences: false)
        guard parts.count == 2,
              ungroupedInteger(trimmed[...], separator: ",") != nil else {
            return false
        }
        return !isZero(parts[0])
    }

    private static func normalizedNumber(from text: String, language: AppLanguage) -> String? {
        let decimalSeparator: Character = language == .russian ? "," : "."
        let groupingSeparator: Character = language == .russian ? "." : ","
        let containsDecimal = text.contains(decimalSeparator)
        let containsGrouping = text.contains(groupingSeparator)

        if containsDecimal && containsGrouping {
            let parts = text.split(separator: decimalSeparator, omittingEmptySubsequences: false)
            guard parts.count == 2,
                  let integer = ungroupedInteger(parts[0], separator: groupingSeparator) else {
                return nil
            }
            return "\(integer).\(parts[1])"
        }

        if containsDecimal {
            let parts = text.split(separator: decimalSeparator, omittingEmptySubsequences: false)
            guard parts.count == 2 else { return nil }
            return text.replacingOccurrences(of: String(decimalSeparator), with: ".")
        }

        guard containsGrouping else { return text }

        if language == .russian {
            let parts = text.split(separator: groupingSeparator, omittingEmptySubsequences: false)
            if parts.count == 2 { return text }
            if let integer = ungroupedInteger(text[...], separator: groupingSeparator) {
                return integer
            }
            return nil
        }

        let parts = text.split(separator: groupingSeparator, omittingEmptySubsequences: false)
        if let integer = ungroupedInteger(text[...], separator: groupingSeparator) {
            if parts.count == 2, isZero(parts[0]) {
                return "\(parts[0]).\(parts[1])"
            }
            return integer
        }

        guard parts.count == 2 else { return nil }
        return "\(parts[0]).\(parts[1])"
    }

    private static func isZero(_ text: Substring) -> Bool {
        let sign = text.first.map { $0 == "-" || $0 == "+" ? 1 : 0 } ?? 0
        let digits = text.dropFirst(sign)
        return !digits.isEmpty && digits.allSatisfy { $0 == "0" }
    }

    private static func ungroupedInteger(_ text: Substring, separator: Character) -> String? {
        let sign = text.first.map { $0 == "-" || $0 == "+" ? String($0) : "" } ?? ""
        let unsigned = sign.isEmpty ? text : text.dropFirst()
        let groups = unsigned.split(separator: separator, omittingEmptySubsequences: false)
        guard groups.count > 1,
              let first = groups.first,
              (1...3).contains(first.count),
              groups.allSatisfy({ $0.utf8.allSatisfy { (48...57).contains($0) } }),
              groups.dropFirst().allSatisfy({ $0.count == 3 }) else {
            return nil
        }
        return sign + groups.joined()
    }

    static func validatedDouble(from text: String, field: NutritionInputField) -> Double? {
        guard let value = double(from: text), field.accepts(value) else { return nil }
        return value
    }

    static func isValid(_ value: Double?, for field: NutritionInputField) -> Bool {
        guard let value else { return true }
        return field.accepts(value)
    }
}
