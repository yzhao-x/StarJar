import SwiftData
import SwiftUI

struct BackfillLogSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let habit: Habit
    let existingLog: HabitLog?

    @State private var timestamp: Date
    @State private var note: String

    init(habit: Habit, existingLog: HabitLog) {
        self.habit = habit
        self.existingLog = existingLog
        _timestamp = State(initialValue: existingLog.timestamp)
        _note = State(initialValue: existingLog.note)
    }

    init(habit: Habit, initialDate: Date = Date()) {
        self.habit = habit
        self.existingLog = nil
        _timestamp = State(initialValue: min(initialDate, Date()))
        _note = State(initialValue: "")
    }

    private var isEditing: Bool { existingLog != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("习惯") {
                    HStack(spacing: 10) {
                        Image(systemName: habit.iconName)
                            .foregroundStyle(habit.themeColor)
                        Text(habit.title)
                            .font(.headline)
                    }
                }

                Section("记录时间") {
                    DatePicker(
                        "日期与时间",
                        selection: $timestamp,
                        in: ...Date(),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                }

                Section("备注（可选）") {
                    TextField("备注", text: $note, prompt: Text("记一句这次的感受、书名或小进展..."), axis: .vertical)
                        .lineLimit(3...6)
                }

                if isEditing {
                    Section {
                        Button("删除此记录", role: .destructive) {
                            deleteExisting()
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "编辑记录" : "补录记录")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        save()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 340)
        #endif
    }

    private func save() {
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)

        if let existingLog {
            existingLog.timestamp = timestamp
            existingLog.note = trimmedNote
        } else {
            let newLog = HabitLog(timestamp: timestamp, note: trimmedNote, habit: habit)
            modelContext.insert(newLog)
        }

        try? modelContext.save()
        FeedbackService.checkInImpact()
        dismiss()
    }

    private func deleteExisting() {
        guard let existingLog else { return }
        modelContext.delete(existingLog)
        try? modelContext.save()
        FeedbackService.subtleTap()
        dismiss()
    }
}
