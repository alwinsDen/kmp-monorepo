//
//  KeychainStore.swift
//  iosApp
//
//  Created by florida on 25/11/26.
//

import Foundation
import Security
import Shared

enum APIKeyStore {

    private static let service = "com.alwinsden.leptosagent.keys"

    // MARK: - Provider-typed accessors

    /// The Keychain account id a provider's key is stored under. These must
    /// match the ids SettingsView saves keys with ("openrouter", "openai",
    /// "claude").
    private static func storageID(for provider: LlmProvider) -> String? {
        switch provider {
        case .openRouter: return "openrouter"
        case .openai: return "openai"
        case .anthropic: return "claude"
        // LlmProvider is a Kotlin enum, so Swift sees it as a class and
        // cannot prove the switch exhaustive; future cases map to nil
        // until a storage id is defined for them.
        default: return nil
        }
    }

    /// Returns the API key stored in the Keychain for a provider,
    /// or nil when none has been saved yet.
    static func key(for provider: LlmProvider) -> String? {
        guard let providerID = storageID(for: provider) else { return nil }
        return key(for: providerID)
    }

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
