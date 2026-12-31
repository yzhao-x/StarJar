import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case habits
    case wishlist

    var id: String { rawValue }

    var title: String {
        switch self {
        case .habits: return "习惯"
        case .wishlist: return "书影单"
        }
    }

    var systemImage: String {
        switch self {
        case .habits: return "square.grid.2x2"
        case .wishlist: return "books.vertical"
        }
    }
}

struct RootView: View {
    @State private var selectedTab: AppTab = .habits

    private var sidebarSelection: Binding<AppTab?> {
        Binding(
            get: { selectedTab },
            set: { newValue in
                if let newValue {
                    selectedTab = newValue
                }
            }
        )
    }

    var body: some View {
        #if os(macOS)
        NavigationSplitView {
            List(AppTab.allCases, selection: sidebarSelection) { tab in
                Label(tab.title, systemImage: tab.systemImage)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationTitle("StarJar")
            .navigationSplitViewColumnWidth(min: 170, ideal: 200, max: 240)
        } detail: {
            switch selectedTab {
            case .habits:
                NavigationStack {
                    HabitListView()
                }
            case .wishlist:
                NavigationStack {
                    WishlistView()
                }
            }
        }
        #else
        TabView(selection: $selectedTab) {
            NavigationStack {
                HabitListView()
            }
            .tabItem {
                Label(AppTab.habits.title, systemImage: AppTab.habits.systemImage)
            }
            .tag(AppTab.habits)

            NavigationStack {
                WishlistView()
            }
            .tabItem {
                Label(AppTab.wishlist.title, systemImage: AppTab.wishlist.systemImage)
            }
            .tag(AppTab.wishlist)
        }
        #endif
    }
}
