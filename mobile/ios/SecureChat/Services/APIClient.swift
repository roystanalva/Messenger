import Foundation

actor APIClient {
    static let shared = APIClient()
    private let baseURL = "https://api.securechat.io/v1"
    private let session = URLSession.shared
    private var token: String?

    func setToken(_ token: String) { self.token = token }

    private func makeRequest(path: String, method: String = "GET", body: Data? = nil) async throws -> Data {
        guard let url = URL(string: "\(baseURL)\(path)") else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = body

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.networkError
        }

        switch httpResponse.statusCode {
        case 200...201: return data
        case 401: throw APIError.unauthorized
        case 403: throw APIError.forbidden
        case 404: throw APIError.notFound
        case 429: throw APIError.rateLimited
        default: throw APIError.serverError(httpResponse.statusCode)
        }
    }

    func requestOTP(phoneHash: String, region: String) async throws -> OTPResponse {
        let body = try JSONEncoder().encode(["phone_hash": phoneHash, "region": region])
        let data = try await makeRequest(path: "/auth/request-otp", method: "POST", body: body)
        return try JSONDecoder().decode(OTPResponse.self, from: data)
    }

    func verifyOTP(otpId: String, otpCode: String, identityKey: String) async throws -> AuthResponse {
        let body: [String: Any] = [
            "otp_id": otpId,
            "otp_code": otpCode,
            "identity_key": identityKey,
            "signed_pre_key": ["key": "", "signature": ""],
            "one_time_pre_keys": []
        ]
        let bodyData = try JSONSerialization.data(withJSONObject: body)
        let data = try await makeRequest(path: "/auth/verify-otp", method: "POST", body: bodyData)
        return try JSONDecoder().decode(AuthResponse.self, from: data)
    }

    func getChats() async throws -> [Chat] {
        let data = try await makeRequest(path: "/chats")
        return try JSONDecoder().decode([Chat].self, from: data)
    }

    func getMessages(chatId: String, limit: Int = 50, before: String? = nil) async throws -> MessagesResponse {
        var path = "/messages/\(chatId)?limit=\(limit)"
        if let before = before { path += "&before=\(before)" }
        let data = try await makeRequest(path: path)
        return try JSONDecoder().decode(MessagesResponse.self, from: data)
    }

    func sendMessage(chatId: String, ciphertext: String, messageType: String) async throws -> SendMessageResponse {
        let body: [String: Any] = [
            "chat_id": chatId,
            "ciphertext": ciphertext,
            "message_type": messageType
        ]
        let bodyData = try JSONSerialization.data(withJSONObject: body)
        let data = try await makeRequest(path: "/messages/send", method: "POST", body: bodyData)
        return try JSONDecoder().decode(SendMessageResponse.self, from: data)
    }

    func acknowledgeMessage(messageId: String, status: String) async throws {
        let body = try JSONEncoder().encode(["message_id": messageId, "status": status])
        let _ = try await makeRequest(path: "/messages/ack", method: "POST", body: body)
    }

    func syncContacts(hashes: [String]) async throws -> ContactSyncResponse {
        let body = try JSONEncoder().encode(["contact_hashes": hashes])
        let data = try await makeRequest(path: "/contacts/sync", method: "POST", body: body)
        return try JSONDecoder().decode(ContactSyncResponse.self, from: data)
    }
}

// MARK: - Response Types

struct OTPResponse: Codable {
    let otpId: String
    let expiresIn: Int
    let retryAfter: Int

    enum CodingKeys: String, CodingKey {
        case otpId = "otp_id"
        case expiresIn = "expires_in"
        case retryAfter = "retry_after"
    }
}

struct AuthResponse: Codable {
    let token: String
    let userId: String
    let refreshToken: String

    enum CodingKeys: String, CodingKey {
        case token
        case userId = "user_id"
        case refreshToken = "refresh_token"
    }
}

struct MessagesResponse: Codable {
    let messages: [Message]
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case messages
        case hasMore = "has_more"
    }
}

struct SendMessageResponse: Codable {
    let messageId: String
    let serverTimestamp: String

    enum CodingKeys: String, CodingKey {
        case messageId = "message_id"
        case serverTimestamp = "server_timestamp"
    }
}

struct ContactSyncResponse: Codable {
    let registeredContacts: [RegisteredContact]

    enum CodingKeys: String, CodingKey {
        case registeredContacts = "registered_contacts"
    }
}

struct RegisteredContact: Codable {
    let userId: String
    let phoneHashPartial: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case phoneHashPartial = "phone_hash_partial"
    }
}

enum APIError: Error, LocalizedError {
    case invalidURL
    case networkError
    case unauthorized
    case forbidden
    case notFound
    case rateLimited
    case serverError(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .networkError: return "Network connection failed"
        case .unauthorized: return "Session expired. Please log in again."
        case .forbidden: return "You don't have permission"
        case .notFound: return "Resource not found"
        case .rateLimited: return "Too many requests. Please wait."
        case .serverError(let code): return "Server error (\(code))"
        }
    }
}
