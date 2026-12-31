import SwiftData
import SwiftUI

struct WishlistCategoryManagerSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: [
        SortDescriptor(\WishlistCategoryModel.sortOrder, order: .forward),
        SortDescriptor(\WishlistCategoryModel.createdAt, order: .forward)
    ])
    private var categories: [WishlistCategoryModel]

    @Query
    private var allItems: [WishlistItem]

    @State private var isShowingNewCategorySheet = false
    @State private var editingCategory: WishlistCategoryModel?
    @State private var categoryPendingDelete: WishlistCategoryModel?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(categories) { category in
                        categoryRow(category)
                    }
                    .onMove(perform: moveCategories)
                } header: {
                    Text("全部类别 (\(categories.count))")
                } footer: {
                    Text("支持拖拽调整筛选栏顺序，点击右侧按钮可改名或更换图标。删除分类时，该分类下已有条目会自动归入「其他」。")
                }
            }
            .navigationTitle("分类管理")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("完成") {
                        dismiss()
                    }
                }

                #if os(iOS)
                ToolbarItem(placement: .automatic) {
                    EditButton()
                }
                #endif

                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isShowingNewCategorySheet = true
                    } label: {
                        Label("新建分类", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $isShowingNewCategorySheet) {
                CategoryEditorFormSheet(
                    nextSortOrder: (categories.map(\.sortOrder).max() ?? -1) + 1
                )
            }
            .sheet(item: $editingCategory) { category in
                CategoryEditorFormSheet(category: category)
            }
            .confirmationDialog(
                "删除分类「\(categoryPendingDelete?.name ?? "")」？",
                isPresented: Binding(
                    get: { categoryPendingDelete != nil },
                    set: { if !$0 { categoryPendingDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("删除分类", role: .destructive) {
                    if let target = categoryPendingDelete {
                        deleteCategory(target)
                    }
                    categoryPendingDelete = nil
                }
                Button("取消", role: .cancel) {
                    categoryPendingDelete = nil
                }
            } message: {
                Text("该分类下已有的愿望条目不会被删除，将自动移至「其他」。")
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 480)
        #endif
    }

    private func categoryRow(_ category: WishlistCategoryModel) -> some View {
        let count = allItems.filter { $0.category == category.key }.count

        return HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color.accentColor.opacity(0.14))
                    .frame(width: 34, height: 34)

                Image(systemName: category.iconName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(category.name)
                        .font(.body.weight(.medium))

                    if category.isFallback {
                        Text("默认兜底")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppTheme.subtleFill))
                    }
                }

                Text("\(count) 条记录")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                editingCategory = category
            } label: {
                Image(systemName: "pencil")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(AppTheme.subtleFill))
            }
            .buttonStyle(.plain)
            .help("编辑名称与图标")

            if !category.isFallback {
                Button {
                    categoryPendingDelete = category
                } label: {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(AppTheme.subtleFill))
                }
                .buttonStyle(.plain)
                .help("删除分类")
            }
        }
        .padding(.vertical, 3)
    }

    private func moveCategories(from source: IndexSet, to destination: Int) {
        var reordered = categories
        reordered.move(fromOffsets: source, toOffset: destination)
        for (index, item) in reordered.enumerated() {
            item.sortOrder = index
        }
        try? modelContext.save()
        FeedbackService.subtleTap()
    }

    private func deleteCategory(_ category: WishlistCategoryModel) {
        guard !category.isFallback else { return }
        let fallbackKey = categories.first(where: \.isFallback)?.key ?? WishlistCategoryModel.fallbackKey
        for item in allItems where item.category == category.key {
            item.category = fallbackKey
        }
        modelContext.delete(category)
        try? modelContext.save()
        FeedbackService.subtleTap()
    }
}

struct CategoryEditorFormSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let category: WishlistCategoryModel?
    let nextSortOrder: Int
    var onCreated: ((WishlistCategoryModel) -> Void)? = nil

    @State private var name: String
    @State private var iconName: String

    private let iconColumns = [GridItem(.adaptive(minimum: 40), spacing: 10)]

    init(
        category: WishlistCategoryModel? = nil,
        nextSortOrder: Int = 0,
        onCreated: ((WishlistCategoryModel) -> Void)? = nil
    ) {
        self.category = category
        self.nextSortOrder = nextSortOrder
        self.onCreated = onCreated
        _name = State(initialValue: category?.name ?? "")
        _iconName = State(initialValue: category?.iconName ?? "sparkles")
    }

    private var isEditing: Bool { category != nil }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("分类名称") {
                    TextField("名称", text: $name, prompt: Text("例如：播客、展览、想买好物"))
                }

                Section("图标") {
                    LazyVGrid(columns: iconColumns, spacing: 10) {
                        ForEach(WishlistCategoryModel.curatedSymbols, id: \.self) { symbol in
                            let isSelected = iconName == symbol
                            Button {
                                iconName = symbol
                                FeedbackService.subtleTap()
                            } label: {
                                Image(systemName: symbol)
                                    .font(.system(size: 17, weight: .medium))
                                    .foregroundStyle(isSelected ? .white : .primary)
                                    .frame(width: 40, height: 40)
                                    .background {
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(isSelected ? Color.accentColor : AppTheme.subtleFill)
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "编辑分类" : "新建分类")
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
                    .disabled(trimmedName.isEmpty)
                    .fontWeight(.semibold)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 380)
        #endif
    }

    private func save() {
        let cleanName = trimmedName
        guard !cleanName.isEmpty else { return }

        if let category {
            category.name = cleanName
            category.iconName = iconName
            try? modelContext.save()
        } else {
            let created = WishlistCategoryModel(
                key: "custom_\(UUID().uuidString.prefix(8))",
                name: cleanName,
                iconName: iconName,
                sortOrder: nextSortOrder,
                isFallback: false
            )
            modelContext.insert(created)
            try? modelContext.save()
            onCreated?(created)
        }

        FeedbackService.successNotification()
        dismiss()
    }
}
