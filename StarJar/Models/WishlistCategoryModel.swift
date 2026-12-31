import Foundation
import SwiftData

@Model
final class WishlistCategoryModel {
    var id: UUID = UUID()
    var key: String = UUID().uuidString
    var name: String = ""
    var iconName: String = "sparkles"
    var sortOrder: Int = 0
    var isFallback: Bool = false
    var createdAt: Date = Date()

    init(
        id: UUID = UUID(),
        key: String = UUID().uuidString,
        name: String,
        iconName: String = "sparkles",
        sortOrder: Int = 0,
        isFallback: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.key = key
        self.name = name
        self.iconName = iconName
        self.sortOrder = sortOrder
        self.isFallback = isFallback
        self.createdAt = createdAt
    }

    static let fallbackKey = "other"

    static let curatedSymbols: [String] = [
        "book.closed", "film", "tv", "gamecontroller",
        "headphones", "music.note", "mappin.and.ellipse", "fork.knife",
        "cup.and.saucer", "airplane", "ticket", "theatermasks",
        "paintpalette", "camera", "bag", "gift",
        "wand.and.stars", "sparkles", "star", "heart",
        "leaf", "bicycle", "tent", "bookmark"
    ]
}
