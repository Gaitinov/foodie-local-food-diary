import SwiftUI

#if os(macOS)
private enum RootTab: Equatable {
    case diary
    case history
    case settings

    var title: String {
        switch self {
        case .diary: AppLocalization.string("Дневник")
        case .history: AppLocalization.string("История")
        case .settings: AppLocalization.string("Настройки")
        }
    }

    var systemImage: String {
        switch self {
        case .diary: "book.closed.fill"
        case .history: "calendar"
        case .settings: "gearshape.fill"
        }
    }
}
#endif

struct RootView: View {
    @StateObject private var dayTransferClipboard = DayMealTransferClipboard()
#if os(macOS)
    @State private var selectedTab: RootTab = .diary
#endif

    var body: some View {
#if os(macOS)
        VStack(spacing: 0) {
            Group {
                switch selectedTab {
                case .diary:
                    TodayView()
                        .environmentObject(dayTransferClipboard)
                case .history:
                    HistoryView()
                        .environmentObject(dayTransferClipboard)
                case .settings:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            MobileTabBar(selection: $selectedTab)
        }
        .frame(width: MobileMacLayout.windowWidth, height: MobileMacLayout.windowHeight)
        .background(Color(nsColor: .windowBackgroundColor))
        .background(
            MobileMacWindowConfigurator(
                contentSize: CGSize(
                    width: MobileMacLayout.windowWidth,
                    height: MobileMacLayout.windowHeight
                )
            )
        )
#else
        TabView {
            TodayView()
                .environmentObject(dayTransferClipboard)
                .tabItem {
                    Label("Дневник", systemImage: "book.closed.fill")
                }

            HistoryView()
                .environmentObject(dayTransferClipboard)
                .tabItem {
                    Label("История", systemImage: "calendar")
                }

            SettingsView()
                .tabItem {
                    Label("Настройки", systemImage: "gearshape.fill")
                }
        }
#endif
    }
}

#if os(macOS)
private struct MobileTabBar: View {
    @Binding var selection: RootTab

    var body: some View {
        HStack(spacing: 0) {
            tabButton(.diary)
            tabButton(.history)
            tabButton(.settings)
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial)
    }

    private func tabButton(_ tab: RootTab) -> some View {
        Button {
            selection = tab
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.systemImage)
                    .font(.body.weight(.semibold))
                Text(tab.title)
                    .font(.caption2)
            }
            .foregroundStyle(selection == tab ? .orange : .secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(selection == tab ? .isSelected : [])
    }
}
#endif

#Preview {
    RootView()
        .modelContainer(PreviewData.container)
}
