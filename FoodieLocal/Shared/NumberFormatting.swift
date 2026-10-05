import Foundation

extension Double {
    var foodieEditableNumber: String {
        let value = String(self)
        return value.hasSuffix(".0") ? String(value.dropLast(2)) : value
    }

    var foodieNumber: String {
        formatted(.number.precision(.fractionLength(0...1)).locale(AppLanguage.current.locale))
    }

    var foodieWholeNumber: String {
        formatted(.number.precision(.fractionLength(0)).locale(AppLanguage.current.locale))
    }
}

extension Int {
    var foodieWholeNumber: String {
        formatted(.number.precision(.fractionLength(0)).locale(AppLanguage.current.locale))
    }
}
