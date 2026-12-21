import Foundation
import Security
import SleevePriceKit

/// Where the signed-in account is kept between launches.
protocol AccountStorage: Sendable {
    func load() -> DiscogsAccount?
    func save(_ account: DiscogsAccount) throws
    func delete() throws
}

/// Keeps the account in one Keychain item that never leaves this device.
struct KeychainAccountStorage: AccountStorage {
    struct KeychainError: Error {
        let status: OSStatus
    }

    static let service = "com.sleeveprice.discogs"

    var service = Self.service

    private var item: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: "account"
        ]
    }

    func load() -> DiscogsAccount? {
        var query = item
        query[kSecReturnData] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data else {
            return nil
        }
        return try? JSONDecoder().decode(DiscogsAccount.self, from: data)
    }

    func save(_ account: DiscogsAccount) throws {
        try delete()
        var attributes = item
        attributes[kSecValueData] = try JSONEncoder().encode(account)
        // ThisDeviceOnly keeps the token out of iCloud Keychain and out of backups restored to another phone.
        attributes[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }

    func delete() throws {
        let status = SecItemDelete(item as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeychainError(status: status) }
    }
}

