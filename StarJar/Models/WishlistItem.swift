import Foundation
import SwiftData

enum WishlistCategory: String, CaseIterable, Identifiable, Codable {
    case movie
    case book
    case other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .movie: return "电影"
        case .book: return "书籍"
        case .other: return "其他"
        }
    }

    var systemImage: String {
        switch self {
        case .movie: return "film"
        case .book: return "book.closed"
        case .other: return "sparkles"
        }
    }
}

@Model
final class WishlistItem {
    var id: UUID = UUID()
    var title: String = ""
    var category: String = WishlistCategory.book.rawValue
    var isCompleted: Bool = false
    var completedAt: Date?
    var note: String = ""
    var createdAt: Date = Date()

    init(
        id: UUID = UUID(),
        title: String,
        categoryKey: String = WishlistCategory.book.rawValue,
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        note: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.category = categoryKey
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.note = note
        self.createdAt = createdAt
    }

    convenience init(
        id: UUID = UUID(),
        title: String,
        category: WishlistCategory,
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        note: String = "",
        createdAt: Date = Date()
    ) {
        self.init(
            id: id,
            title: title,
            categoryKey: category.rawValue,
            isCompleted: isCompleted,
            completedAt: completedAt,
            note: note,
            createdAt: createdAt
        )
    }

    var itemCategory: WishlistCategory {
        get { WishlistCategory(rawValue: category) ?? .other }
        set { category = newValue.rawValue }
    }
}
