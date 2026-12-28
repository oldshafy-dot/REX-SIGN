import Foundation
import AuthenticationServices
import UIKit

@MainActor
final class AuthService: NSObject, ObservableObject {
    static let shared = AuthService()
    @Published var isBusy = false
    @Published var errorMessage: String?

    static let supabaseURL = URL(string: "https://YOUR_SUPABASE_PROJECT.supabase.co")!
    static let supabasePublishableKey = "YOUR_SUPABASE_PUBLISHABLE_KEY"
    private let callbackScheme = "rexsign"

    func signInWithGoogle() async -> RexUser? {
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        do {
            let redirect = "\(callbackScheme)://auth/callback"
            var components = URLComponents(url: Self.supabaseURL.appendingPathComponent("auth/v1/authorize"), resolvingAgainstBaseURL: false)!
            components.queryItems = [
                URLQueryItem(name: "provider", value: "google"),
                URLQueryItem(name: "redirect_to", value: redirect),
                URLQueryItem(name: "apikey", value: Self.supabasePublishableKey)
            ]
            guard let url = components.url else { throw APIClientError.invalidURL }
            let callback = try await OAuthSession(url: url, callbackScheme: callbackScheme).start()
            let items = URLComponents(string: "https://callback.invalid/?\(callback.fragment ?? "")")?.queryItems ?? []
            guard let access = items.first(where: { $0.name == "access_token" })?.value else { throw APIClientError.unauthorized }
            KeychainStore.save(accessToken: access, refreshToken: items.first(where: { $0.name == "refresh_token" })?.value)
            let account = try await APIClient.shared.account()
            guard let user = account.user else { throw APIClientError.unauthorized }
            return user
        } catch {
            KeychainStore.clear()
            errorMessage = error.localizedDescription
            return nil
        }
    }
}

private final class OAuthSession: NSObject, ASWebAuthenticationPresentationContextProviding {
    private let url: URL
    private let callbackScheme: String
    private var session: ASWebAuthenticationSession?

    init(url: URL, callbackScheme: String) { self.url = url; self.callbackScheme = callbackScheme }

    func start() async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            let auth = ASWebAuthenticationSession(url: url, callbackURLScheme: callbackScheme) { url, error in
                if let error { continuation.resume(throwing: error); return }
                guard let url else { continuation.resume(throwing: APIClientError.unauthorized); return }
                continuation.resume(returning: url)
            }
            auth.presentationContextProvider = self
            auth.prefersEphemeralWebBrowserSession = false
            self.session = auth
            guard auth.start() else { continuation.resume(throwing: APIClientError.unauthorized); return }
        }
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: { $0.isKeyWindow }) ?? ASPresentationAnchor()
    }
}
