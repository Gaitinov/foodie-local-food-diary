import SwiftData
import SwiftUI

#if os(macOS)
import AppKit
#endif

enum Week11Mode {
    static let isEnabled = true
}

@main
struct FoodieLocalApp: App {
    private let modelContainer: ModelContainer

    init() {
#if os(macOS)
        Self.installApplicationIcon()
#endif

        let schema = Schema([
            MealEntry.self,
            FoodComponent.self,
            DailyGoals.self
        ])

        do {
            let configuration = ModelConfiguration(isStoredInMemoryOnly: Week11Mode.isEnabled)
            modelContainer = try ModelContainer(for: schema, configurations: [configuration])
            Self.ensureDefaultGoals(in: modelContainer.mainContext)
            if Week11Mode.isEnabled {
                Self.ensureSampleMeals(in: modelContainer.mainContext)
            }
        } catch {
            // A persistent store failure is not recoverable by a view. Keeping the
            // message here avoids exposing implementation details in the UI.
            fatalError("Не удалось открыть локальное хранилище Foodie Local: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
#if os(macOS)
            RootView()
#else
            RootView()
#endif
        }
#if os(macOS)
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: MobileMacLayout.windowWidth, height: MobileMacLayout.windowHeight)
        .windowResizability(.contentSize)
#endif
        .modelContainer(modelContainer)
    }

    private static func ensureDefaultGoals(in context: ModelContext) {
        do {
            let request = FetchDescriptor<DailyGoals>()
            if try context.fetch(request).isEmpty {
                context.insert(DailyGoals())
                try context.save()
            }
        } catch {
            // The first save is best-effort; the settings screen can retry later.
        }
    }

    private static func ensureSampleMeals(in context: ModelContext) {
        do {
            let calendar = Calendar.current
            let today = Date.now
            let startOfToday = calendar.startOfDay(for: today)
            let endOfToday = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? today

            let request = FetchDescriptor<MealEntry>(
                predicate: #Predicate<MealEntry> { entry in
                    entry.consumedAt >= startOfToday && entry.consumedAt < endOfToday
                }
            )
            let todayEntries = try context.fetch(request)
            if todayEntries.isEmpty {
                let meal1 = MealEntry(
                    consumedAt: calendar.date(bySettingHour: 9, minute: 0, second: 0, of: today) ?? today,
                    name: "Омлет с овощами",
                    mealType: .breakfast,
                    calories: 420,
                    protein: 28,
                    fat: 25,
                    carbs: 18,
                    estimatedWeight: 280,
                    source: .manual,
                    components: [
                        FoodComponent(name: "Омлет с овощами", estimatedGrams: 280, calories: 420, protein: 28, fat: 25, carbs: 18)
                    ]
                )
                let meal2 = MealEntry(
                    consumedAt: calendar.date(bySettingHour: 13, minute: 30, second: 0, of: today) ?? today,
                    name: "Курица с рисом",
                    mealType: .lunch,
                    calories: 670,
                    protein: 48,
                    fat: 20,
                    carbs: 72,
                    estimatedWeight: 420,
                    source: .manual,
                    components: [
                        FoodComponent(name: "Курица с рисом", estimatedGrams: 420, calories: 670, protein: 48, fat: 20, carbs: 72)
                    ]
                )
                let meal3 = MealEntry(
                    consumedAt: calendar.date(bySettingHour: 19, minute: 0, second: 0, of: today) ?? today,
                    name: "Лосось с овощным салатом и картофелем",
                    mealType: .dinner,
                    calories: 510,
                    protein: 38,
                    fat: 32,
                    carbs: 16,
                    estimatedWeight: 350,
                    source: .manual,
                    components: [
                        FoodComponent(name: "Лосось с овощным салатом и картофелем", estimatedGrams: 350, calories: 510, protein: 38, fat: 32, carbs: 16)
                    ]
                )
                context.insert(meal1)
                context.insert(meal2)
                context.insert(meal3)
                try context.save()
            }
        } catch {
            // Seeding is best-effort.
        }
    }

#if os(macOS)
    private static func installApplicationIcon() {
        guard
            let iconURL = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
            let icon = NSImage(contentsOf: iconURL)
        else { return }

        NSApplication.shared.applicationIconImage = icon
    }
#endif
}
