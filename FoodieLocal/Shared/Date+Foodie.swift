import Foundation

extension Date {
    var foodieStartOfDay: Date {
        Calendar.autoupdatingCurrent.startOfDay(for: self)
    }

    func foodieIsSameDay(as other: Date) -> Bool {
        Calendar.autoupdatingCurrent.isDate(self, inSameDayAs: other)
    }

    var foodieShortDate: String {
        formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "ru_RU")))
    }

    var foodieTime: String {
        formatted(date: .omitted, time: .shortened)
    }
}
