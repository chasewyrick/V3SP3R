import SwiftUI

struct RootView: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        TabView(selection: $app.selectedTab) {
            NavigationStack {
                ChatView()
            }
            .tabItem {
                Label("Chat", systemImage: "bubble.left.and.bubble.right.fill")
            }
            .tag(AppTab.chat)

            NavigationStack {
                DeviceView()
            }
            .tabItem {
                Label("Device", systemImage: "dot.radiowaves.left.and.right")
            }
            .tag(AppTab.device)

            NavigationStack {
                GuideView()
            }
            .tabItem {
                Label("Guide", systemImage: "book.fill")
            }
            .tag(AppTab.guide)

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
            .tag(AppTab.settings)
        }
        .tint(VesperTheme.accent)
        .toolbarBackground(VesperTheme.card, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}
