import SwiftData
import SwiftUI

struct WishlistView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor(\WishlistItem.createdAt, order: .reverse)])
    private var allItems: [WishlistItem]

    @Query(sort: [
        SortDescriptor(\WishlistCategoryModel.sortOrder, order: .forward),
        SortDescriptor(\WishlistCategoryModel.createdAt, order: .forward)
    ])
    private var categories: [WishlistCategoryModel]

    @AppStorage("wishlist.headerTitle") private var customHeaderTitle: String = ""
    @AppStorage("wishlist.headerSubtitle") private var customHeaderSubtitle: String = ""

    /// `nil` 表示「全部」；否则为对应 `WishlistCategoryModel.key`
    @State private var selectedCategoryKey: String? = nil
    @State private var isCompletedExpanded = false
    @State private var isShowingNewItemSheet = false
    @State private var isShowingHeaderEditor = false
    @State private var isShowingCategoryManager = false
    @State private var editingItem: WishlistItem?

    private let calculator = HabitStatsCalculator()

    private var currentYear: Int {
        calculator.yearNumber(for: Date())
    }

    private var defaultHeaderTitle: String {
        "\(currentYear)年书影愿望"
    }

    private var defaultHeaderSubtitle: String {
        "慢慢看，慢慢读，把喜欢的事放进罐子里"
    }

    private var displayHeaderTitle: String {
        let trimmed = customHeaderTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? defaultHeaderTitle : trimmed
    }

    private var displayHeaderSubtitle: String {
        let trimmed = customHeaderSubtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? defaultHeaderSubtitle : trimmed
    }

    private var categoryByKey: [String: WishlistCategoryModel] {
        Dictionary(uniqueKeysWithValues: categories.map { ($0.key, $0) })
    }

    private var completedThisYearCount: Int {
        let cal = calculator.calendar
        let now = Date()
        return allItems.filter { item in
            guard item.isCompleted, let completedAt = item.completedAt else { return false }
            return cal.isDate(completedAt, equalTo: now, toGranularity: .year)
        }.count
    }

    private var filteredItems: [WishlistItem] {
        guard let key = selectedCategoryKey else {
            return allItems
        }
        return allItems.filter { $0.category == key }
    }

    private var pendingItems: [WishlistItem] {
        filteredItems.filter { !$0.isCompleted }
    }

    private var completedItems: [WishlistItem] {
        filteredItems
            .filter { $0.isCompleted }
            .sorted { ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt) }
    }

    private var defaultCategoryKeyForNewItem: String {
        if let selectedCategoryKey, categoryByKey[selectedCategoryKey] != nil {
            return selectedCategoryKey
        }
        return categories.first?.key ?? "book"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.cardSpacing) {
                yearlySummaryCard
                categoryFilterBar

                if pendingItems.isEmpty && completedItems.isEmpty {
                    emptyWishlistView
                } else {
                    if !pendingItems.isEmpty {
                        VStack(spacing: 10) {
                            ForEach(pendingItems) { item in
                                let meta = resolveCategoryMeta(for: item.category)
                                WishlistRowView(
                                    item: item,
                                    categoryName: meta.name,
                                    categoryIcon: meta.icon,
                                    onToggleComplete: { toggleCompletion(item) },
                                    onEdit: { editingItem = item },
                                    onDelete: { deleteItem(item) }
                                )
                            }
                        }
                    } else {
                        Text("当前分类下没有待完成项目")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 24)
                            .background {
                                RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                                    .fill(AppTheme.cardBackground)
                            }
                    }

                    if !completedItems.isEmpty {
                        completedSection
                    }
                }
            }
            .padding(.horizontal, AppTheme.horizontalPadding)
            .padding(.top, 10)
            .padding(.bottom, 32)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(AppTheme.canvasBackground.ignoresSafeArea())
        .navigationTitle("书影单")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    isShowingCategoryManager = true
                } label: {
                    Label("分类管理", systemImage: "tag")
                }
                .help("管理预设与自定义分类")
            }

            ToolbarItem(placement: .primaryAction) {
                Button {
                    isShowingNewItemSheet = true
                } label: {
                    Label("新增愿望", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isShowingNewItemSheet) {
            WishlistEditorSheet(defaultCategoryKey: defaultCategoryKeyForNewItem)
        }
        .sheet(item: $editingItem) { item in
            WishlistEditorSheet(item: item)
        }
        .sheet(isPresented: $isShowingHeaderEditor) {
            WishlistHeaderEditorSheet(
                title: $customHeaderTitle,
                subtitle: $customHeaderSubtitle,
                defaultTitle: defaultHeaderTitle,
                defaultSubtitle: defaultHeaderSubtitle
            )
        }
        .sheet(isPresented: $isShowingCategoryManager) {
            WishlistCategoryManagerSheet()
        }
        .onChange(of: categories.map(\.key)) { _, newKeys in
            if let key = selectedCategoryKey, !newKeys.contains(key) {
                selectedCategoryKey = nil
            }
        }
    }

    // MARK: - 顶部年度完成统计卡片

    private var yearlySummaryCard: some View {
        HStack(alignment: .center, spacing: 16) {
            Button {
                isShowingHeaderEditor = true
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(displayHeaderTitle)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.primary)

                        Image(systemName: "pencil")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary.opacity(0.75))
                    }

                    Text(displayHeaderSubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("点击自定义标题与副标题")

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(completedThisYearCount)")
                        .font(.system(size: 32, weight: .bold, design: .rounded).monospacedDigit())
                        .contentTransition(.numericText())
                    Text("项")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                Text("今年已完成")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background {
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .fill(AppTheme.cardBackground)
                .overlay {
                    RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                        .strokeBorder(AppTheme.subtleBorder, lineWidth: 1)
                }
        }
    }

    // MARK: - 动态分类筛选条（含预设 + 自定义 + 管理入口）

    private var categoryFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "全部", systemImage: nil, isSelected: selectedCategoryKey == nil) {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectedCategoryKey = nil
                    }
                    FeedbackService.subtleTap()
                }

                ForEach(categories) { category in
                    filterChip(
                        title: category.name,
                        systemImage: category.iconName,
                        isSelected: selectedCategoryKey == category.key
                    ) {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selectedCategoryKey = category.key
                        }
                        FeedbackService.subtleTap()
                    }
                }

                Button {
                    isShowingCategoryManager = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.caption)
                        Text("管理")
                            .font(.caption.weight(.medium))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background {
                        Capsule()
                            .strokeBorder(AppTheme.subtleBorder, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    }
                    .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func filterChip(
        title: String,
        systemImage: String?,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.caption)
                }
                Text(title)
                    .font(.subheadline.weight(.medium))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background {
                Capsule()
                    .fill(isSelected ? Color.accentColor : AppTheme.cardBackground)
                    .overlay {
                        if !isSelected {
                            Capsule()
                                .strokeBorder(AppTheme.subtleBorder, lineWidth: 1)
                        }
                    }
            }
            .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 底部可折叠已完成区

    private var completedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                    isCompletedExpanded.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isCompletedExpanded ? 90 : 0))

                    Text("已完成")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Text("\(completedItems.count)")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(AppTheme.subtleFill))

                    Spacer()
                }
                .padding(.vertical, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isCompletedExpanded {
                VStack(spacing: 10) {
                    ForEach(completedItems) { item in
                        let meta = resolveCategoryMeta(for: item.category)
                        WishlistRowView(
                            item: item,
                            categoryName: meta.name,
                            categoryIcon: meta.icon,
                            onToggleComplete: { toggleCompletion(item) },
                            onEdit: { editingItem = item },
                            onDelete: { deleteItem(item) }
                        )
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.top, 6)
    }

    private var emptyWishlistView: some View {
        VStack(spacing: 12) {
            Image(systemName: "books.vertical")
                .font(.system(size: 34))
                .foregroundStyle(.secondary)

            Text("愿望罐还是空的")
                .font(.headline)

            Text("随手记下想读的书、想看的影视、想玩的游戏、想探的店或想体验的小事。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("添加第一条愿望") {
                isShowingNewItemSheet = true
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
        .padding(.horizontal, 24)
        .background {
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .fill(AppTheme.cardBackground)
        }
    }

    // MARK: - 数据操作

    private func resolveCategoryMeta(for key: String) -> (name: String, icon: String) {
        if let matched = categoryByKey[key] {
            return (matched.name, matched.iconName)
        }
        if let legacy = WishlistCategory(rawValue: key) {
            return (legacy.label, legacy.systemImage)
        }
        return ("其他", "sparkles")
    }

    private func toggleCompletion(_ item: WishlistItem) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
            item.isCompleted.toggle()
            item.completedAt = item.isCompleted ? Date() : nil
        }
        try? modelContext.save()
        if item.isCompleted {
            FeedbackService.successNotification()
        } else {
            FeedbackService.subtleTap()
        }
    }

    private func deleteItem(_ item: WishlistItem) {
        withAnimation {
            modelContext.delete(item)
        }
        try? modelContext.save()
        FeedbackService.subtleTap()
    }
}

private struct WishlistHeaderEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var title: String
    @Binding var subtitle: String
    let defaultTitle: String
    let defaultSubtitle: String

    @State private var draftTitle: String
    @State private var draftSubtitle: String

    init(
        title: Binding<String>,
        subtitle: Binding<String>,
        defaultTitle: String,
        defaultSubtitle: String
    ) {
        _title = title
        _subtitle = subtitle
        self.defaultTitle = defaultTitle
        self.defaultSubtitle = defaultSubtitle
        _draftTitle = State(initialValue: title.wrappedValue)
        _draftSubtitle = State(initialValue: subtitle.wrappedValue)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("卡片文案") {
                    TextField("标题", text: $draftTitle, prompt: Text(defaultTitle))
                    TextField("副标题", text: $draftSubtitle, prompt: Text(defaultSubtitle), axis: .vertical)
                        .lineLimit(2...4)
                }

                Section {
                    Button("恢复默认文案") {
                        draftTitle = ""
                        draftSubtitle = ""
                    }
                    .foregroundStyle(.secondary)
                } footer: {
                    Text("留空时会自动显示默认文案（\(defaultTitle)）。")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("自定义书影单标题")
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
                        title = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                        subtitle = draftSubtitle.trimmingCharacters(in: .whitespacesAndNewlines)
                        FeedbackService.successNotification()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 270)
        #endif
    }
}
