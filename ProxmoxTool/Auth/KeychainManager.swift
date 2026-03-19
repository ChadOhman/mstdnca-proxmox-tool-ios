import Foundation
import Security

enum KeychainKey: String {
    case accessToken  = "com.mstdn.ca.proxmoxtool.access_token"
    case refreshToken = "com.mstdn.ca.proxmoxtool.refresh_token"
    case serverURL    = "com.mstdn.ca.proxmoxtool.server_url"
}

// MARK: - User Preferences (stored in UserDefaults)
enum UserDefaultsKey: String {
    case allowInvalidSSL = "com.mstdn.ca.proxmoxtool.allow_invalid_ssl"
}

final class KeychainManager {
    static let shared = KeychainManager()
    private init() {}

    func save(key: KeychainKey, value: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String:            kSecClassGenericPassword,
            kSecAttrAccount as String:      key.rawValue,
            kSecValueData as String:        data,
            kSecAttrAccessible as String:   kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    func read(key: KeychainKey) -> String? {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key.rawValue,
            kSecReturnData as String:  true,
            kSecMatchLimit as String:  kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func delete(key: KeychainKey) {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key.rawValue
        ]
        SecItemDelete(query as CFDictionary)
    }

    func deleteAll() {
        KeychainKey.allCases.forEach { delete(key: $0) }
    }
}

extension KeychainKey: CaseIterable {}

// MARK: - UserDefaults Extension

extension UserDefaults {
    func set(_ value: Bool, for key: UserDefaultsKey) {
        set(value, forKey: key.rawValue)
    }
    
    func bool(for key: UserDefaultsKey) -> Bool {
        return bool(forKey: key.rawValue)
    }
}
