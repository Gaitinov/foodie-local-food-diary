import SwiftUI

struct HistoryCalendarView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Binding var selectedDate: Date

    let entries: [MealEntry]
    let calorieGoal: Double
    let today: Date

    private let calendar = Calendar.autoupdatingCurrent

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: horizontalSizeClass == .compact ? 0 : 3), count: 7)
    }

    private var horizontalPadding: CGFloat {
        horizontalSizeClass == .compact ? 4 : 14
    }

    private var cells: [Date?] {
        HistoryCalendarModel.monthCells(containing: selectedDate, calendar: calendar)
    }

    private var weekdays: [String] {
        HistoryCalendarModel.weekdaySymbols(calendar: calendar)
    }

    var body: some View {
        VStack(spacing: 12) {
            monthHeader

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(Array(weekdays.enumerated()), id: \.offset) { _, weekday in
                    Text(weekday)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }

                ForEach(Array(cells.enumerated()), id: \.offset) { _, date in
                    if let date {
                        dayButton(date)
                    } else {
                        Color.clear
                            .frame(minHeight: 52)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .padding(.vertical, 14)
        .padding(.horizontal, horizontalPadding)
        .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityIdentifier("history.calendar")
    }

    private var monthHeader: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                previousMonthButton
                monthTitle
                todayButton
                nextMonthButton
            }
            VStack(spacing: 6) {
                monthTitle
                HStack {
                    previousMonthButton
                    Spacer(minLength: 0)
                    todayButton
                    Spacer(minLength: 0)
                    nextMonthButton
                }
            }
        }
    }

    private var monthTitle: some View {
        Text(HistoryCalendarModel.monthTitle(for: selectedDate))
            .font(.headline)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity)
            .accessibilityAddTraits(.isHeader)
    }

    private var previousMonthButton: some View {
        Button {
            moveMonth(by: -1)
        } label: {
            Image(systemName: "chevron.left")
                .font(.body.weight(.semibold))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppLocalization.string("Предыдущий месяц"))
        .accessibilityIdentifier("history.calendar.previous-month")
    }

    private var todayButton: some View {
        Button(AppLocalization.string("Сегодня")) {
            selectedDate = Date.now
        }
        .font(.caption.weight(.semibold))
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
        .frame(minWidth: 44, minHeight: 44)
        .accessibilityIdentifier("history.calendar.today")
    }

    private var nextMonthButton: some View {
        Button {
            moveMonth(by: 1)
        } label: {
            Image(systemName: "chevron.right")
                .font(.body.weight(.semibold))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppLocalization.string("Следующий месяц"))
        .accessibilityIdentifier("history.calendar.next-month")
    }

    private func dayButton(_ date: Date) -> some View {
        let dayEntries = entries.filter { calendar.isDate($0.consumedAt, inSameDayAs: date) }
        let calories = NutritionCalculator.total(for: dayEntries).calories
        let calorieText = dayEntries.isEmpty ? "—" : calories.foodieWholeNumber
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let isToday = calendar.isDate(date, inSameDayAs: today)

        return Button {
            selectedDate = date
        } label: {
            VStack(spacing: 2) {
                Text(date.formatted(.dateTime.day().locale(AppLanguage.current.locale)))
                    .font(.caption.weight(isSelected ? .bold : .medium))
                    .lineLimit(1)
                Text(calorieText)
                    .font(.caption2.weight(.medium))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                progressBar(for: calories, selected: isSelected)
            }
            .foregroundStyle(isSelected ? Color.black : Color.primary)
            .padding(.horizontal, 2)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 52)
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? Color.orange : Color.clear)
            }
            .overlay {
                if isToday && !isSelected {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(.primary, lineWidth: 1.5)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(date.foodieShortDate)
        .accessibilityValue(dayEntries.isEmpty
            ? AppLocalization.string("Нет записей")
            : AppLocalization.calorieAccessibility(
                current: calories.foodieWholeNumber,
                goal: calorieGoal.foodieWholeNumber
            ))
        .accessibilityAddTraits(.isButton)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("history.calendar.day.\(calendar.component(.day, from: date))")
    }

    private func progressBar(for calories: Double, selected: Bool) -> some View {
        let progress = calorieGoal > 0 ? min(max(calories / calorieGoal, 0), 1) : 0
        return GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(selected ? Color.black.opacity(0.75) : Color.primary.opacity(0.42))
                Capsule()
                    .fill(selected ? Color.black : Color.primary)
                    .frame(width: geometry.size.width * progress)
            }
        }
        .frame(height: 3)
    }

    private func moveMonth(by offset: Int) {
        guard let date = HistoryCalendarModel.movingMonth(from: selectedDate, by: offset, calendar: calendar) else { return }
        selectedDate = date
    }
}
