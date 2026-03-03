import SwiftUI

struct AccountRowView: View {
    let account: Account
    let onActivate: () -> Void
    let onDelete: () -> Void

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
}
