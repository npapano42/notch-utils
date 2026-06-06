import Foundation
import Security

/// Reads Claude Code OAuth credentials from the macOS Keychain without requiring a login.
enum KeychainReader {

    struct ClaudeCredentials: Decodable {
        let accessToken: String?
        let refreshToken: String?
        let expiresAt: Date?

        enum CodingKeys: String, CodingKey {
            case accessToken = "access_token"
            case refreshToken = "refresh_token"
            case expiresAt = "expires_at"
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            accessToken = try container.decodeIfPresent(String.self, forKey: .accessToken)
            refreshToken = try container.decodeIfPresent(String.self, forKey: .refreshToken)
            if let ts = try container.decodeIfPresent(Double.self, forKey: .expiresAt) {
                expiresAt = Date(timeIntervalSince1970: ts)
            } else {
                expiresAt = nil
            }
        }
    }

    /// Reads the Claude Code credentials stored by the Claude CLI.
    /// Claude Code stores credentials under the service name "Claude Code-credentials".
    static func claudeCredentials() -> ClaudeCredentials? {
        let service = "Claude Code-credentials"
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }

        return try? JSONDecoder().decode(ClaudeCredentials.self, from: data)
    }

    /// Returns the access token if present and not expired.
    static func claudeAccessToken() -> String? {
        guard let creds = claudeCredentials(),
              let token = creds.accessToken else { return nil }
        if let expires = creds.expiresAt, expires < Date() { return nil }
        return token
    }
}
