import SwiftUI
import UniformTypeIdentifiers

struct AccountView: View {
    @EnvironmentObject var session: SessionStore
    @State private var account: AccountResponse?
    @State private var certificates: [Certificate] = []
    @State private var loading = true
    @State private var error: String?
    @State private var showP12Importer = false
    @State private var showProvisionImporter = false
    @State private var showPasswordSheet = false
    @State private var p12Data: Data?
    @State private var p12Name = "certificate.p12"
    @State private var provisionData: Data?
    @State private var provisionName = "profile.mobileprovision"
    @State private var password = ""
    @State private var importing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let user = account?.user ?? session.user {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(user.displayName ?? "Rex User").font(.title2.bold())
                        Text(user.email ?? "").foregroundStyle(.secondary)
                        Label(user.emailVerified == true ? "Email verified" : "Email not verified",
                              systemImage: user.emailVerified == true ? "checkmark.seal.fill" : "exclamationmark.triangle")
                            .foregroundStyle(user.emailVerified == true ? .green : .orange)
                        if let canSign = user.canSign {
                            Label(canSign ? "Signing enabled" : "Signing unavailable", systemImage: "signature")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard()
                }

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Certificates").font(.headline)
                        Spacer()
                        Button { showP12Importer = true } label: { Image(systemName: "plus.circle.fill") }
                    }

                    if loading {
                        ProgressView()
                    } else if certificates.isEmpty {
                        Text("No certificates found.").foregroundStyle(.secondary)
                    } else {
                        ForEach(certificates) { cert in
                            HStack(spacing: 12) {
                                Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(cert.name ?? cert.teamName ?? cert.id).font(.subheadline.weight(.semibold))
                                    Text(cert.status ?? "Unknown status").font(.caption).foregroundStyle(.secondary)
                                    if let expiry = cert.expiresAt { Text("Expires \(expiry)").font(.caption2).foregroundStyle(.secondary) }
                                }
                                Spacer()
                                Button(role: .destructive) { Task { await delete(cert) } } label: {
                                    Image(systemName: "trash")
                                }
                            }
                            .padding(.vertical, 5)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()

                if importing {
                    ProgressView("Uploading certificate…").frame(maxWidth: .infinity).glassCard()
                }

                if let error {
                    Text(error).font(.footnote).foregroundStyle(.red).glassCard()
                }

                Button(role: .destructive) { session.signOut() } label: {
                    Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(20)
        }
        .navigationTitle("Account")
        .task { await load() }
        .refreshable { await load() }
        .rexBackground()
        .fileImporter(isPresented: $showP12Importer, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
            guard case .success(let urls) = result, let url = urls.first else { return }
            Task { await selectP12(url) }
        }
        .fileImporter(isPresented: $showProvisionImporter, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
            guard case .success(let urls) = result, let url = urls.first else { return }
            Task { await selectProvision(url) }
        }
        .sheet(isPresented: $showPasswordSheet) {
            NavigationStack {
                Form {
                    Section("Certificate password") {
                        SecureField("Password", text: $password)
                    }
                    Section {
                        Button("Choose Mobile Provision") {
                            showPasswordSheet = false
                            showProvisionImporter = true
                        }
                        .disabled(p12Data == nil)
                    }
                }
                .navigationTitle("Import Certificate")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { showPasswordSheet = false; p12Data = nil }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    private func selectP12(_ url: URL) async {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        do {
            p12Data = try Data(contentsOf: url)
            p12Name = url.lastPathComponent
            password = ""
            showPasswordSheet = true
        } catch { self.error = error.localizedDescription }
    }

    private func selectProvision(_ url: URL) async {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        do {
            provisionData = try Data(contentsOf: url)
            provisionName = url.lastPathComponent
            guard let p12Data, let provisionData else { return }
            importing = true
            defer { importing = false }
            _ = try await APIClient.shared.uploadCertificate(
                p12: p12Data,
                mobileProvision: provisionData,
                password: password,
                p12Name: p12Name,
                provisionName: provisionName
            )
            self.p12Data = nil
            self.provisionData = nil
            self.password = ""
            await load()
        } catch { self.error = error.localizedDescription }
    }

    private func load() async {
        loading = true
        do {
            account = try await APIClient.shared.account()
            certificates = try await APIClient.shared.certificates()
            error = nil
        } catch { self.error = error.localizedDescription }
        loading = false
    }

    private func delete(_ certificate: Certificate) async {
        do {
            try await APIClient.shared.deleteCertificate(id: certificate.id)
            certificates.removeAll { $0.id == certificate.id }
        } catch { self.error = error.localizedDescription }
    }
}
