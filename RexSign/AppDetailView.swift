import SwiftUI

struct AppDetailView: View {
    let app: RexApp
    @State private var certificates: [Certificate] = []
    @State private var selectedCertificate: Certificate?
    @State private var loadingCertificates = true
    @State private var state: SignState = .idle
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 16) {
                    AsyncImage(url: URL(string: app.iconUrl ?? "")) { phase in
                        switch phase {
                        case .success(let image): image.resizable().scaledToFill()
                        default: Image(systemName: "app.fill").font(.largeTitle).frame(maxWidth: .infinity, maxHeight: .infinity).background(.thinMaterial)
                        }
                    }
                    .frame(width: 86, height: 86)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    VStack(alignment: .leading, spacing: 5) {
                        Text(app.name).font(.title2.bold())
                        Text("Version \(app.displayVersion)").foregroundStyle(.secondary)
                        Text("by \(app.displayOwner)").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .glassCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Certificate").font(.headline)
                    if loadingCertificates {
                        ProgressView()
                    } else if certificates.isEmpty {
                        Label("No certificates available. Add one in Account.", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("Certificate", selection: $selectedCertificate) {
                            Text("Select certificate").tag(Optional<Certificate>.none)
                            ForEach(certificates) { cert in
                                Text(cert.name ?? cert.teamName ?? cert.id).tag(Optional(cert))
                            }
                        }
                        .pickerStyle(.menu)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()

                switch state {
                case .idle:
                    Button { Task { await sign() } } label: {
                        Label("Sign & Install", systemImage: "signature")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(selectedCertificate == nil || loadingCertificates)

                case .signing:
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Signing…").font(.headline)
                        Text("Rex Sign is processing the signing job.").foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .glassCard()

                case .success(let job):
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 52)).foregroundStyle(.green)
                        Text("Signing complete").font(.headline)
                        if let message = job.message { Text(message).font(.subheadline).foregroundStyle(.secondary) }
                        if let urlString = job.installURL, let url = URL(string: urlString) {
                            Button { openURL(url) } label: {
                                Label("Install", systemImage: "arrow.down.circle.fill").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .glassCard()

                case .failed(let message):
                    VStack(spacing: 10) {
                        Image(systemName: "xmark.circle.fill").font(.title).foregroundStyle(.red)
                        Text(message).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        Button("Try Again") { state = .idle }
                            .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity)
                    .glassCard()
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("About").font(.headline)
                    Text(app.displayDescription).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()
            }
            .padding(20)
        }
        .navigationTitle(app.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadCertificates() }
        .rexBackground()
    }

    private func loadCertificates() async {
        loadingCertificates = true
        defer { loadingCertificates = false }
        do {
            certificates = try await APIClient.shared.certificates()
            selectedCertificate = certificates.first
        } catch { }
    }

    private func sign() async {
        guard let certificate = selectedCertificate else { return }
        state = .signing
        do {
            var job = try await APIClient.shared.startSigning(appID: app.id, certificateID: certificate.id)
            for _ in 0..<120 {
                if ["completed", "success", "succeeded", "failed", "error"].contains(job.status.lowercased()) { break }
                try? await Task.sleep(for: .seconds(2))
                job = try await APIClient.shared.signingJob(id: job.id)
            }
            if let url = job.installURL, !url.isEmpty, ["completed", "success", "succeeded"].contains(job.status.lowercased()) {
                InstalledAppsStore.markInstalled(appId: app.id, version: app.displayVersion)
                state = .success(job)
            } else {
                state = .failed(job.message ?? "Signing did not complete successfully.")
            }
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}
