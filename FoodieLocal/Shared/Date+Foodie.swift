import Foundation

extension Date {
    var foodieStartOfDay: Date {
        Calendar.autoupdatingCurrent.startOfDay(for: self)
    }

    func foodieIsSameDay(as other: Date) -> Bool {
        Calendar.autoupdatingCurrent.isDate(self, inSameDayAs: other)
    }

    func foodieFollowingToday(previousToday: Date, now: Date, calendar: Calendar = .autoupdatingCurrent) -> Date {
        calendar.isDate(self, inSameDayAs: previousToday) ? calendar.startOfDay(for: now) : self
    }

    func foodieAdding(days: Int, calendar: Calendar = .autoupdatingCurrent) -> Date? {
        calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: self))
    }

    func foodieSettingTime(of referenceDate: Date, calendar: Calendar = .autoupdatingCurrent) -> Date {
        let time = calendar.dateComponents([.hour, .minute], from: referenceDate)
        return calendar.date(
            bySettingHour: time.hour ?? 0,
            minute: time.minute ?? 0,
            second: 0,
            of: self,
            matchingPolicy: .nextTime,
            repeatedTimePolicy: .first,
            direction: .forward
        ) ?? calendar.startOfDay(for: self)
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
