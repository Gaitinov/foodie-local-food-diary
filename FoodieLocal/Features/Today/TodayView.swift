import Combine
import SwiftData
import SwiftUI
#if os(macOS)
import AppKit
#endif

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \MealEntry.consumedAt, order: .reverse) private var entries: [MealEntry]
    @Query private var goals: [DailyGoals]
    @State private var selectedDate = Date.now.foodieStartOfDay
    @State private var observedToday = Date.now.foodieStartOfDay
    @State private var week11Meals: [MealEntry]
    @State private var isAddMealPresented = false
    @State private var deletionMessage: String?
    @State private var mealToDelete: MealEntry?
    @State private var isDeleteConfirmationPresented = false

    init(initialWeek11Meals: [MealEntry] = []) {
        _week11Meals = State(initialValue: initialWeek11Meals)
    }

    private var selectedDayEntries: [MealEntry] {
        let persisted = entries.filter { $0.consumedAt.foodieIsSameDay(as: selectedDate) }
        guard Week11Mode.isEnabled else { return persisted }
        let persistedIDs = Set(persisted.map(\.id))
        let temporary = week11Meals.filter {
            !persistedIDs.contains($0.id) && $0.consumedAt.foodieIsSameDay(as: selectedDate)
        }
        return (temporary + persisted).sorted { $0.consumedAt > $1.consumedAt }
    }

    private var isShowingToday: Bool {
        selectedDate.foodieIsSameDay(as: .now)
    }

    private var selectedDayTitle: String {
        guard !isShowingToday else { return AppLocalization.string("Сегодня") }
        return selectedDate
            .formatted(.dateTime.weekday(.wide).locale(AppLanguage.current.locale))
            .capitalized(with: AppLanguage.current.locale)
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
            ZStack(alignment: .bottomTrailing) {
                Group {
#if os(macOS)
                    VStack(spacing: 0) {
                        MobileMacNavigationBar(title: "Дневник")
                        diaryContent
                    }
#else
                    diaryContent
                        .navigationTitle("Дневник")
                        .navigationBarTitleDisplayMode(.inline)
#endif
                }
                Button {
                    isAddMealPresented = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 62, height: 62)
                        .background(.orange, in: Circle())
                        .shadow(color: .black.opacity(0.18), radius: 10, y: 5)
                }
                .accessibilityLabel("Добавить еду")
                .accessibilityIdentifier("diary.add-meal")
#if os(macOS)
                .buttonStyle(.plain)
#endif
                .contentShape(Circle())
                .padding(.trailing, 22)
                .padding(.bottom, 18)
            }
            .sheet(isPresented: $isAddMealPresented) {
                AddMealSheet(targetDate: selectedDate) { meal in
                    week11Meals.append(meal)
                }
            }
        }
        .onAppear { updateToday() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { updateToday() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            updateToday()
        }
        .confirmationDialog(
            "Удалить эту запись?",
            isPresented: $isDeleteConfirmationPresented,
            titleVisibility: .visible,
            presenting: mealToDelete
        ) { meal in
            Button("Удалить", role: .destructive) {
                delete(meal)
                mealToDelete = nil
            }
            Button("Отмена", role: .cancel) { mealToDelete = nil }
        } message: { meal in
            Text(meal.name)
        }
        .alert("Удалить запись", isPresented: Binding(
            get: { deletionMessage != nil },
            set: { if !$0 { deletionMessage = nil } }
        )) {
            Button("Готово", role: .cancel) {
                deletionMessage = nil
            }
        } message: {
            Text(deletionMessage ?? "")
        }
    }

    @ViewBuilder
    private var diaryContent: some View {
        VStack(spacing: 0) {
            dayNavigator

            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        NutritionSummaryView(
                            title: isShowingToday ? "Сегодня" : "Итого за день",
                            total: NutritionCalculator.total(for: selectedDayEntries),
                            goals: dailyGoals
                        )

                        DayTransferControls(entries: selectedDayEntries, selectedDate: selectedDate)

                        VStack(alignment: .leading, spacing: 20) {
                            ForEach(MealType.allCases.sorted { $0.sortOrder < $1.sortOrder }) { mealType in
                                MealSection(
                                    mealType: mealType,
                                    entries: selectedDayEntries.filter { $0.mealType == mealType },
                                    onDelete: requestDeletion,
                                    onEntryDeleted: { meal in
                                        week11Meals.removeAll { $0.id == meal.id }
                                    }
                                )
                            }
                        }
                    }
                    .id(selectedDate.foodieStartOfDay)
                    .padding(.horizontal)
                    .padding(.top, 12)
                    .padding(.bottom, 100)
                }
                .onChange(of: selectedDate) { _, newDate in
                    scrollProxy.scrollTo(newDate.foodieStartOfDay, anchor: .top)
                }
            }
        }
