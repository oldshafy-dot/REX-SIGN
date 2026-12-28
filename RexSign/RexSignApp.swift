import SwiftUI

@main
struct RexSignApp: App {
    @StateObject private var session = SessionStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(session)
                .tint(Color(red: 0.45, green: 0.56, blue: 1.0))
        }
    }
}
