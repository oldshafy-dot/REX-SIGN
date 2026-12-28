import Foundation

enum APIClientError: LocalizedError {
    case invalidResponse
    case unauthorized
    case server(String)
    case decoding
    case invalidURL

    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "The server returned an invalid response."
        case .unauthorized: return "Your session has expired. Please sign in again."
        case .server(let message): return message
        case .decoding: return "The server response could not be read."
        case .invalidURL: return "The server returned an invalid URL."
        }
    }
}

final class APIClient {
    static let shared = APIClient()
    private let base = API.base
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        config.waitsForConnectivity = true
        session = URLSession(configuration: config)
    }

    func apps() async throws -> [RexApp] {
        try await request("/api/apps", method: "GET", body: nil, authenticated: true, decode: AppListResponse.self).apps
    }

    func account() async throws -> AccountResponse {
        try await request("/api/account", method: "GET", body: nil, authenticated: true, decode: AccountResponse.self)
    }

    func certificates() async throws -> [Certificate] {
        try await request("/api/account/certificates", method: "GET", body: nil, authenticated: true, decode: CertificatesResponse.self).certificates
    }

    func createUDIDSession() async throws -> UDIDSessionResponse {
        try await request("/api/udid/session", method: "POST", body: Data("{}".utf8), authenticated: true, decode: UDIDSessionResponse.self)
    }

    func udidSession(token: String) async throws -> UDIDSessionResponse {
        try await request("/api/udid/session/\(token)", method: "GET", body: nil, authenticated: true, decode: UDIDSessionResponse.self)
    }

    func startSigning(appID: String, certificateID: String) async throws -> SigningJob {
        let body = try JSONSerialization.data(withJSONObject: ["appId": appID, "certificateId": certificateID])
        return try await request("/api/sign", method: "POST", body: body, authenticated: true, decode: SigningJobResponse.self).job
    }

    func signingJob(id: String) async throws -> SigningJob {
        try await request("/api/sign/\(id)", method: "GET", body: nil, authenticated: true, decode: SigningJobResponse.self).job
    }

    func uploadCertificate(p12: Data, mobileProvision: Data, password: String, p12Name: String, provisionName: String) async throws -> Certificate {
        let boundary = "Boundary-\(UUID().uuidString)"
        var body = Data()
        func append(_ string: String) { body.append(Data(string.utf8)) }
        func file(_ field: String, _ filename: String, _ mime: String, _ data: Data) {
            append("--\(boundary)\r\n")
            append("Content-Disposition: form-data; name=\"\(field)\"; filename=\"\(filename)\"\r\n")
            append("Content-Type: \(mime)\r\n\r\n")
            body.append(data)
            append("\r\n")
        }
        func field(_ name: String, _ value: String) {
            append("--\(boundary)\r\n")
            append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n")
        }
        file("p12", p12Name, "application/x-pkcs12", p12)
        file("mobileprovision", provisionName, "application/octet-stream", mobileProvision)
        field("password", password)
        append("--\(boundary)--\r\n")

        var req = URLRequest(url: base.appendingPathComponent("api/account/certificates"))
        req.httpMethod = "POST"
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        req.httpBody = body
        addAuth(&req)

        let (data, response) = try await session.data(for: req)
        try validate(response, data: data)
        guard let certificate = try? JSONDecoder().decode(Certificate.self, from: data) else { throw APIClientError.decoding }
        return certificate
    }

    func deleteCertificate(id: String) async throws {
        var req = URLRequest(url: base.appendingPathComponent("api/account/certificates/\(id)"))
        req.httpMethod = "DELETE"
        addAuth(&req)
        let (data, response) = try await session.data(for: req)
        try validate(response, data: data)
    }

    private func request<T: Decodable>(_ path: String, method: String, body: Data?, authenticated: Bool, decode: T.Type) async throws -> T {
        var req = URLRequest(url: base.appendingPathComponent(path))
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if body != nil { req.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        if authenticated { addAuth(&req) }
        req.httpBody = body
        let (data, response) = try await session.data(for: req)
        try validate(response, data: data)
        guard let decoded = try? JSONDecoder().decode(T.self, from: data) else { throw APIClientError.decoding }
        return decoded
    }

    private func addAuth(_ request: inout URLRequest) {
        if let token = KeychainStore.accessToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
    }

    private func validate(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { throw APIClientError.invalidResponse }
        if http.statusCode == 401 || http.statusCode == 403 { throw APIClientError.unauthorized }
        guard (200...299).contains(http.statusCode) else {
            if let payload = try? JSONDecoder().decode(APIErrorResponse.self, from: data),
               let message = payload.message ?? payload.error {
                throw APIClientError.server(message)
            }
            throw APIClientError.server("Server returned HTTP \(http.statusCode).")
        }
    }
}
