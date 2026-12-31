import SwiftData
import SwiftUI

struct WishlistEditorSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: [
        SortDescriptor(\WishlistCategoryModel.sortOrder, order: .forward),
        SortDescriptor(\WishlistCategoryModel.createdAt, order: .forward)
    ])
    private var categories: [WishlistCategoryModel]

    let item: WishlistItem?

    @State private var title: String
    @State private var selectedCategoryKey: String
    @State private var note: String
    @State private var isShowingQuickAddCategory = false

    private let categoryColumns = [GridItem(.adaptive(minimum: 88), spacing: 8)]

    init(item: WishlistItem? = nil, defaultCategoryKey: String = "book") {
        self.item = item
        _title = State(initialValue: item?.title ?? "")
        _selectedCategoryKey = State(initialValue: item?.category ?? defaultCategoryKey)
        _note = State(initialValue: item?.note ?? "")
    }

    private var isEditing: Bool { item != nil }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("内容") {
                    TextField("名称", text: $title, prompt: Text("书名、片名、游戏、想去的地方或心愿"))
                }

                Section {
                    LazyVGrid(columns: categoryColumns, alignment: .leading, spacing: 8) {
                        ForEach(categories) { category in
                            let isSelected = selectedCategoryKey == category.key
                            Button {
                                selectedCategoryKey = category.key
                                FeedbackService.subtleTap()
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: category.iconName)
                                        .font(.caption)
                                    Text(category.name)
                                        .font(.caption.weight(.medium))
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(isSelected ? Color.accentColor : AppTheme.subtleFill)
                                }
                                .foregroundStyle(isSelected ? .white : .primary)
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            isShowingQuickAddCategory = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "plus")
                                    .font(.caption)
                                Text("新分类")
                                    .font(.caption.weight(.medium))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(AppTheme.subtleBorder, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            }
                            .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("分类")
                }

                Section("备注（可选）") {
                    TextField("备注", text: $note, prompt: Text("推荐来源、作者/导演、地址或体验后的短评..."), axis: .vertical)
                        .lineLimit(3...6)
                }

                if isEditing {
                    Section {
                        Button("删除此条目", role: .destructive) {
                            deleteItem()
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "编辑愿望" : "新增愿望")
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
            .sheet(isPresented: $isShowingQuickAddCategory) {
                CategoryEditorFormSheet(
                    nextSortOrder: (categories.map(\.sortOrder).max() ?? -1) + 1,
                    onCreated: { created in
                        selectedCategoryKey = created.key
                    }
                )
            }
            .onAppear {
                if !categories.isEmpty, !categories.contains(where: { $0.key == selectedCategoryKey }) {
                    selectedCategoryKey = categories.first?.key ?? WishlistCategoryModel.fallbackKey
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 420)
        #endif
    }

    private func save() {
        let cleanTitle = trimmedTitle
        let cleanNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { return }

        if let item {
            item.title = cleanTitle
            item.category = selectedCategoryKey
            item.note = cleanNote
        } else {
            let newItem = WishlistItem(
                title: cleanTitle,
                categoryKey: selectedCategoryKey,
                note: cleanNote
            )
            modelContext.insert(newItem)
        }

        try? modelContext.save()
        FeedbackService.successNotification()
        dismiss()
    }

    private func deleteItem() {
        guard let item else { return }
        modelContext.delete(item)
        try? modelContext.save()
        FeedbackService.subtleTap()
        dismiss()
    }
}
