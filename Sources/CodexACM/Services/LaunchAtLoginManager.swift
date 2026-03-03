import ServiceManagement
import SwiftUI

/// 开机自启动管理
@Observable @MainActor
final class LaunchAtLoginManager {
    var isEnabled: Bool

    init() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }

    func toggle() {
        do {
            if isEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
            isEnabled = SMAppService.mainApp.status == .enabled
        } catch {
            // 状态回读，确保 UI 一致
            isEnabled = SMAppService.mainApp.status == .enabled
        }
    }
}
