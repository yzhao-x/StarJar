import SwiftData
import SwiftUI

struct InactiveHabitsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: [
        SortDescriptor(\Habit.sortOrder, order: .forward),
        SortDescriptor(\Habit.createdAt, order: .forward)
    ])
    private var allHabits: [Habit]

    private var dormantHabits: [Habit] {
        allHabits.filter { $0.habitStatus == .dormant }
    }

    private var archivedHabits: [Habit] {
        allHabits.filter { $0.habitStatus == .archived }
    }

    var body: some View {
        Group {
            if dormantHabits.isEmpty && archivedHabits.isEmpty {
                ContentUnavailableView(
                    "暂无休眠或归档习惯",
                    systemImage: "moon.zzz",
                    description: Text("当你想做季度爱好轮休时，可以在习惯详情页一键切换为休眠。")
                )
            } else {
                List {
                    if !dormantHabits.isEmpty {
                        Section {
                            ForEach(dormantHabits) { habit in
                                inactiveRow(habit, primaryActionTitle: "唤醒", targetStatus: .active)
                            }
                        } header: {
                            Text("轮休休眠 (\(dormantHabits.count))")
                        } footer: {
                            Text("候补爱好可随时一键唤醒到主页，所有历史热力图完整保留。")
                        }
                    }

                    if !archivedHabits.isEmpty {
                        Section("已归档 (\(archivedHabits.count))") {
                            ForEach(archivedHabits) { habit in
                                inactiveRow(habit, primaryActionTitle: "恢复活跃", targetStatus: .active)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("休眠与归档")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("完成") {
                    dismiss()
                }
            }
        }
    }

    private func inactiveRow(
        _ habit: Habit,
        primaryActionTitle: String,
        targetStatus: HabitStatus
    ) -> some View {
        HStack(spacing: 12) {
            NavigationLink {
                HabitDetailView(habit: habit)
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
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

                        HStack(spacing: 6) {
                            if !habit.subtitle.isEmpty {
                                Text(habit.subtitle)
                            }
                            Text("· 累计 \(habit.safeLogs.count) 次")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    }
                }
            }
            .buttonStyle(.plain)

            Spacer()

            Button(primaryActionTitle) {
                updateStatus(habit, to: targetStatus)
            }
            .buttonStyle(.borderedProminent)
            .tint(habit.themeColor)
            .controlSize(.small)
        }
        .padding(.vertical, 4)
        .contextMenu {
            Button {
                updateStatus(habit, to: .active)
            } label: {
                Label("设为活跃", systemImage: HabitStatus.active.systemImage)
            }

            if habit.habitStatus != .dormant {
                Button {
                    updateStatus(habit, to: .dormant)
                } label: {
                    Label("转入休眠", systemImage: HabitStatus.dormant.systemImage)
                }
            }

            if habit.habitStatus != .archived {
                Button {
                    updateStatus(habit, to: .archived)
                } label: {
                    Label("归档", systemImage: HabitStatus.archived.systemImage)
                }
            }
        }
    }

    private func updateStatus(_ habit: Habit, to status: HabitStatus) {
        habit.habitStatus = status
        try? modelContext.save()
        FeedbackService.successNotification()
    }
}
