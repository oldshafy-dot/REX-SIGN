import SwiftUI

struct ContentView: View {
    @EnvironmentObject var session: SessionStore
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack { HomeView() }
                .tabItem { Label("Apps", systemImage: "square.grid.2x2") }
                .tag(0)

            NavigationStack { UDIDView() }
                .tabItem { Label("UDID", systemImage: "iphone") }
                .tag(1)

            NavigationStack { AccountView() }
                .tabItem { Label("Account", systemImage: "person.crop.circle") }
                .tag(2)

            NavigationStack { WebsitePortalView() }
                .tabItem { Label("Website", systemImage: "globe") }
                .tag(3)
        }
        .preferredColorScheme(.dark)
    }
}

struct WebsitePortalView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Rex Sign")
                    .font(.system(size: 34, weight: .bold))
                Text("Admin and Owner portal are available on the website.")
                    .foregroundStyle(.secondary)

                Button {
                    if let url = URL(string: "https://sign.shafay.site") { openURL(url) }
                } label: {
                    Label("Open Rex Sign Website", systemImage: "safari")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                VStack(alignment: .leading, spacing: 10) {
                    Label("Apps & signing", systemImage: "checkmark.seal")
                    Label("UDID checker", systemImage: "iphone")
                    Label("Account & certificates", systemImage: "person.badge.key")
                    Label("Admin / Owner portal (website)", systemImage: "lock.shield")
                }
                .font(.subheadline)
                .glassCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Developer")
                        .font(.headline)
                    Text("Mohammad Shafay")
                        .font(.title3.weight(.semibold))
                    Text("Developer of Rex Sign")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()
            }
            .padding(20)
        }
        .navigationTitle("Website")
        .rexBackground()
    }
}

