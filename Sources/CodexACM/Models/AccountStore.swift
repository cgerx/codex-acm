import Foundation

struct AccountStore: Codable, Sendable {
    var accounts: [Account]
    var version: Int = 1

    static let storeURL: URL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".config/codex_acm/accounts.json")

    static let empty = AccountStore(accounts: [], version: 1)
}
