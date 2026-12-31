import Foundation
import SwiftData

@Model
final class HabitLog {
    var id: UUID = UUID()
    var timestamp: Date = Date()
    var note: String = ""
    var habit: Habit?

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        note: String = "",
        habit: Habit? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.note = note
        self.habit = habit
    }
}
