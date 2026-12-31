import SwiftData
import SwiftUI

struct HabitListView: View {
    enum SummaryScope: String, CaseIterable, Identifiable {
        case month = "月度"
        case year = "年度"
        case allTime = "历史总计"

        var id: String { rawValue }
    }

    @Environment(\.modelContext) private var modelContext

    @Query(sort: [
        SortDescriptor(\Habit.sortOrder, order: .forward),
        SortDescriptor(\Habit.createdAt, order: .forward)
    ])
    private var allHabits: [Habit]

    @Query
    private var allLogs: [HabitLog]

    @State private var summaryScope: SummaryScope = .month
    @State private var displayedDate: Date = Date()
    @State private var toastState = CheckInToastState()
    @State private var isShowingNewHabitSheet = false
    @State private var isShowingInactiveSheet = false
    @State private var editingNoteLog: HabitLog?

    private let calculator = HabitStatsCalculator()

    private var activeHabits: [Habit] {
        allHabits.filter { $0.habitStatus == .active }
    }

    private var inactiveCount: Int {
        allHabits.filter { $0.habitStatus != .active }.count
    }

    private var isViewingCurrentPeriod: Bool {
        let now = Date()
        switch summaryScope {
        case .month:
            return calculator.calendar.isDate(displayedDate, equalTo: now, toGranularity: .month)
        case .year:
            return calculator.calendar.isDate(displayedDate, equalTo: now, toGranularity: .year)
        case .allTime:
            return true
        }
    }

    private var displayedTotalCount: Int {
        let summary = calculator.statsSummary(for: allLogs, on: displayedDate)
        switch summaryScope {
        case .month:
            return summary.thisMonth
        case .year:
            return summary.thisYear
        case .allTime:
            return summary.allTime
        }
    }

    private var summaryTitleText: String {
        switch summaryScope {
        case .month:
            return calculator.yearMonthTitle(for: displayedDate)
        case .year:
            return "\(calculator.yearNumber(for: displayedDate))年"
        case .allTime:
            return "全部记录"
        }
    }

