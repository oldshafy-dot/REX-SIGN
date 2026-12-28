import SwiftUI

struct AppDetailView: View {
    let app: RexApp
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(LinearGradient(colors: [Color.purple.opacity(0.8), Color.blue.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        Text(String(app.name.prefix(1)).uppercased())
                            .font(.largeTitle.bold())
                            .foregroundStyle(.white)
                    }
                    .frame(width: 82, height: 82)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(app.name).font(.title2.bold())
                        Text("Version \(app.displayVersion)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("by \(app.displayOwner)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .glassCard()

                Button {
                    InstalledAppsStore.markInstalled(appId: app.id, version: app.displayVersion)
                    if let url = URL(string: "https://sign.shafay.site/app/\(app.id)") {
                        openURL(url)
                    }
                } label: {
                    Label("Install & Sign", systemImage: "arrow.down.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                VStack(alignment: .leading, spacing: 10) {
                    Text("About this app")
                        .font(.headline)
                    Text(app.displayDescription)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("How signing works")
                        .font(.headline)
                    Label("Sign in and choose your certificate on the website.", systemImage: "person.badge.key")
                    Label("Rex Sign creates the signed install link.", systemImage: "link")
                    Label("Install on your iPhone from Safari.", systemImage: "iphone")
                    Label("When a new version is available, Rex Sign will show you an update notice.", systemImage: "bell.badge")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()

                VStack(alignment: .leading, spacing: 6) {
                    Text("Developer")
                        .font(.headline)
                    Text("Mohammad Shafay")
                        .font(.subheadline.weight(.semibold))
                    Text("Developer of Rex Sign")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()
            }
            .padding(20)
        }
        .navigationTitle(app.name)
        .navigationBarTitleDisplayMode(.inline)
        .rexBackground()
    }
}
