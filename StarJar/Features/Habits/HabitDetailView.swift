import SwiftData
import SwiftUI

struct HabitDetailView: View {
    enum HeatmapMode: String, CaseIterable, Identifiable {
        case month = "月度"
        case year = "年度"

        var id: String { rawValue }
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var habit: Habit

    @State private var heatmapMode: HeatmapMode = .month
    @State private var displayedMonth: Date = Date()
    @State private var displayedYear: Int = HabitStatsCalculator().yearNumber(for: Date())

    @State private var isShowingEditSheet = false
    @State private var backfillDate: Date?
    @State private var editingLog: HabitLog?
    @State private var logPendingDelete: HabitLog?

    private let calculator = HabitStatsCalculator()

    private var sortedLogs: [HabitLog] {
        habit.safeLogs.sorted { $0.timestamp > $1.timestamp }
    }

    private var dailyCounts: [Date: Int] {
        calculator.dailyCounts(from: habit.safeLogs)
    }

    private var stats: HabitStatsSummary {
        calculator.statsSummary(for: habit.safeLogs)
    }

    private var isCurrentMonth: Bool {
        calculator.calendar.isDate(displayedMonth, equalTo: Date(), toGranularity: .month)
    }

    private var currentYearNumber: Int {
        calculator.yearNumber(for: Date())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.cardSpacing) {
                heroCard
                statsRow
                heatmapCard
                statusSwitcherCard
                logHistoryCard
            }
            .padding(.horizontal, AppTheme.horizontalPadding)
            .padding(.top, 12)
            .padding(.bottom, 36)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(AppTheme.canvasBackground.ignoresSafeArea())
        .navigationTitle(habit.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("编辑") {
                    isShowingEditSheet = true
                }
            }
        }
        .sheet(isPresented: $isShowingEditSheet) {
            HabitEditorSheet(habit: habit, onDelete: {
                dismiss()
            })
        }
        .sheet(item: $editingLog) { log in
            BackfillLogSheet(habit: habit, existingLog: log)
        }
        .sheet(
            isPresented: Binding(
                get: { backfillDate != nil },
                set: { if !$0 { backfillDate = nil } }
            )
        ) {
            if let date = backfillDate {
                BackfillLogSheet(habit: habit, initialDate: date)
            }
        }
        .confirmationDialog(
            "删除这条记录？",
            isPresented: Binding(
                get: { logPendingDelete != nil },
                set: { if !$0 { logPendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("删除", role: .destructive) {
                if let log = logPendingDelete {
                    deleteLog(log)
                }
                logPendingDelete = nil
            }
            Button("取消", role: .cancel) {
                logPendingDelete = nil
            }
        }
    }

    // MARK: - 顶部概览与快捷操作

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(habit.themeColor.opacity(0.16))
                        .frame(width: 48, height: 48)

                    Image(systemName: habit.iconName)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(habit.themeColor)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(habit.title)
                        .font(.title3.weight(.bold))

                    HStack(spacing: 6) {
                        if !habit.subtitle.isEmpty {
                            Text(habit.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Text("· \(habit.period.label)保底 \(habit.targetCount) 次")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                }

                Spacer()
            }

            HStack(spacing: 10) {
                Button {
                    quickLogNow()
                } label: {
                    Label("记一次 (+1)", systemImage: "plus.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(habit.themeColor)
                        }
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Button {
                    backfillDate = Date()
                } label: {
                    Label("补录", systemImage: "calendar.badge.plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .background {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(AppTheme.subtleFill)
                        }
                        .foregroundStyle(.primary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(cardSurface)
    }

    // MARK: - 正向累计统计（无 Streak）

    private var statsRow: some View {
        HStack(spacing: 10) {
            statTile(title: "本月", value: stats.thisMonth)
            statTile(title: "本年", value: stats.thisYear)
            statTile(title: "历史总计", value: stats.allTime)
        }
    }

    private func statTile(title: String, value: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(value)")
                    .font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.primary)
                    .contentTransition(.numericText())
                Text("次")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(cardSurface)
    }

    // MARK: - 月度 / 年度热力图卡片

    private var heatmapCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("记录热力图")
                    .font(.headline)

                Spacer()

                Picker("热力图视图", selection: $heatmapMode) {
                    ForEach(HeatmapMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 128)
            }

            // 时间切换条
            HStack {
                Button {
                    shiftPeriod(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(AppTheme.subtleFill))
                }
                .buttonStyle(.plain)

                Spacer()

                Text(heatmapMode == .month ? calculator.yearMonthTitle(for: displayedMonth) : "\(displayedYear)年")
                    .font(.subheadline.weight(.semibold).monospacedDigit())

                Spacer()

                Button {
                    shiftPeriod(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(AppTheme.subtleFill))
                }
                .buttonStyle(.plain)
                .disabled(heatmapMode == .month ? isCurrentMonth : displayedYear >= currentYearNumber)
                .opacity((heatmapMode == .month ? isCurrentMonth : displayedYear >= currentYearNumber) ? 0.35 : 1)
            }

            if heatmapMode == .month {
                MonthlyHeatmapView(
                    monthDate: displayedMonth,
                    dailyCounts: dailyCounts,
                    themeColor: habit.themeColor,
                    calculator: calculator,
                    onSelectDate: { selectedDate in
                        backfillDate = combineWithCurrentTime(date: selectedDate)
                    }
                )
            } else {
                YearlyHeatmapView(
                    year: displayedYear,
                    dailyCounts: dailyCounts,
                    themeColor: habit.themeColor,
                    calculator: calculator
                )
            }

            Text("色块深浅仅反映当天实际记录次数，点击月视图日期可快速补录。")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(cardSurface)
    }

    // MARK: - 一键状态切换

    private var statusSwitcherCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("习惯状态")
                .font(.headline)

            HStack(spacing: 8) {
                ForEach(HabitStatus.allCases) { status in
                    let isSelected = habit.habitStatus == status
                    Button {
                        habit.habitStatus = status
                        try? modelContext.save()
                        FeedbackService.subtleTap()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: status.systemImage)
                                .font(.caption)
                            Text(status.label)
                                .font(.subheadline.weight(.medium))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background {
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(isSelected ? habit.themeColor : AppTheme.subtleFill)
                        }
                        .foregroundStyle(isSelected ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }

            Text(statusHintText(for: habit.habitStatus))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(cardSurface)
    }

    // MARK: - 历史记录流水

    private var logHistoryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("历史记录")
                    .font(.headline)

                Text("(\(sortedLogs.count))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    backfillDate = Date()
                } label: {
                    Label("补录", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            if sortedLogs.isEmpty {
                Text("还没有任何记录，点击上方「记一次」或「补录」开始积累吧。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(Array(sortedLogs.enumerated()), id: \.element.id) { index, log in
                        logRow(log)
                        if index < sortedLogs.count - 1 {
                            Divider()
                                .padding(.leading, 18)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(cardSurface)
    }

    private func logRow(_ log: HabitLog) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Circle()
                .fill(habit.themeColor)
                .frame(width: 7, height: 7)

            VStack(alignment: .leading, spacing: 3) {
                Text(Self.logDateFormatter.string(from: log.timestamp))
                    .font(.subheadline.weight(.medium).monospacedDigit())

                if !log.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(log.note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                editingLog = log
            } label: {
                Image(systemName: "pencil")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(AppTheme.subtleFill))
            }
            .buttonStyle(.plain)
            .help("编辑时间或备注")

            Button {
                logPendingDelete = log
            } label: {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(AppTheme.subtleFill))
            }
            .buttonStyle(.plain)
            .help("删除此记录")
        }
        .padding(.vertical, 10)
    }

    private var cardSurface: some View {
        RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
            .fill(AppTheme.cardBackground)
            .overlay {
                RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                    .strokeBorder(AppTheme.subtleBorder, lineWidth: 1)
            }
    }

    // MARK: - 辅助方法

    private func statusHintText(for status: HabitStatus) -> String {
        switch status {
        case .active:
            return "活跃：展示在主页卡片列表中，方便日常随时 +1。"
        case .dormant:
            return "休眠：适合季度轮休的候补爱好，不显示在主页，历史数据完整保留。"
        case .archived:
            return "归档：封存已告一段落的习惯，随时可恢复查看或重新启用。"
        }
    }

    private func shiftPeriod(by delta: Int) {
        if heatmapMode == .month {
            if let shifted = calculator.calendar.date(byAdding: .month, value: delta, to: displayedMonth) {
                displayedMonth = shifted
            }
        } else {
            displayedYear = min(currentYearNumber, displayedYear + delta)
        }
        FeedbackService.subtleTap()
    }

    private func combineWithCurrentTime(date: Date) -> Date {
        let cal = calculator.calendar
        let dayComps = cal.dateComponents([.year, .month, .day], from: date)
        let timeComps = cal.dateComponents([.hour, .minute], from: Date())
        var merged = DateComponents()
        merged.year = dayComps.year
        merged.month = dayComps.month
        merged.day = dayComps.day
        merged.hour = timeComps.hour
        merged.minute = timeComps.minute
        let combined = cal.date(from: merged) ?? date
        return min(combined, Date())
    }

    private func quickLogNow() {
        let log = HabitLog(timestamp: Date(), note: "", habit: habit)
        modelContext.insert(log)
        try? modelContext.save()
        FeedbackService.checkInImpact()
    }

    private func deleteLog(_ log: HabitLog) {
        modelContext.delete(log)
        try? modelContext.save()
        FeedbackService.subtleTap()
    }

    private static let logDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日 HH:mm"
        return formatter
    }()
}
