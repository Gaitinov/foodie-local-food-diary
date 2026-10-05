import Foundation

enum HistoryCalendarModel {
    static func monthCells(containing date: Date, calendar: Calendar = .autoupdatingCurrent) -> [Date?] {
        let components = calendar.dateComponents([.year, .month], from: date)
        guard let firstDay = calendar.date(from: components),
              let dayRange = calendar.range(of: .day, in: .month, for: firstDay) else {
            return []
        }

        let weekdayOffset = (calendar.component(.weekday, from: firstDay) - calendar.firstWeekday + 7) % 7
        let itemCount = ((weekdayOffset + dayRange.count + 6) / 7) * 7
        return (0..<itemCount).map { index in
            let day = index - weekdayOffset + 1
            guard day >= 1, day <= dayRange.count else { return nil }
            return calendar.date(byAdding: .day, value: day - 1, to: firstDay)
        }
    }

    static func movingMonth(from selectedDate: Date, by offset: Int, calendar: Calendar = .autoupdatingCurrent) -> Date? {
        let selected = calendar.dateComponents([.year, .month, .day], from: selectedDate)
        guard let firstOfSelectedMonth = calendar.date(from: DateComponents(year: selected.year, month: selected.month, day: 1)),
              let targetMonth = calendar.date(byAdding: .month, value: offset, to: firstOfSelectedMonth),
              let dayRange = calendar.range(of: .day, in: .month, for: targetMonth) else {
            return nil
        }

        let day = min(selected.day ?? 1, dayRange.count)
        return calendar.date(byAdding: .day, value: day - 1, to: targetMonth)
    }

    static func weekdaySymbols(calendar: Calendar = .autoupdatingCurrent, locale: Locale = AppLanguage.current.locale) -> [String] {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = locale
        let symbols = formatter.veryShortStandaloneWeekdaySymbols ?? formatter.veryShortWeekdaySymbols ?? []
        guard !symbols.isEmpty else { return [] }
        let firstIndex = (calendar.firstWeekday - 1) % symbols.count
        return Array(symbols[firstIndex...]) + Array(symbols[..<firstIndex])
    }

    static func monthTitle(for date: Date, locale: Locale = AppLanguage.current.locale) -> String {
        date.formatted(.dateTime.month(.wide).year().locale(locale))
            .capitalized(with: locale)
    }
}
