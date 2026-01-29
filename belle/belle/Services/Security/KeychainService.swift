import Foundation
import Security

protocol KeychainServiceProtocol {
    func store<T: Codable>(_ object: T, forKey key: String) throws
    func retrieve<T: Codable>(_ type: T.Type, forKey key: String) throws -> T?
    func delete(forKey key: String) throws
    func deleteAll() throws
}

class KeychainService: KeychainServiceProtocol {

    private let service = "com.wenjiaqi.belle.keychain"

    init() {}

    func store<T: Codable>(_ object: T, forKey key: String) throws {
        let data = try JSONEncoder().encode(object)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        // Delete any existing item
        SecItemDelete(query as CFDictionary)

        // Add new item
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError.storeError(status)
        }
    }

    func retrieve<T: Codable>(_ type: T.Type, forKey key: String) throws -> T? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: kCFBooleanTrue!,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status != errSecItemNotFound else {
            return nil
        }

        guard status == errSecSuccess else {
            throw KeychainError.retrieveError(status)
        }

        guard let data = result as? Data else {
            throw KeychainError.invalidData
        }

        return try JSONDecoder().decode(type, from: data)
    }

    func delete(forKey key: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]

        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.deleteError(status)
        }
    }

    func deleteAll() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service
        ]

        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.deleteError(status)
        }
    }
}

enum KeychainError: LocalizedError {
    case storeError(OSStatus)
    case retrieveError(OSStatus)
    case deleteError(OSStatus)
    case invalidData

    var errorDescription: String? {
        switch self {
        case .storeError(let status):
            return "Failed to store data in Keychain: \(status)"
        case .retrieveError(let status):
            return "Failed to retrieve data from Keychain: \(status)"
        case .deleteError(let status):
            return "Failed to delete data from Keychain: \(status)"
        case .invalidData:
            return "Invalid data format in Keychain"
        }
    }
}