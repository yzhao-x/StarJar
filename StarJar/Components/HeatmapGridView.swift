import SwiftUI

/// 主界面习惯卡片右侧的 6 周紧凑迷你热力图（无日期文字）
struct MiniHeatmapGridView: View {
    let columns: [[HeatmapDayCell]]
    let themeColor: Color
    var tileSize: CGFloat = 10
    var spacing: CGFloat = 3

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(columns.indices, id: \.self) { colIndex in
                VStack(spacing: spacing) {
                    ForEach(columns[colIndex]) { cell in
                        RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                            .fill(tileColor(for: cell))
                            .frame(width: tileSize, height: tileSize)
                            .overlay {
                                if cell.isToday {
                                    RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                        .strokeBorder(
                                            cell.count > 0 ? Color.white.opacity(0.6) : themeColor.opacity(0.55),
                                            lineWidth: 1
                                        )
                                }
                            }
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func tileColor(for cell: HeatmapDayCell) -> Color {
        if cell.isFuture {
            return Color.clear
        }
        return themeColor.heatmapTileColor(for: cell.count, colorScheme: colorScheme)
    }
}

/// 习惯详情页的大号月度热力图（周一至周日对齐，点击某天可快捷补录）
struct MonthlyHeatmapView: View {
    let monthDate: Date
    let dailyCounts: [Date: Int]
    let themeColor: Color
    let calculator: HabitStatsCalculator
    var onSelectDate: ((Date) -> Void)? = nil

    @Environment(\.colorScheme) private var colorScheme

    private let weekdayHeaders = ["一", "二", "三", "四", "五", "六", "日"]

    var body: some View {
        let rows = calculator.monthGrid(for: monthDate, dailyCounts: dailyCounts)

        VStack(spacing: 10) {
            // 星期表头
            HStack(spacing: 6) {
                ForEach(weekdayHeaders, id: \.self) { title in
                    Text(title)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            // 日历网格
            VStack(spacing: 6) {
                ForEach(rows.indices, id: \.self) { rowIndex in
                    HStack(spacing: 6) {
                        ForEach(0..<7, id: \.self) { colIndex in
                            if let cell = rows[rowIndex][colIndex] {
                                monthTile(cell)
                            } else {
                                Color.clear
                                    .frame(maxWidth: .infinity)
                                    .aspectRatio(1, contentMode: .fit)
                            }
                        }
                    }
                }
            }

            HeatmapLegendView(themeColor: themeColor)
                .padding(.top, 4)
        }
    }

    @ViewBuilder
    private func monthTile(_ cell: HeatmapDayCell) -> some View {
        let dayText = "\(calculator.dayNumber(for: cell.date))"
        let fill = cell.isFuture
            ? Color.primary.opacity(0.025)
            : themeColor.heatmapTileColor(for: cell.count, colorScheme: colorScheme)

        Button {
            if !cell.isFuture {
                onSelectDate?(cell.date)
            }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(fill)
                    .overlay {
                        if cell.isToday {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(themeColor, lineWidth: 1.5)
                        }
                    }

                VStack(spacing: 1) {
                    Text(dayText)
                        .font(.caption.weight(cell.isToday ? .bold : .medium))
                        .foregroundStyle(tileTextColor(for: cell))

                    if cell.count >= 2 {
                        Text("×\(cell.count)")
                            .font(.system(size: 8, weight: .semibold, design: .rounded))
                            .foregroundStyle(tileTextColor(for: cell).opacity(0.9))
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)
        }
        .buttonStyle(.plain)
        .disabled(cell.isFuture)
    }

    private func tileTextColor(for cell: HeatmapDayCell) -> Color {
        if cell.isFuture {
            return .secondary.opacity(0.35)
        }
        if cell.count >= 2 {
            return .white
        }
        if cell.count == 1 {
            return colorScheme == .dark ? .white : .primary
        }
        return .secondary
    }
}

/// 习惯详情页的大号年度热力图（横向滚动 52/53 周，含月份标记与色阶说明）
struct YearlyHeatmapView: View {
    let year: Int
    let dailyCounts: [Date: Int]
    let themeColor: Color
    let calculator: HabitStatsCalculator

    @Environment(\.colorScheme) private var colorScheme

    private let tileSize: CGFloat = 12
    private let spacing: CGFloat = 3.5
    private let weekdayLabels: [(row: Int, title: String)] = [
        (0, "一"), (2, "三"), (4, "五"), (6, "日")
    ]

    var body: some View {
        let grid = calculator.yearGrid(for: year, dailyCounts: dailyCounts)
        let markerByColumn = Dictionary(uniqueKeysWithValues: grid.monthMarkers.map { ($0.columnIndex, $0.label) })

        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .bottom, spacing: 6) {
                // 左侧星期索引
                VStack(spacing: spacing) {
                    ForEach(0..<7, id: \.self) { row in
                        let label = weekdayLabels.first(where: { $0.row == row })?.title ?? ""
                        Text(label)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.secondary)
                            .frame(width: 14, height: tileSize)
                    }
                }

                // 右侧可滚动年度热力图
                ScrollView(.horizontal, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 4) {
                        // 月份标注行
                        HStack(spacing: spacing) {
                            ForEach(grid.columns.indices, id: \.self) { colIndex in
                                Text(markerByColumn[colIndex] ?? "")
                                    .font(.system(size: 9, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .fixedSize()
                                    .frame(width: tileSize, alignment: .leading)
                            }
                        }
                        .frame(height: 12)

                        // 周列色块
                        HStack(spacing: spacing) {
                            ForEach(grid.columns.indices, id: \.self) { colIndex in
                                VStack(spacing: spacing) {
                                    ForEach(grid.columns[colIndex]) { cell in
                                        RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                            .fill(yearTileColor(for: cell))
                                            .frame(width: tileSize, height: tileSize)
                                            .overlay {
                                                if cell.isToday && cell.isInScope {
                                                    RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                                        .strokeBorder(themeColor, lineWidth: 1)
                                                }
                                            }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.trailing, 8)
                }
            }

            HeatmapLegendView(themeColor: themeColor)
        }
    }

    private func yearTileColor(for cell: HeatmapDayCell) -> Color {
        guard cell.isInScope else { return Color.clear }
        if cell.isFuture {
            return Color.primary.opacity(0.025)
        }
        return themeColor.heatmapTileColor(for: cell.count, colorScheme: colorScheme)
    }
}

/// 通用色阶图例（按当日记录次数：0 / 1 / 2 / 3+）
struct HeatmapLegendView: View {
    let themeColor: Color
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 6) {
            Spacer()
            Text("少")
                .font(.caption2)
                .foregroundStyle(.secondary)

            ForEach([0, 1, 2, 3], id: \.self) { level in
                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                    .fill(themeColor.heatmapTileColor(for: level, colorScheme: colorScheme))
                    .frame(width: 11, height: 11)
            }

            Text("多")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}
