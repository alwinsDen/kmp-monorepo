//
//  KeychainStore.swift
//  iosApp
//
//  Created by florida on 25/11/26.
//

import Foundation
import Security

enum APIKeyStore {

    private static let service = "com.alwinsden.leptosagent.keys"

    static func key(for providerID: String) -> String? {
        var query = baseQuery(for: providerID)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    static func setKey(_ key: String, for providerID: String) {
        let data = Data(key.utf8)

        let updateAttributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        let updateStatus = SecItemUpdate(
            baseQuery(for: providerID) as CFDictionary,
            updateAttributes as CFDictionary
        )

        if updateStatus == errSecItemNotFound {
            var addQuery = baseQuery(for: providerID)
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            if addStatus != errSecSuccess {
                print("Failed to add key to keychain, status \(addStatus)")
            }
        } else if updateStatus != errSecSuccess {
            print("Failed to update key in keychain, status \(updateStatus)")
        }
    }

    static func removeKey(for providerID: String) {
        let status = SecItemDelete(baseQuery(for: providerID) as CFDictionary)
        if status != errSecSuccess && status != errSecItemNotFound {
            print("Failed to delete key from keychain, status \(status)")
        }
    }

    private static func baseQuery(for providerID: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: providerID,
        ]
    }
}
