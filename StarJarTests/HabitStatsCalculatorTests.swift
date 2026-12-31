import XCTest
@testable import StarJar

final class HabitStatsCalculatorTests: XCTestCase {
    private var calculator: HabitStatsCalculator!

    override func setUp() {
        super.setUp()
        calculator = HabitStatsCalculator()
    }

    private func makeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        let comps = DateComponents(year: year, month: month, day: day, hour: hour)
        return calculator.calendar.date(from: comps)!
    }

    func testStatsSummaryAccumulatesWeekMonthYearAndAllTime() {
        // 2026-12-28 是周一
        let reference = makeDate(2026, 12, 30, 15) // 周三
        let logs = [
            makeDate(2026, 12, 28, 9),  // 本周 & 本月 & 本年
            makeDate(2026, 12, 30, 10), // 本周 & 本月 & 本年
            makeDate(2026, 12, 27, 20), // 上周日（本月 & 本年，不在本周）
            makeDate(2026, 12, 1, 8),   // 本月 & 本年
            makeDate(2026, 3, 15, 18),  // 本年
            makeDate(2025, 11, 20, 12)  // 去年（仅计入历史总计）
        ]

        let summary = calculator.statsSummary(for: logs, on: reference)

        XCTAssertEqual(summary.thisWeek, 2)
        XCTAssertEqual(summary.thisMonth, 4)
        XCTAssertEqual(summary.thisYear, 5)
        XCTAssertEqual(summary.allTime, 6)
    }

    func testRecentSixWeeksGridShapeAndFutureMasking() {
        // 2026-12-30 是周三，当周还有周四~周日（4 天未来日期）
        let reference = makeDate(2026, 12, 30, 12)
        let today = calculator.calendar.startOfDay(for: reference)
        let dailyCounts = [today: 2]

        let columns = calculator.recentWeeksGrid(weeks: 6, dailyCounts: dailyCounts, referenceDate: reference)

        XCTAssertEqual(columns.count, 6)
        XCTAssertTrue(columns.allSatisfy { $0.count == 7 })

        let lastWeek = columns[5]
        XCTAssertTrue(lastWeek[2].isToday)
        XCTAssertEqual(lastWeek[2].count, 2)
        XCTAssertFalse(lastWeek[2].isFuture)
        XCTAssertTrue(lastWeek[3].isFuture)
        XCTAssertTrue(lastWeek[6].isFuture)
    }

    func testMonthGridCoversAllDaysWithMondayStart() {
        // 2026年12月1日是周二（周一列应为空）
        let reference = makeDate(2026, 12, 28)
        let dec1 = calculator.calendar.startOfDay(for: makeDate(2026, 12, 1))
        let rows = calculator.monthGrid(for: reference, dailyCounts: [dec1: 3], referenceDate: reference)

        XCTAssertGreaterThanOrEqual(rows.count, 5)
        XCTAssertNil(rows[0][0]) // 周一留空
        XCTAssertEqual(rows[0][1]?.count, 3) // 12月1日周二
        let allCells = rows.flatMap { $0.compactMap { $0 } }
        XCTAssertEqual(allCells.count, 31)
    }

    func testYearGridIncludesAllTwelveMonthMarkers() {
        let reference = makeDate(2026, 12, 28)
        let result = calculator.yearGrid(for: 2026, dailyCounts: [:], referenceDate: reference)

        XCTAssertGreaterThanOrEqual(result.columns.count, 52)
        XCTAssertEqual(result.monthMarkers.count, 12)
        XCTAssertEqual(result.monthMarkers.first?.month, 1)
        XCTAssertEqual(result.monthMarkers.last?.month, 12)
    }
}
