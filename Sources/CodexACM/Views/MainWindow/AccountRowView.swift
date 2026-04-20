import SwiftUI

struct AccountRowView: View {
    let account: Account
    let quotaState: AccountQuotaState
    let isQuotaRefreshing: Bool
    let onActivate: () -> Void
    let onCopyAuth: () -> Void
    let onRefreshQuota: () -> Void
    let onDelete: () -> Void

    private var isUnavailable: Bool {
        quotaState.quota?.isUnavailable ?? false
    }

    var body: some View {
        HStack(spacing: 12) {
            // 绿色指示灯
            Circle()
                .fill(account.isActive ? Color.green : Color.gray.opacity(0.25))
                .frame(width: 10, height: 10)
                .shadow(color: account.isActive ? .green.opacity(0.5) : .clear, radius: 4)

            // 账号信息
            VStack(alignment: .leading, spacing: 3) {
                Text(account.name)
                    .font(.headline)
                    .foregroundStyle(isUnavailable ? .red : .primary)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(account.id)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Text("·")
                        .foregroundStyle(.quaternary)

                    Text(account.createdAt, style: .date)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                quotaView
            }

            Spacer()

            // 操作区
            HStack(spacing: 8) {
                if account.isActive {
                    Text("已启用")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.green)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(.green.opacity(0.1), in: Capsule())
                } else {
                    Button("启用") { onActivate() }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                        .controlSize(.small)
                }

                Button("复制") { onCopyAuth() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help("复制该账号的 auth.json 到剪贴板")

                Button("刷新") { onRefreshQuota() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(isQuotaRefreshing)
                    .help("单独刷新这个账号的额度")

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
                .help("删除账号")
            }
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var quotaView: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let currentTime = context.date

            switch quotaState {
            case .idle, .loading:
                Text("额度刷新中…")
                    .font(.caption)
                    .foregroundStyle(.secondary)

            case .failed(let message):
                Text("额度刷新失败：\(message)")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .lineLimit(2)

            case .loaded(let quota):
                VStack(alignment: .leading, spacing: 2) {
                    quotaLine(tag: "5H", window: quota.primaryWindow, now: currentTime)
                    quotaLine(tag: "1W", window: quota.secondaryWindow, now: currentTime)
                }
            }
        }
    }

    @ViewBuilder
    private func quotaLine(tag: String, window: QuotaWindow?, now: Date) -> some View {
        if let window {
            HStack(spacing: 6) {
                quotaTag(tag)

                Text(window.remainingText)
                    .foregroundStyle(quotaColor(for: window))

                Text("·")
                    .foregroundStyle(.secondary)

                Text(window.resetInText(from: now))
                    .foregroundStyle(.secondary)
            }
            .font(.caption)
            .lineLimit(1)
        } else {
            HStack(spacing: 6) {
                quotaTag(tag)

                Text("暂无数据")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func quotaTag(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.secondary.opacity(0.12), in: Capsule())
    }

    private func quotaColor(for window: QuotaWindow) -> Color {
        switch window.remainingColor() {
        case "red":
            return .red
        case "orange":
            return .orange
        case "yellow":
            return .yellow
        case "blue":
            return .blue
        default:
            return .green
        }
    }
}
