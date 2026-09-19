import Foundation

extension Date {
    var foodieStartOfDay: Date {
        Calendar.autoupdatingCurrent.startOfDay(for: self)
    }

    func foodieIsSameDay(as other: Date) -> Bool {
        Calendar.autoupdatingCurrent.isDate(self, inSameDayAs: other)
    }

    var foodieShortDate: String {
        foodieShortDate(locale: AppLanguage.current.locale)
    }

    func foodieShortDate(locale: Locale) -> String {
        formatted(.dateTime.day().month(.wide).year().locale(locale))
    }

    var foodieTime: String {
        formatted(.dateTime.hour().minute().locale(AppLanguage.current.locale))
    }
}
