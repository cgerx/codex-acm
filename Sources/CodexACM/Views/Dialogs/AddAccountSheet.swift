import SwiftUI

struct AddAccountSheet: View {
    let preview: AddAccountPreview
    let onConfirm: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var accountName: String = ""

    var body: some View {
        VStack(spacing: 20) {
            // 图标
            Image(systemName: preview.alreadyExists
                  ? "person.crop.circle.badge.exclamationmark"
                  : "person.badge.plus")
                .font(.system(size: 48))
                .foregroundStyle(preview.alreadyExists ? .orange : .blue)
                .symbolRenderingMode(.hierarchical)

            // 标题
            Text(preview.alreadyExists ? "更新账号" : "添加账号")
                .font(.title2.bold())

            // 已存在警告
            if preview.alreadyExists {
                Label("该账号已存在，确认后将更新凭证信息", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout)
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            }

            // 账号信息
            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    LabeledContent("账号 ID") {
                        Text(preview.accountId)
                            .font(.system(.body, design: .monospaced))
                            .textSelection(.enabled)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    if let email = preview.email {
                        LabeledContent("邮箱") {
                            Text(email)
                                .textSelection(.enabled)
                        }
                    }
                }
                .padding(4)
            }

            // 名称输入
            TextField("账号名称", text: $accountName, prompt: Text("输入便于识别的名称"))
                .textFieldStyle(.roundedBorder)

            // 操作按钮
            HStack(spacing: 12) {
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)

                Button(preview.alreadyExists ? "更新" : "添加") {
                    let name = accountName.isEmpty
                        ? (preview.email ?? String(preview.accountId.prefix(8)))
                        : accountName
                    onConfirm(name)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(28)
        .frame(width: 440)
        .onAppear {
            if let existing = preview.existingAccount {
                accountName = existing.name
            } else {
                accountName = preview.email ?? String(preview.accountId.prefix(8))
            }
        }
    }
}
