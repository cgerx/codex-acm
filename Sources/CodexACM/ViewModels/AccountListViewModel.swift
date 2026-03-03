import SwiftUI

@Observable @MainActor
final class AccountListViewModel {
    var accounts: [Account] = []
    var isLoading = false
    var errorMessage: String?
    var showError = false
    var showAddSheet = false
    var addPreview: AddAccountPreview?
    var showDeleteConfirm = false
    var accountToDelete: Account?

    private let manager = AccountManager()

    // MARK: - 加载

    func loadAccounts() async {
        isLoading = true
        accounts = await manager.loadAccounts()
        isLoading = false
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
            await loadAccounts()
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

    // MARK: - 错误处理

    private func showErrorMessage(_ message: String) {
        errorMessage = message
        showError = true
    }
}
