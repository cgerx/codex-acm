import Foundation

// MARK: - 添加账号预览信息

struct AddAccountPreview: Sendable {
    let accountId: String
    let email: String?
    let alreadyExists: Bool
    let existingAccount: Account?
}

// MARK: - 账号管理器

final class AccountManager: Sendable {
    let fileService: FileService
    let usageService: UsageService

    init(fileService: FileService = .shared, usageService: UsageService? = nil) {
        self.fileService = fileService
        self.usageService = usageService ?? UsageService(fileService: fileService)
    }

    // MARK: - 添加账号

    /// 预览添加：校验 → 解析 → 检查重复
    func previewAddAccount() async throws -> AddAccountPreview {
        let authData = try await fileService.readCodexAuth()
        let accountId = authData.tokens.accountId
        let email = AuthData.extractEmail(from: authData.tokens.idToken)

        let store = await fileService.loadAccountStore()
        let existing = store.accounts.first { $0.id == accountId }

        return AddAccountPreview(
            accountId: accountId,
            email: email,
            alreadyExists: existing != nil,
            existingAccount: existing
        )
    }

    /// 确认添加：复制文件 + 更新元数据
    func confirmAddAccount(preview: AddAccountPreview, name: String) async throws {
        // 复制 auth.json 到存储目录
        try await fileService.copyAuthToStorage(accountId: preview.accountId)

        // 更新 accounts.json
        var store = await fileService.loadAccountStore()

        if let index = store.accounts.firstIndex(where: { $0.id == preview.accountId }) {
            // 更新已有账号
            store.accounts[index].name = name
        } else {
            // 新增账号
            let account = Account(
                id: preview.accountId,
                name: name,
                createdAt: Date(),
                isActive: false
            )
            store.accounts.append(account)
        }

        try await fileService.saveAccountStore(store)
    }

    // MARK: - 启用账号

    /// 启用指定账号：排他设置 isActive + 复制 auth.json
    func activateAccount(_ accountId: String) async throws {
        // 复制 auth.json 到 ~/.codex/
        try await fileService.activateAccount(accountId: accountId)

        // 更新 accounts.json 中的活跃状态
        var store = await fileService.loadAccountStore()
        for i in store.accounts.indices {
            store.accounts[i].isActive = (store.accounts[i].id == accountId)
        }
        try await fileService.saveAccountStore(store)
    }

    // MARK: - 删除账号

    /// 删除指定账号：删除文件 + 更新元数据
    func deleteAccount(_ accountId: String) async throws {
        try await fileService.deleteAccountStorage(accountId: accountId)

        var store = await fileService.loadAccountStore()
        store.accounts.removeAll { $0.id == accountId }
        try await fileService.saveAccountStore(store)
    }

    // MARK: - 加载与检测

    /// 加载所有账号，并以实际 ~/.codex/auth.json 为准确定活跃状态
    func loadAccounts() async -> [Account] {
        var store = await fileService.loadAccountStore()
        let activeId = await detectActiveAccountId()

        // 以实际文件为准同步 isActive
        var needsSave = false
        for i in store.accounts.indices {
            let shouldBeActive = store.accounts[i].id == activeId
            if store.accounts[i].isActive != shouldBeActive {
                store.accounts[i].isActive = shouldBeActive
                needsSave = true
            }
        }

        if needsSave {
            try? await fileService.saveAccountStore(store)
        }

        return store.accounts
    }

    func fetchQuotaStates(for accounts: [Account]) async -> [String: AccountQuotaState] {
        await usageService.fetchQuotaStates(for: accounts)
    }

    func fetchQuotaState(for account: Account) async -> AccountQuotaState {
        do {
            let quota = try await usageService.fetchQuota(for: account)
            return .loaded(quota)
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    func storedAuthContents(for account: Account) async throws -> String {
        try await fileService.readStoredAuthContents(accountId: account.id)
    }

    /// 检测当前 ~/.codex/auth.json 中的 account_id
    private func detectActiveAccountId() async -> String? {
        guard let authData = try? await fileService.readCodexAuth() else {
            return nil
        }
        return authData.tokens.accountId
    }

    /// 同步加载账号列表（用于 MenuBarView 初始渲染，避免异步延迟导致菜单窄）
    static func loadAccountsSync() -> [Account] {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let storeURL = home.appendingPathComponent(".config/codex_acm/accounts.json")
        let codexAuthURL = home.appendingPathComponent(".codex/auth.json")

        // 读取 accounts.json
        guard fm.fileExists(atPath: storeURL.path),
              let data = try? Data(contentsOf: storeURL),
              let decoder = { () -> JSONDecoder in
                  let d = JSONDecoder()
                  d.dateDecodingStrategy = .iso8601
                  return d
              }() as JSONDecoder?,
              var store = try? decoder.decode(AccountStore.self, from: data)
        else { return [] }

        // 读取当前活跃 account_id
        var activeId: String?
        if let authData = try? Data(contentsOf: codexAuthURL),
           let auth = try? JSONDecoder().decode(AuthData.self, from: authData) {
            activeId = auth.tokens.accountId
        }

        for i in store.accounts.indices {
            store.accounts[i].isActive = (store.accounts[i].id == activeId)
        }
        return store.accounts
    }
}
