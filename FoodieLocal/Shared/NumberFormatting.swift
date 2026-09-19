import Foundation

extension Double {
    var foodieNumber: String {
        formatted(.number.precision(.fractionLength(0...1)).locale(AppLanguage.current.locale))
    }

    var foodieWholeNumber: String {
        formatted(.number.precision(.fractionLength(0)).locale(AppLanguage.current.locale))
    }
}
