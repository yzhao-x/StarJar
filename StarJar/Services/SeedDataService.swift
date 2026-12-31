import Foundation
import SwiftData

enum SeedDataService {
    /// 首次启动幂等写入：分别检测习惯表与愿望分类表，互不干扰。
    @MainActor
    static func seedIfNeeded(in context: ModelContext) {
        seedHabitsIfNeeded(in: context)
        seedWishlistCategoriesIfNeeded(in: context)
    }

    @MainActor
    private static func seedHabitsIfNeeded(in context: ModelContext) {
        let descriptor = FetchDescriptor<Habit>()
        let existingCount = (try? context.fetchCount(descriptor)) ?? 0
        guard existingCount == 0 else { return }

        let now = Date()
        let presets: [Habit] = [
            Habit(
                title: "通勤输入",
                subtitle: "听英语/看书",
                iconName: "headphones",
                colorHex: "#4F7CAC",
                periodType: .week,
                targetCount: 3,
                status: .active,
                sortOrder: 0,
                createdAt: now
            ),
            Habit(
                title: "身体底盘",
                subtitle: "拉伸/核心活动",
                iconName: "figure.flexibility",
                colorHex: "#4A9D7C",
                periodType: .week,
                targetCount: 2,
                status: .active,
                sortOrder: 1,
                createdAt: now
            ),
            Habit(
                title: "吉他",
                subtitle: "当季爱好",
                iconName: "guitars",
                colorHex: "#D98A3C",
                periodType: .month,
                targetCount: 4,
                status: .active,
                sortOrder: 2,
                createdAt: now
            ),
            Habit(
                title: "钢琴",
                subtitle: "候补爱好",
                iconName: "pianokeys",
                colorHex: "#8471B5",
                periodType: .month,
                targetCount: 4,
                status: .dormant,
                sortOrder: 3,
                createdAt: now
            ),
            Habit(
                title: "练字",
                subtitle: "候补爱好",
                iconName: "pencil.and.scribble",
                colorHex: "#3E8E9E",
                periodType: .month,
                targetCount: 4,
                status: .dormant,
                sortOrder: 4,
                createdAt: now
            )
        ]

        for habit in presets {
            context.insert(habit)
        }

        try? context.save()
    }

    @MainActor
    private static func seedWishlistCategoriesIfNeeded(in context: ModelContext) {
        let descriptor = FetchDescriptor<WishlistCategoryModel>()
        let existingCount = (try? context.fetchCount(descriptor)) ?? 0
        guard existingCount == 0 else { return }

        let now = Date()
        let defaults: [WishlistCategoryModel] = [
            WishlistCategoryModel(
                key: "book",
                name: "书籍",
                iconName: "book.closed",
                sortOrder: 0,
                createdAt: now
            ),
            WishlistCategoryModel(
                key: "movie",
                name: "影视",
                iconName: "film",
                sortOrder: 1,
                createdAt: now
            ),
            WishlistCategoryModel(
                key: "game",
                name: "游戏",
                iconName: "gamecontroller",
                sortOrder: 2,
                createdAt: now
            ),
            WishlistCategoryModel(
                key: "place",
                name: "探店去处",
                iconName: "mappin.and.ellipse",
                sortOrder: 3,
                createdAt: now
            ),
            WishlistCategoryModel(
                key: "experience",
                name: "体验",
                iconName: "wand.and.stars",
                sortOrder: 4,
                createdAt: now
            ),
            WishlistCategoryModel(
                key: WishlistCategoryModel.fallbackKey,
                name: "其他",
                iconName: "sparkles",
                sortOrder: 5,
                isFallback: true,
                createdAt: now
            )
        ]

        for category in defaults {
            context.insert(category)
        }

        try? context.save()
    }
}
