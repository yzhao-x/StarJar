import SwiftUI

struct WishlistRowView: View {
    let item: WishlistItem
    let categoryName: String
    let categoryIcon: String
    let onToggleComplete: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Button(action: onToggleComplete) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(item.isCompleted ? Color.accentColor : Color.secondary.opacity(0.6))
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.isCompleted ? "取消完成" : "标记为已完成")

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(item.title)
                        .font(.body.weight(.medium))
                        .strikethrough(item.isCompleted, color: .secondary)
                        .foregroundStyle(item.isCompleted ? .secondary : .primary)
                        .lineLimit(2)

                    Spacer(minLength: 4)

                    Label(categoryName, systemImage: categoryIcon)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(AppTheme.subtleFill))
                }

                if !item.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(item.note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                if item.isCompleted, let completedAt = item.completedAt {
                    Text("完成于 \(Self.dateFormatter.string(from: completedAt))")
                        .font(.caption2)
                        .foregroundStyle(.secondary.opacity(0.85))
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                onEdit()
            }

            Menu {
                Button {
                    onEdit()
                } label: {
                    Label("编辑", systemImage: "pencil")
                }

                Button {
                    onToggleComplete()
                } label: {
                    Label(item.isCompleted ? "移回待完成" : "标记已完成", systemImage: item.isCompleted ? "arrow.uturn.backward" : "checkmark")
                }

                Divider()

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("删除", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.cardBackground)
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(AppTheme.subtleBorder, lineWidth: 1)
                }
        }
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日"
        return formatter
    }()
}
