import SwiftUI
import AppKit

@Observable @MainActor
final class AccountListViewModel {
    var accounts: [Account] = []
    var quotaStates: [String: AccountQuotaState] = [:]
    var refreshingAccountIds: Set<String> = []
    var isLoading = false
    var isRefreshingQuotas = false
    var errorMessage: String?
    var showError = false
    var showAddSheet = false
    var addPreview: AddAccountPreview?
    var showDeleteConfirm = false
    var accountToDelete: Account?

    private let manager: AccountManager
    private let quotaRefreshCache: QuotaRefreshCache

    init(
        manager: AccountManager = AccountManager(),
        quotaRefreshCache: QuotaRefreshCache = .shared
    ) {
        self.manager = manager
        self.quotaRefreshCache = quotaRefreshCache
    }

    // MARK: - 加载

    func loadAccounts(refreshQuota: Bool = false) async {
        isLoading = true
        let loadedAccounts = await manager.loadAccounts()
        accounts = loadedAccounts
        syncQuotaStates(with: loadedAccounts)
        isLoading = false

        if refreshQuota {
            await refreshQuotas()
        }
    }

    func handlePanelOpened() async {
        await loadAccounts()
        await restoreCachedQuotaStates()

        if await quotaRefreshCache.shouldAutoRefresh(for: accounts.map(\.id)) {
            await refreshQuotas()
        }
    }

    func refreshQuotas() async {
        guard !isRefreshingQuotas && refreshingAccountIds.isEmpty else { return }

        let currentAccounts = accounts
        guard !currentAccounts.isEmpty else {
            quotaStates = [:]
            return
        }

        isRefreshingQuotas = true
        let currentAccountIds = Set(currentAccounts.map(\.id))
        refreshingAccountIds.formUnion(currentAccountIds)
        for account in currentAccounts {
            quotaStates[account.id] = .loading
        }

        let states = await manager.fetchQuotaStates(for: currentAccounts)
        let validAccountIds = Set(accounts.map(\.id))

        for (accountId, state) in states where validAccountIds.contains(accountId) {
            quotaStates[accountId] = state
        }

        syncQuotaStates(with: accounts)
        await quotaRefreshCache.store(states: states.filter { validAccountIds.contains($0.key) })
        refreshingAccountIds.subtract(currentAccountIds)
        isRefreshingQuotas = false
    }

    func quotaState(for account: Account) -> AccountQuotaState {
        quotaStates[account.id] ?? .idle
    }

    func isRefreshingQuota(for account: Account) -> Bool {
        refreshingAccountIds.contains(account.id)
    }

    // MARK: - 添加

    func addAccount() async {
        do {
            addPreview = try await manager.previewAddAccount()
            showAddSheet = true
        } catch {
            showErrorMessage(error.localizedDescription)
        }
    }

    func confirmAdd(name: String) async {
        guard let preview = addPreview else { return }
        do {
            try await manager.confirmAddAccount(preview: preview, name: name)
            await loadAccounts(refreshQuota: true)
            notifyAccountsChanged()
        } catch {
            showErrorMessage(error.localizedDescription)
        }
        addPreview = nil
    }

    // MARK: - 启用

    func activate(_ account: Account) async {
        do {
            try await manager.activateAccount(account.id)
            await loadAccounts()
            notifyAccountsChanged()
        } catch {
            showErrorMessage(error.localizedDescription)
        }
    }

    func copyAuthJSON(for account: Account) async {
        do {
            let authContents = try await manager.storedAuthContents(for: account)
            let pasteboard = NSPasteboard.general
            pasteboard.clearContents()

            guard pasteboard.setString(authContents, forType: .string) else {
                showErrorMessage("复制 auth.json 到剪贴板失败")
                return
            }
        } catch {
            showErrorMessage(error.localizedDescription)
        }
    }

    func refreshQuota(for account: Account) async {
        guard !isRefreshingQuotas, !refreshingAccountIds.contains(account.id) else {
            return
        }

        refreshingAccountIds.insert(account.id)
        quotaStates[account.id] = .loading

        let state = await manager.fetchQuotaState(for: account)
        let accountStillExists = accounts.contains { $0.id == account.id }

        if accountStillExists {
            quotaStates[account.id] = state
            await quotaRefreshCache.merge(states: [account.id: state])
        }

        refreshingAccountIds.remove(account.id)
        syncQuotaStates(with: accounts)
    }

    // MARK: - 删除

    func requestDelete(_ account: Account) {
        accountToDelete = account
        showDeleteConfirm = true
    }

    func confirmDelete() async {
        guard let account = accountToDelete else { return }
        do {
            try await manager.deleteAccount(account.id)
            withAnimation(.easeInOut(duration: 0.25)) {
                accounts.removeAll { $0.id == account.id }
            }
            quotaStates.removeValue(forKey: account.id)
            notifyAccountsChanged()
        } catch {
            showErrorMessage(error.localizedDescription)
        }
        accountToDelete = nil
    }

    // MARK: - 通知

    private func notifyAccountsChanged() {
        NotificationCenter.default.post(name: .accountsDidChange, object: nil)
    }

    private func syncQuotaStates(with accounts: [Account]) {
        let validAccountIds = Set(accounts.map(\.id))
        quotaStates = quotaStates.filter { validAccountIds.contains($0.key) }

        for account in accounts where quotaStates[account.id] == nil {
            quotaStates[account.id] = .idle
        }
    }

    private func restoreCachedQuotaStates() async {
        let cachedStates = await quotaRefreshCache.cachedStates(for: accounts.map(\.id))
        guard !cachedStates.isEmpty else { return }

        for (accountId, state) in cachedStates {
            quotaStates[accountId] = state
        }

        syncQuotaStates(with: accounts)
    }

    // MARK: - 错误处理

    private func showErrorMessage(_ message: String) {
        errorMessage = message
        showError = true
    }
}
