# Codex ACM

> macOS 原生 Codex 账号管理工具，轻量托盘应用，一键切换多账号。

![Swift](https://img.shields.io/badge/Swift-6.0-orange)
![Platform](https://img.shields.io/badge/Platform-macOS%2015%2B-blue)
![License](https://img.shields.io/badge/License-MIT-green)

## 功能特性

- **多账号管理** — 添加、删除、切换多个 Codex 账号
- **一键切换** — 托盘菜单快速切换当前活跃账号
- **自动识别** — 从 `~/.codex/auth.json` 自动解析账号 ID 和邮箱
- **额度可视化** — 主面板展示每个账号的 5 小时额度、周额度与刷新时间
- **开机自启** — 支持设置开机自动启动
- **托盘常驻** — 关闭窗口最小化到菜单栏，不占用 Dock 栏
- **零依赖** — 纯 SwiftUI 原生实现，体积仅 ~600KB

## 截图
![img.png](docs/img.png)
![img.png](docs/main_panel.png)

## 安装

### 从源码构建

```bash
git clone https://github.com/cgerx/codex-acm.git
cd codex-acm
./build.sh
```

构建产物位于 `build/Codex ACM.app`，拖入 `/Applications` 即可安装。

### 系统要求

- macOS 15.0 或更高版本
- Apple Silicon (arm64)

## 使用方式

### 添加账号

1. 确保已通过 Codex CLI 登录（`~/.codex/auth.json` 存在）
2. 点击托盘图标 → **添加账号**，或打开主面板点击工具栏 **+** 按钮
3. 确认账号信息后点击 **添加**

### 切换账号

- **托盘菜单**：点击托盘图标，直接选择目标账号
- **主面板**：点击对应账号的 **启用** 按钮

### 工作原理

```
~/.codex/auth.json              ← Codex CLI 使用的当前凭据
~/.config/codex_acm/
├── accounts.json               ← 账号元数据索引
├── <account-id-1>/auth.json    ← 账号 1 的凭据备份
└── <account-id-2>/auth.json    ← 账号 2 的凭据备份
```

- **添加**：将 `~/.codex/auth.json` 复制到 `~/.config/codex_acm/<account_id>/`
- **切换**：将目标账号的 `auth.json` 原子替换到 `~/.codex/auth.json`

## 项目结构

```
Sources/CodexACM/
├── App/                  # 应用入口与生命周期
├── Models/               # 数据模型（Account, AuthData, AccountStore）
├── Services/             # 文件操作与业务逻辑
├── ViewModels/           # UI 状态管理
└── Views/                # SwiftUI 视图
    ├── MainWindow/       #   主面板
    ├── Dialogs/          #   弹窗
    └── MenuBar/          #   托盘菜单
```

## 技术栈

| 技术 | 说明 |
|------|------|
| SwiftUI | UI 框架 |
| Swift Package Manager | 构建系统 |
| MenuBarExtra | 原生托盘支持 |
| SMAppService | 开机自启动 |
| Actor | 并发安全的文件操作 |

## 许可证

[MIT](LICENSE)
