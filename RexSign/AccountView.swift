import SwiftUI

struct AccountView: View {
    @EnvironmentObject var session: SessionStore
    @State private var showLogin = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Account")
                    .font(.system(size: 30, weight: .bold))

                if session.isSignedIn, let user = session.user {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            Circle()
                                .fill(LinearGradient(colors: [.purple, .blue], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 52, height: 52)
                                .overlay(Text(String((user.displayName ?? user.email ?? "R").prefix(1)).uppercased()).font(.headline))
                            VStack(alignment: .leading) {
                                Text(user.displayName ?? "Rex User").font(.headline)
                                Text(user.email ?? "").font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        if user.emailVerified == true {
                            Label("Verified", systemImage: "checkmark.seal.fill")
                                .foregroundStyle(.green)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard()

                    Button {
                        if let url = URL(string: "https://sign.shafay.site/account") { openURL(url) }
                    } label: {
                        Label("Manage Certificates on Website", systemImage: "person.badge.key")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Sign Out", role: .destructive) {
                        session.signOut()
                    }
                    .buttonStyle(.bordered)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Sign in to use Rex Sign")
                            .font(.headline)
                        Text("Manage your account and certificates. Admin and Owner portal stay on the website.")
                            .foregroundStyle(.secondary)
                        Button {
                            showLogin = true
                        } label: {
                            Label("Sign In", systemImage: "person.crop.circle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)

                        Button {
                            if let url = URL(string: "https://sign.shafay.site/login") { openURL(url) }
                        } label: {
                            Label("Open Website Login", systemImage: "safari")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard()
                }
            }
            .padding(20)
        }
        .navigationTitle("Account")
        .rexBackground()
        .sheet(isPresented: $showLogin) {
            LoginView()
                .environmentObject(session)
        }
    }
}
