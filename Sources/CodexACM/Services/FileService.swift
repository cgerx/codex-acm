import Foundation

// MARK: - 文件操作错误

enum FileServiceError: LocalizedError {
    case authFileNotFound
    case parseError(String)
    case copyFailed(String)
    case readFailed(String)
    case deleteFailed(String)

    var errorDescription: String? {
        switch self {
        case .authFileNotFound:
            return "未找到 ~/.codex/auth.json，请先登录 Codex"
        case .parseError(let msg):
            return "解析 auth.json 失败: \(msg)"
        case .copyFailed(let msg):
            return "文件复制失败: \(msg)"
        case .readFailed(let msg):
            return "文件读取失败: \(msg)"
        case .deleteFailed(let msg):
            return "删除失败: \(msg)"
        }
    }
}

// MARK: - 文件服务（actor 保证并发安全）

actor FileService {
    static let shared = FileService()

    private let fm = FileManager.default
    private let home = FileManager.default.homeDirectoryForCurrentUser

    /// ~/.codex/auth.json 路径
    var codexAuthURL: URL {
        home.appendingPathComponent(".codex/auth.json")
    }

    /// ~/.config/codex_acm/ 基目录
    var configBaseURL: URL {
        home.appendingPathComponent(".config/codex_acm")
    }

    // MARK: - 读取操作

    /// 读取 ~/.codex/auth.json
    func readCodexAuth() throws -> AuthData {
        guard fm.fileExists(atPath: codexAuthURL.path) else {
            throw FileServiceError.authFileNotFound
        }
        return try readAuth(at: codexAuthURL)
    }

    /// 读取指定路径的 auth.json
    func readAuth(at url: URL) throws -> AuthData {
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        do {
            return try decoder.decode(AuthData.self, from: data)
        } catch {
            throw FileServiceError.parseError(error.localizedDescription)
        }
    }

    /// 读取指定账号目录下的 auth.json 原始文本
    func readStoredAuthContents(accountId: String) throws -> String {
        let sourceURL = configBaseURL
            .appendingPathComponent(accountId)
            .appendingPathComponent("auth.json")

        guard fm.fileExists(atPath: sourceURL.path) else {
            throw FileServiceError.readFailed("账号 \(accountId) 的 auth.json 不存在")
        }

        do {
            let data = try Data(contentsOf: sourceURL)
            return String(decoding: data, as: UTF8.self)
        } catch {
            throw FileServiceError.readFailed(error.localizedDescription)
        }
    }

    // MARK: - 写入操作

    /// 复制 ~/.codex/auth.json 到账号存储目录
    func copyAuthToStorage(accountId: String) throws {
        let destDir = configBaseURL.appendingPathComponent(accountId)
        try ensureDirectory(at: destDir)
        let destURL = destDir.appendingPathComponent("auth.json")
        try atomicCopy(from: codexAuthURL, to: destURL)
    }

    /// 将账号 auth.json 复制到 ~/.codex/auth.json（启用）
    func activateAccount(accountId: String) throws {
        let sourceURL = configBaseURL
            .appendingPathComponent(accountId)
            .appendingPathComponent("auth.json")

        guard fm.fileExists(atPath: sourceURL.path) else {
            throw FileServiceError.copyFailed("账号 \(accountId) 的 auth.json 不存在")
        }

        // 确保 ~/.codex/ 目录存在
        try ensureDirectory(at: codexAuthURL.deletingLastPathComponent())
        try atomicCopy(from: sourceURL, to: codexAuthURL)
    }

    /// 删除账号存储目录
    func deleteAccountStorage(accountId: String) throws {
        let dir = configBaseURL.appendingPathComponent(accountId)
        guard fm.fileExists(atPath: dir.path) else { return }
        do {
            try fm.removeItem(at: dir)
        } catch {
            throw FileServiceError.deleteFailed(error.localizedDescription)
        }
    }

    // MARK: - AccountStore 持久化

    /// 读取 accounts.json，不存在时返回空 store
    func loadAccountStore() -> AccountStore {
        guard fm.fileExists(atPath: AccountStore.storeURL.path),
              let data = try? Data(contentsOf: AccountStore.storeURL),
              let store = try? JSONDecoder.withDateStrategy().decode(AccountStore.self, from: data)
        else {
            return .empty
        }
        return store
    }

    /// 保存 accounts.json
    func saveAccountStore(_ store: AccountStore) throws {
        try ensureDirectory(at: AccountStore.storeURL.deletingLastPathComponent())
        let encoder = JSONEncoder.withDateStrategy()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(store)
        try data.write(to: AccountStore.storeURL, options: .atomic)
    }

    // MARK: - 工具方法

    /// 确保目录存在
    private func ensureDirectory(at url: URL) throws {
        if !fm.fileExists(atPath: url.path) {
            try fm.createDirectory(at: url, withIntermediateDirectories: true)
        }
    }

    /// 原子复制：写入临时文件后替换目标
    private func atomicCopy(from source: URL, to destination: URL) throws {
        let tempDir = destination.deletingLastPathComponent()
        let tempURL = tempDir.appendingPathComponent(UUID().uuidString + ".tmp")
        do {
            try fm.copyItem(at: source, to: tempURL)
            // replaceItemAt 是原子操作
            if fm.fileExists(atPath: destination.path) {
                _ = try fm.replaceItemAt(destination, withItemAt: tempURL)
            } else {
                try fm.moveItem(at: tempURL, to: destination)
            }
        } catch {
            // 清理临时文件
            try? fm.removeItem(at: tempURL)
            throw FileServiceError.copyFailed(error.localizedDescription)
        }
    }
}

// MARK: - JSON 编解码日期策略

private extension JSONDecoder {
    static func withDateStrategy() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

private extension JSONEncoder {
    static func withDateStrategy() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}
