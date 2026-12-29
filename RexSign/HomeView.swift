import SwiftUI

struct HomeView: View {
    @State private var apps: [RexApp] = []
    @State private var loading = true
    @State private var error: String?
    @State private var query = ""

    var filtered: [RexApp] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return apps }
        return apps.filter {
            $0.name.lowercased().contains(q) ||
            ($0.description ?? "").lowercased().contains(q) ||
            ($0.ownerName ?? "").lowercased().contains(q)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Apps").font(.system(size: 34, weight: .bold, design: .rounded))
                        Text("Choose an app to sign and install.")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }

                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search apps", text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                .padding(.horizontal, 14)
                .frame(height: 46)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 15, style: .continuous))

                if loading {
                    ProgressView().frame(maxWidth: .infinity).padding(40)
                } else if let error {
                    VStack(spacing: 12) {
                        Image(systemName: "wifi.exclamationmark").font(.title2)
                        Text(error).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        Button("Retry") { Task { await load() } }.buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity)
                    .glassCard()
                } else if filtered.isEmpty {
                    ContentUnavailableView("No Apps", systemImage: "square.grid.2x2", description: Text("No apps match your search."))
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(filtered) { app in
                            NavigationLink(value: app) { AppRow(app: app) }.buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)
        }
        .navigationDestination(for: RexApp.self) { AppDetailView(app: $0) }
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
        .rexBackground()
    }

    private func load() async {
        loading = true
        error = nil
        do { apps = try await APIClient.shared.apps() }
        catch APIClientError.unauthorized { error = "Your session expired. Please sign in again." }
        catch { self.error = error.localizedDescription }
        loading = false
    }
}

struct AppRow: View {
    let app: RexApp

    var body: some View {
        HStack(spacing: 14) {
            AsyncImage(url: URL(string: app.iconUrl ?? "")) { phase in
                switch phase {
                case .success(let image): image.resizable().scaledToFill()
                default:
                    ZStack {
                        RoundedRectangle(cornerRadius: 15).fill(.thinMaterial)
                        Image(systemName: "app.fill").foregroundStyle(.secondary)
                    }
                }
            }
            .frame(width: 58, height: 58)
            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(app.name).font(.headline)
                    Spacer()
                    Text("v\(app.displayVersion)").font(.caption).foregroundStyle(.secondary)
                }
                Text(app.displayDescription).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                Text("by \(app.displayOwner)").font(.caption).foregroundStyle(.secondary)
            }
        }
        .glassCard()
    }
}