#if os(iOS)
        .background(Color(uiColor: .systemGroupedBackground))
#else
        .background(Color(nsColor: .windowBackgroundColor))
#endif
    }

    private var dayNavigator: some View {
        HStack(spacing: 8) {
            Button {
                moveSelectedDate(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(AppLocalization.string("Предыдущий день"))
            .accessibilityIdentifier("diary.previous-day")

            VStack(alignment: .leading, spacing: 4) {
                Text(selectedDayTitle)
                    .font(.largeTitle.bold())
                Text(selectedDate.foodieShortDate)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityHint(AppLocalization.string("Используйте кнопки перехода по дням, чтобы сменить дату."))

            Button {
                moveSelectedDate(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(AppLocalization.string("Следующий день"))
            .accessibilityIdentifier("diary.next-day")
        }
        .padding(.horizontal)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 44)
                .onEnded { value in
                    let horizontal = value.translation.width
                    let vertical = value.translation.height
                    guard abs(horizontal) >= 48, abs(horizontal) > abs(vertical) * 1.5 else { return }
                    moveSelectedDate(by: horizontal < 0 ? 1 : -1)
                }
        )
        .accessibilityIdentifier("diary.day-navigation")
    }

    private func moveSelectedDate(by days: Int) {
        guard let newDate = selectedDate.foodieAdding(days: days) else { return }
        selectedDate = newDate
    }

    private func updateToday() {
        let today = Date.now.foodieStartOfDay
        selectedDate = selectedDate.foodieFollowingToday(previousToday: observedToday, now: today)
        observedToday = today
    }

    private func requestDeletion(_ meal: MealEntry) {
        mealToDelete = meal
        isDeleteConfirmationPresented = true
    }

    private func delete(_ meal: MealEntry) {
        if Week11Mode.isEnabled {
            week11Meals.removeAll { $0.id == meal.id }
            guard meal.modelContext != nil else { return }
        }
        do {
            if try MealEntryDeletion.delete(meal, in: modelContext) == .deletedButPhotoCleanupFailed {
                deletionMessage = AppLocalization.string("Запись удалена, но сохранённую фотографию не удалось удалить.")
            }
        } catch {
            deletionMessage = AppLocalization.string("Не удалось удалить запись. Попробуйте ещё раз.")
        }
    }
}

private struct MealSection: View {
    let mealType: MealType
    let entries: [MealEntry]
    let onDelete: (MealEntry) -> Void
    let onEntryDeleted: (MealEntry) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(mealType.title, systemImage: mealType.systemImage)
                .font(.headline)

            if entries.isEmpty {
                Text("Пока пусто")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
            } else {
                VStack(spacing: 0) {
                    ForEach(entries) { meal in
                        HStack(spacing: 8) {
                            NavigationLink {
                                MealDetailView(entry: meal, onDeleted: { onEntryDeleted(meal) })
                            } label: {
                                MealRowView(meal: meal)
                            }
                            .buttonStyle(.plain)

                            Button {
                                onDelete(meal)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.red)
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(AppLocalization.format("Удалить %@", meal.name))
                        }
                        .contentShape(Rectangle())
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 20)
                                .onEnded { value in
                                    let horizontal = value.translation.width
                                    let vertical = value.translation.height
                                    guard horizontal <= -48, abs(horizontal) > abs(vertical) * 1.5 else { return }
                                    onDelete(meal)
                                }
                        )
                    }
                }
                .padding(.horizontal, 14)
                .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
    }
}

#Preview {
    TodayView()
        .modelContainer(PreviewData.container)
        .environmentObject(DayMealTransferClipboard())
}
