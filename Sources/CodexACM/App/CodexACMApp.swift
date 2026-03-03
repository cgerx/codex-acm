import SwiftUI

@main
struct CodexACMApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // 主窗口
        Window("Codex 账号管理", id: "main") {
            NavigationStack {
                AccountListView()
            }
        }
        .defaultSize(width: 640, height: 480)

        // 菜单栏托盘
        MenuBarExtra("Codex ACM", systemImage: "person.crop.circle.badge.checkmark") {
            MenuBarView()
        }
    }
}
