import Combine
import SwiftData
import SwiftUI

struct HistoryView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \MealEntry.consumedAt, order: .reverse) private var entries: [MealEntry]
    @Query private var goals: [DailyGoals]
    @State private var selectedDate = Date.now
    @State private var today = Date.now.foodieStartOfDay

    private var selectedEntries: [MealEntry] {
        entries.filter { $0.consumedAt.foodieIsSameDay(as: selectedDate) }
    }

    private var dailyGoals: NutritionValues {
        goals.first?.nutritionValues ?? NutritionValues(
            calories: 2_100,
            protein: 140,
            fat: 70,
            carbs: 250
        )
    }

    var body: some View {
        NavigationStack {
#if os(macOS)
            VStack(spacing: 0) {
                MobileMacNavigationBar(title: "История")
                macHistoryContent
            }
#else
            historyContent
                .navigationTitle("История")
#endif
        }
        .onAppear { updateToday() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { updateToday() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            updateToday()
        }
    }

    private func updateToday() {
        today = Date.now.foodieStartOfDay
    }

#if os(macOS)
    @ViewBuilder
    private var macHistoryContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HistoryCalendarView(
                    selectedDate: $selectedDate,
                    entries: entries,
                    calorieGoal: dailyGoals.calories,
                    today: today
                )
                .frame(width: 358, alignment: .leading)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                Text(selectedDate.foodieShortDate)
                    .font(.headline)

                NutritionSummaryView(
                    title: "Итого за день",
                    total: NutritionCalculator.total(for: selectedEntries),
                    goals: dailyGoals
                )

                DayTransferControls(entries: selectedEntries, selectedDate: selectedDate)

                if selectedEntries.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Нет записей", systemImage: "fork.knife.circle")
                            .font(.headline)
                        Text("В этот день еда ещё не добавлена.")
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .frame(width: 358, alignment: .leading)
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                ForEach(MealType.allCases.sorted { $0.sortOrder < $1.sortOrder }) { mealType in
                    let meals = selectedEntries.filter { $0.mealType == mealType }
                    if !meals.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(mealType.title)
                                .font(.headline)

                            VStack(spacing: 0) {
                                ForEach(meals) { meal in
                                    NavigationLink {
                                        MealDetailView(entry: meal)
                                    } label: {
                                        MealRowView(meal: meal)
                                    }
                                    .buttonStyle(.plain)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                }
                            }
                            .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Последние 7 дней")
                        .font(.headline)
                    SevenDayAverages(entries: entries, calendar: .autoupdatingCurrent, today: today)
                }
                .padding(16)
                .frame(width: 358, alignment: .leading)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 24)
            .frame(width: 390, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(nsColor: .windowBackgroundColor))
    }
#endif

    @ViewBuilder
    private var historyContent: some View {
        List {
            Section {
                HistoryCalendarView(
                    selectedDate: $selectedDate,
                    entries: entries,
                    calorieGoal: dailyGoals.calories,
                    today: today
                )
                .accessibilityLabel(AppLocalization.string("Календарь калорий"))
            }
            .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
            .listRowBackground(Color.clear)

            Section {
                NutritionSummaryView(
                    title: "Итого за день",
                    total: NutritionCalculator.total(for: selectedEntries),
                    goals: dailyGoals
                )
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                .listRowBackground(Color.clear)

                DayTransferControls(entries: selectedEntries, selectedDate: selectedDate)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 8, trailing: 0))
                    .listRowBackground(Color.clear)
            } header: {
                Text(selectedDate.foodieShortDate)
            }

            if selectedEntries.isEmpty {
                Section {
                    ContentUnavailableView(
                        "Нет записей",
                        systemImage: "fork.knife.circle",
                        description: Text("В этот день еда ещё не добавлена.")
                    )
                }
            }

            ForEach(MealType.allCases.sorted { $0.sortOrder < $1.sortOrder }) { mealType in
                let meals = selectedEntries.filter { $0.mealType == mealType }
                if !meals.isEmpty {
                    Section(mealType.title) {
                        ForEach(meals) { meal in
                            NavigationLink {
                                MealDetailView(entry: meal)
                            } label: {
                                MealRowView(meal: meal)
                            }
                        }
                    }
                }
            }

            Section("Последние 7 дней") {
                SevenDayAverages(entries: entries, calendar: .autoupdatingCurrent, today: today)
            }
        }
#if os(iOS)
        .listStyle(.insetGrouped)
#else
        .listStyle(.inset)
#endif
    }
}

private struct SevenDayAverages: View {
    let entries: [MealEntry]
    let calendar: Calendar
    let today: Date

    private var average: NutritionValues {
        let days = (0..<7).map { offset in
            calendar.date(byAdding: .day, value: -offset, to: today) ?? today
        }
        let totals = days.map { day in
            NutritionCalculator.total(for: entries.filter { $0.consumedAt.foodieIsSameDay(as: day) })
        }
        let total = NutritionCalculator.total(for: totals)
        return NutritionValues(
            calories: total.calories / 7,
            protein: total.protein / 7,
            fat: total.fat / 7,
            carbs: total.carbs / 7
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Средние значения за день")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(AppLocalization.averageCalories(value: average.calories.foodieWholeNumber))
                .font(.headline)
            Text(
                AppLocalization.averageMacros(
                    protein: average.protein.foodieNumber,
                    fat: average.fat.foodieNumber,
                    carbs: average.carbs.foodieNumber
                )
            )
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    HistoryView()
        .modelContainer(PreviewData.container)
        .environmentObject(DayMealTransferClipboard())
}
