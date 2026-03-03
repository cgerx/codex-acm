import Foundation

struct Account: Identifiable, Codable, Sendable, Hashable {
    let id: String        // account_id (UUID 格式)
    var name: String      // 用户自定义名称，默认取 email 或 account_id 前8位
    let createdAt: Date   // 首次添加时间
    var isActive: Bool    // 是否为当前启用账号

    /// 账号存储目录路径
    var storagePath: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/codex_acm/\(id)")
    }

    /// 账号 auth.json 路径
    var authFilePath: URL {
        storagePath.appendingPathComponent("auth.json")
    }
}
