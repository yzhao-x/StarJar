import Foundation

struct HabitStatsSummary: Equatable {
    let thisWeek: Int
    let thisMonth: Int
    let thisYear: Int
    let allTime: Int
}

struct HeatmapDayCell: Identifiable, Hashable {
    let date: Date
    let count: Int
    let isInScope: Bool
    let isToday: Bool
    let isFuture: Bool

    var id: Date { date }
}

struct YearMonthMarker: Identifiable, Hashable {
    let columnIndex: Int
    let month: Int

    var id: String { "\(columnIndex)-\(month)" }

    var label: String {
        "\(month)月"
    }
}

struct HabitStatsCalculator {
    let calendar: Calendar

    init(calendar: Calendar = Self.defaultCalendar) {
        self.calendar = calendar
    }

    /// 默认采用周一作为一周起始日（ISO 习惯），稳定且符合中文日历预期。
    static var defaultCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2
        cal.minimumDaysInFirstWeek = 4
        cal.locale = Locale(identifier: "zh_CN")
        return cal
    }

    // MARK: - 统计计算

    func statsSummary(for timestamps: [Date], on referenceDate: Date = Date()) -> HabitStatsSummary {
        guard !timestamps.isEmpty else {
            return HabitStatsSummary(thisWeek: 0, thisMonth: 0, thisYear: 0, allTime: 0)
        }

        let weekInterval = calendar.dateInterval(of: .weekOfYear, for: referenceDate)
        let monthInterval = calendar.dateInterval(of: .month, for: referenceDate)
        let yearInterval = calendar.dateInterval(of: .year, for: referenceDate)

        var weekCount = 0
        var monthCount = 0
        var yearCount = 0

        for date in timestamps {
            if let weekInterval, weekInterval.contains(date) {
                weekCount += 1
            }
            if let monthInterval, monthInterval.contains(date) {
                monthCount += 1
            }
            if let yearInterval, yearInterval.contains(date) {
                yearCount += 1
            }
        }

        return HabitStatsSummary(
            thisWeek: weekCount,
            thisMonth: monthCount,
            thisYear: yearCount,
            allTime: timestamps.count
        )
    }

    func statsSummary(for logs: [HabitLog], on referenceDate: Date = Date()) -> HabitStatsSummary {
        statsSummary(for: logs.map(\.timestamp), on: referenceDate)
    }

    func currentPeriodCount(
        for timestamps: [Date],
        period: HabitPeriodType,
        on referenceDate: Date = Date()
    ) -> Int {
        let summary = statsSummary(for: timestamps, on: referenceDate)
        switch period {
        case .week: return summary.thisWeek
        case .month: return summary.thisMonth
        }
    }

    func currentPeriodCount(for habit: Habit, on referenceDate: Date = Date()) -> Int {
        currentPeriodCount(for: habit.safeLogs.map(\.timestamp), period: habit.period, on: referenceDate)
    }

    func monthlyTotalCount(for timestamps: [Date], on referenceDate: Date = Date()) -> Int {
        guard let monthInterval = calendar.dateInterval(of: .month, for: referenceDate) else {
            return 0
        }
        return timestamps.reduce(0) { partial, date in
            partial + (monthInterval.contains(date) ? 1 : 0)
        }
    }

    func dailyCounts(from timestamps: [Date]) -> [Date: Int] {
        var result: [Date: Int] = [:]
        result.reserveCapacity(timestamps.count)
        for date in timestamps {
            let day = calendar.startOfDay(for: date)
            result[day, default: 0] += 1
        }
        return result
    }

    func dailyCounts(from logs: [HabitLog]) -> [Date: Int] {
        dailyCounts(from: logs.map(\.timestamp))
    }

    // MARK: - 热力图网格生成

    /// 返回最近 `weeks` 周的列主序网格（每列 7 天，周一到周日），最后一列为包含 `referenceDate` 的当周。
    func recentWeeksGrid(
        weeks: Int = 6,
        dailyCounts: [Date: Int],
        referenceDate: Date = Date()
    ) -> [[HeatmapDayCell]] {
        let safeWeeks = max(1, weeks)
        let today = calendar.startOfDay(for: referenceDate)
        guard let currentWeekInterval = calendar.dateInterval(of: .weekOfYear, for: today),
              let gridStart = calendar.date(byAdding: .weekOfYear, value: -(safeWeeks - 1), to: currentWeekInterval.start)
        else {
            return []
        }

        var columns: [[HeatmapDayCell]] = []
        columns.reserveCapacity(safeWeeks)

        for weekOffset in 0..<safeWeeks {
            var column: [HeatmapDayCell] = []
            column.reserveCapacity(7)
            for dayOffset in 0..<7 {
                let totalDays = weekOffset * 7 + dayOffset
                guard let date = calendar.date(byAdding: .day, value: totalDays, to: gridStart) else {
                    continue
                }
                let day = calendar.startOfDay(for: date)
                let isFuture = day > today
                let count = isFuture ? 0 : (dailyCounts[day] ?? 0)
                column.append(
                    HeatmapDayCell(
                        date: day,
                        count: count,
                        isInScope: true,
                        isToday: day == today,
                        isFuture: isFuture
                    )
                )
            }
            columns.append(column)
        }

        return columns
    }

    /// 返回某个月的日历行主序矩阵（每行 7 列，周一到周日，首尾非本月日期为 `nil`）。
    func monthGrid(
        for monthDate: Date,
        dailyCounts: [Date: Int],
        referenceDate: Date = Date()
    ) -> [[HeatmapDayCell?]] {
        let today = calendar.startOfDay(for: referenceDate)
        guard let monthInterval = calendar.dateInterval(of: .month, for: monthDate),
              let dayRange = calendar.range(of: .day, in: .month, for: monthInterval.start)
        else {
            return []
        }

        let firstDay = calendar.startOfDay(for: monthInterval.start)
        let weekday = calendar.component(.weekday, from: firstDay)
        // 换算为以周一为 0 的列偏移量
        let leadingEmpty = (weekday - calendar.firstWeekday + 7) % 7

        var flatCells: [HeatmapDayCell?] = Array(repeating: nil, count: leadingEmpty)
        for dayIndex in 0..<dayRange.count {
            guard let date = calendar.date(byAdding: .day, value: dayIndex, to: firstDay) else {
                continue
            }
            let day = calendar.startOfDay(for: date)
            let isFuture = day > today
            flatCells.append(
                HeatmapDayCell(
                    date: day,
                    count: dailyCounts[day] ?? 0,
                    isInScope: true,
                    isToday: day == today,
                    isFuture: isFuture
                )
            )
        }

        while flatCells.count % 7 != 0 {
            flatCells.append(nil)
        }

        var rows: [[HeatmapDayCell?]] = []
        for startIndex in stride(from: 0, to: flatCells.count, by: 7) {
            rows.append(Array(flatCells[startIndex..<min(startIndex + 7, flatCells.count)]))
        }
        return rows
    }

    /// 返回一整年的列主序热力图网格（每列 7 天，周一到周日）及对应的月份标签列索引。
    func yearGrid(
        for year: Int,
        dailyCounts: [Date: Int],
        referenceDate: Date = Date()
    ) -> (columns: [[HeatmapDayCell]], monthMarkers: [YearMonthMarker]) {
        let today = calendar.startOfDay(for: referenceDate)
        guard let janFirst = calendar.date(from: DateComponents(year: year, month: 1, day: 1)),
              let decLast = calendar.date(from: DateComponents(year: year, month: 12, day: 31)),
              let firstWeek = calendar.dateInterval(of: .weekOfYear, for: janFirst),
              let lastWeek = calendar.dateInterval(of: .weekOfYear, for: decLast)
        else {
            return ([], [])
        }

        var columns: [[HeatmapDayCell]] = []
        var markers: [YearMonthMarker] = []
        var seenMonths: Set<Int> = []

        var weekStart = calendar.startOfDay(for: firstWeek.start)
        let finalWeekStart = calendar.startOfDay(for: lastWeek.start)
        var columnIndex = 0

        while weekStart <= finalWeekStart {
            var column: [HeatmapDayCell] = []
            column.reserveCapacity(7)

            for dayOffset in 0..<7 {
                guard let date = calendar.date(byAdding: .day, value: dayOffset, to: weekStart) else {
                    continue
                }
                let day = calendar.startOfDay(for: date)
                let comps = calendar.dateComponents([.year, .month, .day], from: day)
                let inYear = comps.year == year
                let isFuture = day > today

                if inYear, let month = comps.month, comps.day == 1, !seenMonths.contains(month) {
                    seenMonths.insert(month)
                    markers.append(YearMonthMarker(columnIndex: columnIndex, month: month))
                }

                column.append(
                    HeatmapDayCell(
                        date: day,
                        count: inYear ? (dailyCounts[day] ?? 0) : 0,
                        isInScope: inYear,
                        isToday: day == today,
                        isFuture: isFuture
                    )
                )
            }

            columns.append(column)
            columnIndex += 1

            guard let nextWeek = calendar.date(byAdding: .day, value: 7, to: weekStart) else {
                break
            }
            weekStart = nextWeek
        }

        return (columns, markers)
    }

    // MARK: - 日期文案辅助

    func yearMonthTitle(for date: Date) -> String {
        let comps = calendar.dateComponents([.year, .month], from: date)
        let year = comps.year ?? 2026
        let month = comps.month ?? 1
        return "\(year)年\(month)月"
    }

    func yearNumber(for date: Date) -> Int {
        calendar.component(.year, from: date)
    }

    func dayNumber(for date: Date) -> Int {
        calendar.component(.day, from: date)
    }
}
