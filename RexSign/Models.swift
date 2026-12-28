import Foundation
import Combine

struct RexApp: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let description: String?
    let version: String?
    let ownerName: String?
    let signingMode: String?
    let iconUrl: String?
    let updatedAt: String?
    var displayVersion: String { version ?? "—" }
    var displayOwner: String { ownerName ?? "Rex Sign" }
    var displayDescription: String { (description ?? "").isEmpty ? "No description provided." : description! }
}

struct RexUser: Codable {
    let id: String?
    let email: String?
    let displayName: String?
    let photoUrl: String?
    let emailVerified: Bool?
    let canSign: Bool?
}

struct Certificate: Identifiable, Codable, Hashable {
    let id: String
    let name: String?
    let status: String?
    let teamName: String?
    let teamId: String?
    let expiresAt: String?
    let certificateType: String?
}

struct SigningJob: Identifiable, Codable, Hashable {
    let id: String
    let status: String
    let progress: Int?
    let message: String?
    let installURL: String?
}

enum SignState {
    case idle
    case signing
    case success(SigningJob)
    case failed(String)
}

struct AppListResponse: Codable { let apps: [RexApp] }
struct AccountResponse: Codable {
    let user: RexUser?
    let certificates: [Certificate]?
    let recentJobs: [SigningJob]?
}
struct CertificatesResponse: Codable { let certificates: [Certificate] }
struct SigningJobResponse: Codable { let job: SigningJob }
struct PublicSettingsResponse: Codable { let updateNoticeHours: Int? }

struct UDIDSessionResponse: Codable {
    let token: String
    let status: String
    let device: UDIDDevice?
}
struct UDIDDevice: Codable {
    let udid: String?
    let product: String?
    let version: String?
    let serial: String?
    let deviceName: String?
}
struct APIErrorResponse: Codable {
    let error: String?
    let message: String?
}

final class SessionStore: ObservableObject {
    @Published var user: RexUser?
    @Published var isSignedIn = false
    @Published var isRestoring = true

    func restore() async {
        guard KeychainStore.accessToken != nil else {
            await MainActor.run { self.isRestoring = false }
            return
        }
        do {
            let account = try await APIClient.shared.account()
            await MainActor.run {
                self.user = account.user
                self.isSignedIn = account.user != nil
                self.isRestoring = false
            }
        } catch {
            KeychainStore.clear()
            await MainActor.run {
                self.user = nil
                self.isSignedIn = false
                self.isRestoring = false
            }
        }
    }

    @MainActor func setSignedIn(_ user: RexUser) {
        self.user = user
        self.isSignedIn = true
    }

    @MainActor func signOut() {
        KeychainStore.clear()
        user = nil
        isSignedIn = false
    }
}

enum InstalledAppsStore {
    private static let key = "rex_installed_app_versions"
    static func markInstalled(appId: String, version: String) {
        var map = load()
        map[appId] = version
        if let data = try? JSONEncoder().encode(map) { UserDefaults.standard.set(data, forKey: key) }
    }
    static func load() -> [String: String] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let map = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
        return map
    }
}

enum API {
    static let base = URL(string: "https://sign.shafay.site")!
    static func udidProfileURL(token: String) -> URL {
        var components = URLComponents(url: base.appendingPathComponent("api/udid/profile"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "t", value: token)]
        return components.url!
    }
}
