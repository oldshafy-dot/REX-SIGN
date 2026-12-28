import SwiftUI

struct HomeView: View {
    @State private var apps: [RexApp] = []
    @State private var loading = true
    @State private var error: String? = nil
    @State private var query = ""
    @State private var updateNotices: [RexApp] = []

    var filtered: [RexApp] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return apps }
        return apps.filter { $0.name.lowercased().contains(q) || ($0.description ?? "").lowercased().contains(q) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                if !updateNotices.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("App updates available", systemImage: "bell.badge.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                        ForEach(updateNotices) { app in
                            NavigationLink(value: app) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(app.name).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                                        Text("Update available (v\(app.displayVersion)). Tap to update.")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text("Update")
                                        .font(.caption.weight(.bold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color.blue.opacity(0.35), in: Capsule())
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard()
                }

                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search apps...", text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                .padding(14)
                .glassCard(cornerRadius: 16)

                if loading {
                    ProgressView("Loading apps...")
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 20)
                } else if let error {
                    VStack(spacing: 10) {
                        Text(error).foregroundStyle(.secondary)
                        Button("Try again") { Task { await load() } }
                            .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity)
                    .glassCard()
                } else if filtered.isEmpty {
                    Text("No apps found.")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .glassCard()
                } else {
                    LazyVStack(spacing: 14) {
                        ForEach(filtered) { app in
                            NavigationLink(value: app) {
                                AppRow(app: app)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)
        }
        .navigationDestination(for: RexApp.self) { app in
            AppDetailView(app: app)
        }
        .navigationTitle("Rex Sign")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Image(systemName: "apple.logo")
                    .foregroundStyle(.white)
                    .padding(8)
                    .background(.ultraThinMaterial, in: Circle())
            }
        }
        .task { await load() }
        .refreshable { await load() }
        .rexBackground()
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Sign Rex IPA")
                .font(.system(size: 34, weight: .bold))
            Text("Install it on your iPhone.")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("Choose an app, sign in on the website, and install. Admin and Owner portal are managed on the website.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }

    private func load() async {
        loading = true
        error = nil
        do {
            apps = try await API.getApps()
            await checkUpdates()
        } catch {
            self.error = "Could not load apps. Please check your connection."
        }
        loading = false
    }

    private func checkUpdates() async {
        let installed = InstalledAppsStore.load()
        guard !installed.isEmpty else { updateNotices = []; return }
        let interval = (try? await API.getPublicSettings().updateNoticeHours) ?? 1
        guard InstalledAppsStore.shouldNotify(intervalHours: interval) else { return }

        let pending = apps.filter { app in
            guard let installedVersion = installed[app.id] else { return false }
            return installedVersion != app.displayVersion
        }
        updateNotices = pending
        if !pending.isEmpty {
            InstalledAppsStore.markNotified()
        }
    }
}

struct AppRow: View {
    let app: RexApp
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(LinearGradient(colors: [Color.purple.opacity(0.7), Color.blue.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing))
                Text(String(app.name.prefix(1)).uppercased())
                    .font(.title2.bold())
                    .foregroundStyle(.white)
            }
            .frame(width: 58, height: 58)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(app.name)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Text("v\(app.displayVersion)")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.white.opacity(0.12), in: Capsule())
                }
                Text(app.displayDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Text("by \(app.displayOwner)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .glassCard()
    }
}
