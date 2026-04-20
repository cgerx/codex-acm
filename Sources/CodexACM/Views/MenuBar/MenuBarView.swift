import SwiftUI

struct MenuBarView: View {
    @State private var accounts: [Account] = AccountManager.loadAccountsSync()
    @Environment(\.openWindow) private var openWindow

    private let manager = AccountManager()

    var body: some View {
        // 账号列表
        Section("账号") {
            if accounts.isEmpty {
                Text("暂无账号")
            } else {
                ForEach(accounts) { account in
                    Button {
                        Task {
                            try? await manager.activateAccount(account.id)
                            await refreshAccounts()
                            NotificationCenter.default.post(name: .accountsDidChange, object: nil)
                        }
                    } label: {
                        if account.isActive {
                            Label(account.name, systemImage: "checkmark.circle.fill")
                        } else {
                            Text(account.name)
                        }
                    }
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .accountsDidChange)) { _ in
            // 收到通知时同步刷新，保证菜单立即拿到最新数据
            accounts = AccountManager.loadAccountsSync()
        }

        Divider()

        Button("添加账号...") {
            openMainWindow()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                NotificationCenter.default.post(name: .triggerAddAccount, object: nil)
            }
        }

        Button("显示主面板") {
            openMainWindow()
        }
        .keyboardShortcut("o")

        Divider()

        Button("退出 Codex ACM") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    private func refreshAccounts() async {
        accounts = await manager.loadAccounts()
    }

    private func openMainWindow() {
        openWindow(id: "main")
        NSApplication.shared.activate(ignoringOtherApps: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            NotificationCenter.default.post(name: .triggerQuotaRefresh, object: nil)
        }
    }
}

// MARK: - 通知名

extension Notification.Name {
    static let triggerAddAccount = Notification.Name("triggerAddAccount")
    static let triggerQuotaRefresh = Notification.Name("triggerQuotaRefresh")
    static let accountsDidChange = Notification.Name("accountsDidChange")
}
