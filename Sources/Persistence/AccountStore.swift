//
//  AccountStore.swift
//  Lingoria — code sample
//
//  Per-user local snapshot keyed by "provider:userId". Survives sign-out so
//  signing back in restores the user's full progress (XP, badges, level,
//  saved words, etc.) instantly, before the network round-trip to Supabase
//  resolves.
//
//  Pattern this demonstrates:
//    - Multi-provider auth identity (Apple / Email) → single composite key.
//    - JSON snapshot in UserDefaults: cheap, atomic, no extra DB.
//    - Salted SHA-256 for email-account password hashes (no plaintext stored).
//

import Foundation
import CryptoKit

/// One persisted account (Apple / Email) with that user's full app state.
struct StoredAccount: Codable {
    var id: String                // composite: "provider:userId"
    var provider: String          // AuthProvider.rawValue
    var userId: String
    var email: String?
    var displayName: String
    /// SHA256(salted) password hash — only set for `.email` accounts.
    var passwordHash: String?
    var state: PersistedState
    var lastActiveAt: Date
    var createdAt: Date
}

enum AccountStore {
    private static let accountsKey  = "lingoria.accounts.v1"
    private static let activeIdKey  = "lingoria.activeAccountId.v1"

    // MARK: - Identity helper
    static func makeAccountId(provider: AuthProvider, userId: String) -> String {
        "\(provider.rawValue):\(userId)"
    }

    // MARK: - Active account
    static var activeId: String? {
        get { UserDefaults.standard.string(forKey: activeIdKey) }
        set {
            if let v = newValue { UserDefaults.standard.set(v, forKey: activeIdKey) }
            else { UserDefaults.standard.removeObject(forKey: activeIdKey) }
        }
    }

    // MARK: - CRUD
    static func loadAll() -> [StoredAccount] {
        guard let data = UserDefaults.standard.data(forKey: accountsKey) else { return [] }
        return (try? JSONDecoder().decode([StoredAccount].self, from: data)) ?? []
    }

    static func saveAll(_ accounts: [StoredAccount]) {
        guard let data = try? JSONEncoder().encode(accounts) else { return }
        UserDefaults.standard.set(data, forKey: accountsKey)
    }

    static func find(id: String) -> StoredAccount? {
        loadAll().first { $0.id == id }
    }

    static func findEmailAccount(email: String) -> StoredAccount? {
        let needle = email.lowercased()
        return loadAll().first {
            $0.provider == AuthProvider.email.rawValue && $0.email?.lowercased() == needle
        }
    }

    static func upsert(_ account: StoredAccount) {
        var arr = loadAll()
        if let idx = arr.firstIndex(where: { $0.id == account.id }) {
            arr[idx] = account
        } else {
            arr.append(account)
        }
        saveAll(arr)
    }

    static func delete(id: String) {
        var arr = loadAll()
        arr.removeAll { $0.id == id }
        saveAll(arr)
        if activeId == id { activeId = nil }
    }

    // MARK: - Password
    static func hashPassword(_ password: String, email: String) -> String {
        let salted = "lingoria.\(email.lowercased()).\(password)"
        let digest = SHA256.hash(data: Data(salted.utf8))
        return digest.compactMap { String(format: "%02x", $0) }.joined()
    }

    static func passwordsMatch(_ password: String, hash: String, email: String) -> Bool {
        hashPassword(password, email: email) == hash
    }
}
