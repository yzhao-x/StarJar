import Foundation
import Observation
import SwiftUI

@Observable
final class CheckInToastState {
    var activeLog: HabitLog?
    var habitTitle: String = ""
    var accentHex: String = "#4A9D7C"

    private var dismissTask: Task<Void, Never>?

    var isVisible: Bool {
        activeLog != nil
    }

    @MainActor
    func show(log: HabitLog, habit: Habit) {
        dismissTask?.cancel()
        activeLog = log
        habitTitle = habit.title
        accentHex = habit.colorHex

        dismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self.activeLog = nil
            }
        }
    }

    @MainActor
    func dismiss() {
        dismissTask?.cancel()
        dismissTask = nil
        withAnimation(.easeOut(duration: 0.2)) {
            activeLog = nil
        }
    }
}

struct CheckInToastView: View {
    let habitTitle: String
    let accentColor: Color
    let onAddNote: () -> Void
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(accentColor)

            VStack(alignment: .leading, spacing: 2) {
                Text("已记录「\(habitTitle)」")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text("正向累计 +1")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Button("加备注") {
                onAddNote()
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(accentColor)
            .buttonStyle(.plain)

            Divider()
                .frame(height: 16)

            Button("撤销") {
                onUndo()
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.12), radius: 14, y: 6)
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(AppTheme.subtleBorder, lineWidth: 1)
                }
        }
        .padding(.horizontal, 16)
    }
}
