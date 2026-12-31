import SwiftData
import SwiftUI

struct HabitEditorSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let habit: Habit?
    let nextSortOrder: Int
    var onDelete: (() -> Void)? = nil

    @State private var title: String
    @State private var subtitle: String
    @State private var iconName: String
    @State private var colorHex: String
    @State private var periodType: HabitPeriodType
    @State private var targetCount: Int
    @State private var status: HabitStatus
    @State private var isShowingDeleteConfirmation = false

    init(habit: Habit? = nil, nextSortOrder: Int = 0, onDelete: (() -> Void)? = nil) {
        self.habit = habit
        self.nextSortOrder = nextSortOrder
        self.onDelete = onDelete

        _title = State(initialValue: habit?.title ?? "")
        _subtitle = State(initialValue: habit?.subtitle ?? "")
        _iconName = State(initialValue: habit?.iconName ?? "star.fill")
        _colorHex = State(initialValue: habit?.colorHex ?? HabitColorPreset.all[0].hex)
        _periodType = State(initialValue: habit?.period ?? .week)
        _targetCount = State(initialValue: habit?.targetCount ?? 3)
        _status = State(initialValue: habit?.habitStatus ?? .active)
    }

    private var isEditing: Bool { habit != nil }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var accentColor: Color {
        Color(hex: colorHex)
    }

    var body: some View {
        NavigationStack {
            Form {
                // 实时徽章预览
                Section {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(accentColor.opacity(0.16))
                                .frame(width: 48, height: 48)

                            Image(systemName: iconName)
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(accentColor)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text(trimmedTitle.isEmpty ? "习惯名称" : trimmedTitle)
                                .font(.headline)
                                .foregroundStyle(trimmedTitle.isEmpty ? .secondary : .primary)

                            Text("\(periodType.label)保底 \(targetCount) 次 · \(status.label)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()
                    }
                    .padding(.vertical, 4)
                }

                Section("基本信息") {
                    TextField("名称", text: $title, prompt: Text("例如：晨间阅读"))
                    TextField("副标题", text: $subtitle, prompt: Text("可选，例如：每天 15 分钟"))
                }

                Section("节奏与保底") {
                    Picker("周期类型", selection: $periodType) {
                        ForEach(HabitPeriodType.allCases) { type in
                            Text(type.label).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)

                    Stepper(value: $targetCount, in: 1...31) {
                        HStack {
                            Text("保底次数")
                            Spacer()
                            Text("\(periodType.label) \(targetCount) 次")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }

                    Picker("状态", selection: $status) {
                        ForEach(HabitStatus.allCases) { item in
                            Text(item.label).tag(item)
                        }
                    }
                }

                Section("主题色") {
                    ColorPalettePicker(selectedHex: $colorHex)
                }

                Section("图标") {
                    SymbolIconPicker(selectedIcon: $iconName, accentColor: accentColor)
                }

                if isEditing {
                    Section {
                        Button("删除此习惯及全部记录", role: .destructive) {
                            isShowingDeleteConfirmation = true
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "编辑习惯" : "新建习惯")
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
                    .disabled(trimmedTitle.isEmpty)
                    .fontWeight(.semibold)
                }
            }
            .confirmationDialog(
                "确定要删除「\(habit?.title ?? "")」吗？",
                isPresented: $isShowingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("删除习惯与历史记录", role: .destructive) {
                    deleteHabit()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("若只是暂时不做，建议改为「休眠」或「归档」以保留正向记录。")
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 580)
        #endif
    }

    private func save() {
        let cleanTitle = trimmedTitle
        let cleanSubtitle = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { return }

        if let habit {
            habit.title = cleanTitle
            habit.subtitle = cleanSubtitle
            habit.iconName = iconName
            habit.colorHex = colorHex
            habit.period = periodType
            habit.targetCount = targetCount
            habit.habitStatus = status
        } else {
            let created = Habit(
                title: cleanTitle,
                subtitle: cleanSubtitle,
                iconName: iconName,
                colorHex: colorHex,
                periodType: periodType,
                targetCount: targetCount,
                status: status,
                sortOrder: nextSortOrder
            )
            modelContext.insert(created)
        }

        try? modelContext.save()
        FeedbackService.successNotification()
        dismiss()
    }

    private func deleteHabit() {
        guard let habit else { return }
        modelContext.delete(habit)
        try? modelContext.save()
        dismiss()
        onDelete?()
    }
}
