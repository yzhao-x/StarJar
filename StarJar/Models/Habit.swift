import Foundation
import SwiftData
import SwiftUI

enum HabitPeriodType: String, CaseIterable, Identifiable, Codable {
    case week
    case month

    var id: String { rawValue }

    var label: String {
        switch self {
        case .week: return "每周"
        case .month: return "每月"
        }
    }

    var currentPrefix: String {
        switch self {
        case .week: return "本周"
        case .month: return "本月"
        }
    }
}

enum HabitStatus: String, CaseIterable, Identifiable, Codable {
    case active
    case dormant
    case archived

    var id: String { rawValue }

    var label: String {
        switch self {
        case .active: return "活跃"
        case .dormant: return "休眠"
        case .archived: return "归档"
        }
    }

    var systemImage: String {
        switch self {
        case .active: return "sun.max"
        case .dormant: return "moon.zzz"
        case .archived: return "archivebox"
        }
    }
}

@Model
final class Habit {
    var id: UUID = UUID()
    var title: String = ""
    var subtitle: String = ""
    var iconName: String = "star.fill"
    var colorHex: String = "#4A9D7C"
    var periodType: String = HabitPeriodType.week.rawValue
    var targetCount: Int = 3
    var status: String = HabitStatus.active.rawValue
    var sortOrder: Int = 0
    var createdAt: Date = Date()

    /// 关系属性声明为可选以满足后续 CloudKit 同步约束
    @Relationship(deleteRule: .cascade, inverse: \HabitLog.habit)
    var logs: [HabitLog]? = []

    init(
        id: UUID = UUID(),
        title: String,
        subtitle: String = "",
        iconName: String = "star.fill",
        colorHex: String = "#4A9D7C",
        periodType: HabitPeriodType = .week,
        targetCount: Int = 3,
        status: HabitStatus = .active,
        sortOrder: Int = 0,
        createdAt: Date = Date(),
        logs: [HabitLog] = []
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.iconName = iconName
        self.colorHex = colorHex
        self.periodType = periodType.rawValue
        self.targetCount = max(1, targetCount)
        self.status = status.rawValue
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.logs = logs
    }

    var period: HabitPeriodType {
        get { HabitPeriodType(rawValue: periodType) ?? .week }
        set { periodType = newValue.rawValue }
    }

    var habitStatus: HabitStatus {
        get { HabitStatus(rawValue: status) ?? .active }
        set { status = newValue.rawValue }
    }

    var safeLogs: [HabitLog] {
        logs ?? []
    }

    var themeColor: Color {
        Color(hex: colorHex)
    }
}
