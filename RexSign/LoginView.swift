import SwiftUI

struct LoginView: View {
    @EnvironmentObject var session: SessionStore
    @StateObject private var auth = AuthService.shared

    var body: some View {
        NavigationStack {
            VStack(spacing: 22) {
                Spacer()
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 64))
                    .symbolRenderingMode(.hierarchical)

                VStack(spacing: 8) {
                    Text("Rex Sign")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                    Text("Sign in with the same Rex Sign account used on the backend.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }

                if let error = auth.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Button {
                    Task {
                        if let user = await auth.signInWithGoogle() {
                            await session.setSignedIn(user)
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "g.circle.fill")
                        Text(auth.isBusy ? "Signing in…" : "Continue with Google")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(auth.isBusy)

                Text("Your session is stored securely in the iOS Keychain. Rex Sign never stores your password.")
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)

                Spacer()
            }
            .padding(24)
            .rexBackground()
            .navigationBarHidden(true)
        }
    }
}
