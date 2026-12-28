import Foundation
import SwiftUI

struct RexApp: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let description: String?
    let version: String?
    let ownerName: String?
    let signingMode: String?
    let iconUrl: String?
    let updatedAt: String?

    var displayVersion: String { version ?? "1.0" }
    var displayOwner: String { ownerName ?? "Rex Sign" }
    var displayDescription: String { (description ?? "").isEmpty ? "No description provided." : (description ?? "") }
}

struct RexUser: Codable {
    let id: String?
    let email: String?
    let displayName: String?
    let photoUrl: String?
    let emailVerified: Bool?
    let canSign: Bool?
}

struct AppListResponse: Codable { let apps: [RexApp] }
struct MeResponse: Codable { let user: RexUser? }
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

final class SessionStore: ObservableObject {
    @AppStorage("rex_email") var savedEmail: String = ""
    @Published var user: RexUser? = nil
    @Published var isSignedIn: Bool = false

    func signInDemo(email: String) {
        savedEmail = email
        user = RexUser(id: "local", email: email, displayName: email.components(separatedBy: "@").first?.capitalized, photoUrl: nil, emailVerified: true, canSign: true)
        isSignedIn = true
    }

    func signOut() {
        user = nil
        isSignedIn = false
        savedEmail = ""
    }
}

enum InstalledAppsStore {
    static let key = "rex_installed_app_versions"
    static let notifiedKey = "rex_update_notified_at"

    static func markInstalled(appId: String, version: String) {
        var map = load()
        map[appId] = version
        if let data = try? JSONEncoder().encode(map) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func load() -> [String: String] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let map = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
        return map
    }

    static func shouldNotify(intervalHours: Int) -> Bool {
        let hours = max(1, intervalHours)
        let last = UserDefaults.standard.double(forKey: notifiedKey)
        if last <= 0 { return true }
        return Date().timeIntervalSince1970 - last >= Double(hours) * 3600
    }

    static func markNotified() {
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: notifiedKey)
    }
}

enum API {
    static let base = URL(string: "https://sign.shafay.site")!

    static func getApps() async throws -> [RexApp] {
        let url = base.appendingPathComponent("api/apps")
        let (data, _) = try await URLSession.shared.data(from: url)
        let res = try JSONDecoder().decode(AppListResponse.self, from: data)
        return res.apps
    }

    static func getPublicSettings() async throws -> PublicSettingsResponse {
        let url = base.appendingPathComponent("api/public/settings")
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(PublicSettingsResponse.self, from: data)
    }

    static func createUDIDSession() async throws -> UDIDSessionResponse {
        var req = URLRequest(url: base.appendingPathComponent("api/udid/session"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = "{}".data(using: .utf8)
        let (data, _) = try await URLSession.shared.data(for: req)
        return try JSONDecoder().decode(UDIDSessionResponse.self, from: data)
    }

    static func getUDIDSession(token: String) async throws -> UDIDSessionResponse {
        let url = base.appendingPathComponent("api/udid/session/\(token)")
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(UDIDSessionResponse.self, from: data)
    }

    static func udidProfileURL(token: String) -> URL {
        var comps = URLComponents(url: base.appendingPathComponent("api/udid/profile"), resolvingAgainstBaseURL: false)!
        comps.queryItems = [URLQueryItem(name: "t", value: token)]
        return comps.url!
    }
}
