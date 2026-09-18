import Foundation

extension Double {
    var foodieNumber: String {
        formatted(.number.precision(.fractionLength(0...1)))
    }

    var foodieWholeNumber: String {
        formatted(.number.precision(.fractionLength(0)))
    }
}
