import SwiftData
import SwiftUI

#if os(macOS)
import AppKit
#endif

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
            modelContainer = try ModelContainer(for: schema)
            Self.ensureDefaultGoals(in: modelContainer.mainContext)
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
