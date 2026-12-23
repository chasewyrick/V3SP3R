import SwiftUI

@main
@MainActor
struct VesperApp: App {
    @StateObject private var app = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .environmentObject(app.flipper)
        }
    }
}