    private var summaryCountCaption: String {
        switch summaryScope {
        case .month:
            return isViewingCurrentPeriod ? "本月累计完成" : "当月累计完成"
        case .year:
            return isViewingCurrentPeriod ? "本年累计完成" : "当年累计完成"
        case .allTime:
            return "历史累计完成"
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            AppTheme.canvasBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.cardSpacing) {
                    headerSummaryCard

                    if activeHabits.isEmpty {
                        emptyActiveView
                    } else {
                        LazyVStack(spacing: AppTheme.cardSpacing) {
                            ForEach(activeHabits) { habit in
                                NavigationLink {
                                    HabitDetailView(habit: habit)
                                } label: {
                                    HabitCardView(
                                        habit: habit,
                                        calculator: calculator,
                                        onQuickCheckIn: {
                                            quickCheckIn(for: habit)
                                        }
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.top, 10)
                .padding(.bottom, toastState.isVisible ? 92 : 28)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }

            if let activeLog = toastState.activeLog {
                CheckInToastView(
                    habitTitle: toastState.habitTitle,
                    accentColor: Color(hex: toastState.accentHex),
                    onAddNote: {
                        editingNoteLog = activeLog
                        toastState.dismiss()
                    },
                    onUndo: {
                        undoLog(activeLog)
                    }
                )
                .padding(.bottom, 14)
                .frame(maxWidth: 520)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: toastState.isVisible)
        .navigationTitle("习惯")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    isShowingInactiveSheet = true
                } label: {
                    Label("休眠与归档", systemImage: "moon.zzz")
                }
                .help("管理休眠与归档习惯（共 \(inactiveCount) 项）")
            }

            ToolbarItem(placement: .primaryAction) {
                Button {
                    isShowingNewHabitSheet = true
                } label: {
                    Label("新建习惯", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isShowingNewHabitSheet) {
            HabitEditorSheet(nextSortOrder: (allHabits.map(\.sortOrder).max() ?? -1) + 1)
        }
        .sheet(isPresented: $isShowingInactiveSheet) {
            NavigationStack {
                InactiveHabitsView()
            }
            #if os(macOS)
            .frame(minWidth: 460, minHeight: 460)
            #endif
        }
        .sheet(item: $editingNoteLog) { log in
            if let habit = log.habit {
                BackfillLogSheet(habit: habit, existingLog: log)
            }
        }
    }

    // MARK: - 顶部多周期概览卡片（月度 / 年度 / 历史总计 + 左右翻期）

    private var headerSummaryCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        if summaryScope != .allTime {
                            Button {
                                shiftSummaryPeriod(by: -1)
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.caption.weight(.semibold))
                                    .frame(width: 26, height: 26)
                                    .background(Circle().fill(AppTheme.subtleFill))
                            }
                            .buttonStyle(.plain)
                            .help(summaryScope == .month ? "上一个月" : "上一年")
                        }

                        Text(summaryTitleText)
                            .font(.title2.weight(.bold).monospacedDigit())
                            .foregroundStyle(.primary)

                        if summaryScope != .allTime {
                            Button {
                                shiftSummaryPeriod(by: 1)
                            } label: {
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .frame(width: 26, height: 26)
                                    .background(Circle().fill(AppTheme.subtleFill))
                            }
                            .buttonStyle(.plain)
                            .disabled(isViewingCurrentPeriod)
                            .opacity(isViewingCurrentPeriod ? 0.35 : 1)
                            .help(summaryScope == .month ? "下一个月" : "下一年")
                        }

                        if !isViewingCurrentPeriod {
                            Button(summaryScope == .month ? "回到本月" : "回到今年") {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    displayedDate = Date()
                                }
                                FeedbackService.subtleTap()
                            }
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.accentColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.accentColor.opacity(0.12)))
                            .buttonStyle(.plain)
                        }
                    }

                    Text("只记录正向积累，不计算连续中断")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text("\(displayedTotalCount)")
                            .font(.system(size: 32, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(.primary)
                            .contentTransition(.numericText())
                        Text("次")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }

                    Text(summaryCountCaption)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Picker("统计范围", selection: $summaryScope) {
                ForEach(SummaryScope.allCases) { scope in
                    Text(scope.rawValue).tag(scope)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background {
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .fill(AppTheme.cardBackground)
                .overlay {
                    RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                        .strokeBorder(AppTheme.subtleBorder, lineWidth: 1)
                }
        }
    }

    private func shiftSummaryPeriod(by delta: Int) {
        let component: Calendar.Component = summaryScope == .month ? .month : .year
        guard let shifted = calculator.calendar.date(byAdding: component, value: delta, to: displayedDate) else {
            return
        }
        let now = Date()
        withAnimation(.easeInOut(duration: 0.18)) {
            displayedDate = shifted > now ? now : shifted
        }
        FeedbackService.subtleTap()
    }

    private var emptyActiveView: some View {
        VStack(spacing: 14) {
            Image(systemName: "sparkles")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)

            Text("当前没有进行中的习惯")
                .font(.headline)

            Text("可以从休眠列表唤醒当季爱好，或新建一个轻量习惯。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 12) {
                Button("新建习惯") {
                    isShowingNewHabitSheet = true
                }
                .buttonStyle(.borderedProminent)

                if inactiveCount > 0 {
                    Button("查看休眠 (\(inactiveCount))") {
                        isShowingInactiveSheet = true
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
        .padding(.horizontal, 24)
        .background {
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .fill(AppTheme.cardBackground)
        }
    }

    // MARK: - 操作逻辑

    private func quickCheckIn(for habit: Habit) {
        let newLog = HabitLog(timestamp: Date(), note: "", habit: habit)
        modelContext.insert(newLog)
        try? modelContext.save()
        FeedbackService.checkInImpact()
        toastState.show(log: newLog, habit: habit)
    }

    private func undoLog(_ log: HabitLog) {
        modelContext.delete(log)
        try? modelContext.save()
        FeedbackService.subtleTap()
        toastState.dismiss()
    }
}
