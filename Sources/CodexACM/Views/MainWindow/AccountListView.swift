import SwiftUI

struct AccountListView: View {
    @State private var viewModel = AccountListViewModel()
    @State private var launchManager = LaunchAtLoginManager()

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if viewModel.accounts.isEmpty && !viewModel.isLoading {
                    emptyStateView
                } else {
                    accountListView
                }
            }
            .frame(maxHeight: .infinity)

            // 底部状态栏
            Divider()
            HStack {
                Toggle(isOn: Binding(
                    get: { launchManager.isEnabled },
                    set: { _ in launchManager.toggle() }
                )) {
                    Text("开机自动启动")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .toggleStyle(.checkbox)
                .controlSize(.small)

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .frame(minWidth: 520, minHeight: 360)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    Task { await viewModel.refreshQuotas() }
                } label: {
                    Label("刷新额度", systemImage: "arrow.clockwise")
                }
                .help("刷新所有账号的 5 小时额度和周额度")
                .disabled(viewModel.accounts.isEmpty || viewModel.isRefreshingQuotas || !viewModel.refreshingAccountIds.isEmpty)

                Button {
                    Task { await viewModel.addAccount() }
                } label: {
                    Label("添加账号", systemImage: "plus")
                }
                .help("从 ~/.codex/auth.json 导入账号")
            }
        }
        .navigationTitle("Codex 账号管理")
        .sheet(isPresented: $viewModel.showAddSheet) {
            if let preview = viewModel.addPreview {
                AddAccountSheet(preview: preview) { name in
                    Task { await viewModel.confirmAdd(name: name) }
                }
            }
        }
        .alert("错误", isPresented: $viewModel.showError) {
            Button("确定") {}
        } message: {
            Text(viewModel.errorMessage ?? "未知错误")
        }
        .alert("确认删除", isPresented: $viewModel.showDeleteConfirm) {
            Button("取消", role: .cancel) {}
            Button("删除", role: .destructive) {
                Task { await viewModel.confirmDelete() }
            }
        } message: {
            if let account = viewModel.accountToDelete {
                Text("确定要删除账号「\(account.name)」吗？此操作不可撤销。")
            }
        }
        .onAppear {
            Task { await viewModel.handlePanelOpened() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .triggerAddAccount)) { _ in
            Task { await viewModel.addAccount() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .triggerQuotaRefresh)) { _ in
            Task { await viewModel.handlePanelOpened() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .accountsDidChange)) { _ in
            Task { await viewModel.loadAccounts() }
        }
    }

    // MARK: - 账号列表

    private var accountListView: some View {
        List {
            ForEach(viewModel.accounts) { account in
                AccountRowView(
                    account: account,
                    quotaState: viewModel.quotaState(for: account),
                    isQuotaRefreshing: viewModel.isRefreshingQuota(for: account),
                    onActivate: { Task { await viewModel.activate(account) } },
                    onCopyAuth: { Task { await viewModel.copyAuthJSON(for: account) } },
                    onRefreshQuota: { Task { await viewModel.refreshQuota(for: account) } },
                    onDelete: { viewModel.requestDelete(account) }
                )
            }
        }
        .listStyle(.inset(alternatesRowBackgrounds: true))
        .animation(.easeInOut(duration: 0.25), value: viewModel.accounts)
    }

    // MARK: - 空状态

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)

            Text("暂无账号")
                .font(.title2)
                .foregroundStyle(.secondary)

            Text("点击工具栏的「+」按钮，从 ~/.codex/auth.json 导入账号")
                .font(.callout)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)

            Button {
                Task { await viewModel.addAccount() }
            } label: {
                Label("添加账号", systemImage: "plus.circle.fill")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(40)
    }
}
