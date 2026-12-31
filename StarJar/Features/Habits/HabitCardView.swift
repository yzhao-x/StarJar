import SwiftUI

struct HabitCardView: View {
    let habit: Habit
    let calculator: HabitStatsCalculator
    let onQuickCheckIn: () -> Void

    @State private var isPressAnimating = false

    private var currentCount: Int {
        calculator.currentPeriodCount(for: habit)
    }

    private var isTargetMet: Bool {
        currentCount >= habit.targetCount
    }

    private var miniColumns: [[HeatmapDayCell]] {
        let counts = calculator.dailyCounts(from: habit.safeLogs)
        return calculator.recentWeeksGrid(weeks: 6, dailyCounts: counts)
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            // 左侧：图标 + 标题 + 周期进度 + 醒目圆形 +1 按钮
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(habit.themeColor.opacity(0.15))
                            .frame(width: 36, height: 36)

                        Image(systemName: habit.iconName)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(habit.themeColor)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(habit.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        if !habit.subtitle.isEmpty {
                            Text(habit.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }

                HStack(spacing: 12) {
                    Button {
                        triggerCheckIn()
                    } label: {
                        Text("+1")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                            .background {
                                Circle()
                                    .fill(habit.themeColor)
                                    .shadow(color: habit.themeColor.opacity(0.28), radius: 6, y: 3)
                            }
                            .scaleEffect(isPressAnimating ? 0.88 : 1.0)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("为\(habit.title)记录一次")

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 4) {
                            Text("\(habit.period.currentPrefix) \(currentCount)/\(habit.targetCount)")
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(isTargetMet ? habit.themeColor : .primary)

                            if isTargetMet {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.caption)
                                    .foregroundStyle(habit.themeColor)
                            }
                        }

                        Text(isTargetMet ? "已达本周期保底" : "\(habit.period.label)保底 \(habit.targetCount) 次")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer(minLength: 8)

            // 右侧：最近 6 周迷你热力图
            MiniHeatmapGridView(
                columns: miniColumns,
                themeColor: habit.themeColor
            )
            .padding(.vertical, 2)
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .fill(AppTheme.cardBackground)
                .overlay {
                    RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                        .strokeBorder(AppTheme.subtleBorder, lineWidth: 1)
                }
        }
    }

    private func triggerCheckIn() {
        withAnimation(.spring(response: 0.22, dampingFraction: 0.55)) {
            isPressAnimating = true
        }
        onQuickCheckIn()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(140))
            withAnimation(.spring(response: 0.28, dampingFraction: 0.65)) {
                isPressAnimating = false
            }
        }
    }
}
