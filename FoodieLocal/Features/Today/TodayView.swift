import SwiftData
import SwiftUI
#if os(macOS)
import AppKit
#endif

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MealEntry.consumedAt, order: .reverse) private var entries: [MealEntry]
    @Query private var goals: [DailyGoals]
    @State private var isAddMealPresented = false
    @State private var deletionMessage: String?

    private var todayEntries: [MealEntry] {
        entries.filter { $0.consumedAt.foodieIsSameDay(as: .now) }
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
                AddMealSheet()
            }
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
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Сегодня")
                        .font(.largeTitle.bold())
                    Text(Date.now.foodieShortDate)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                NutritionSummaryView(
                    total: NutritionCalculator.total(for: todayEntries),
                    goals: dailyGoals
                )

                VStack(alignment: .leading, spacing: 20) {
                    ForEach(MealType.allCases.sorted { $0.sortOrder < $1.sortOrder }) { mealType in
                        MealSection(
                            mealType: mealType,
                            entries: todayEntries.filter { $0.mealType == mealType },
                            onDelete: delete
                        )
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 12)
            .padding(.bottom, 100)
        }
#if os(iOS)
        .background(Color(uiColor: .systemGroupedBackground))
#else
        .background(Color(nsColor: .windowBackgroundColor))
#endif
    }

    private func delete(_ meal: MealEntry) {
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
                        NavigationLink {
                            MealDetailView(entry: meal)
                        } label: {
                            MealRowView(meal: meal)
                        }
                        .buttonStyle(.plain)
                        .swipeActions {
                            Button(role: .destructive) {
                                onDelete(meal)
                            } label: {
                                Label("Удалить", systemImage: "trash")
                            }
                        }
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
}
