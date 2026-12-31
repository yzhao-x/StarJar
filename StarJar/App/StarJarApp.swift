import SwiftData
import SwiftUI

@main
struct StarJarApp: App {
    let modelContainer: ModelContainer

    init() {
        let schema = Schema([
            Habit.self,
            HabitLog.self,
            WishlistItem.self,
            WishlistCategoryModel.self
        ])
        // 显式关闭 CloudKit（本地持久化），模型结构已保持 CloudKit 兼容，后续切换为 .automatic 即可接入
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
        )

        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            SeedDataService.seedIfNeeded(in: container.mainContext)
            self.modelContainer = container
        } catch {
            fatalError("无法初始化 SwiftData ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(modelContainer)
        #if os(macOS)
        .defaultSize(width: 920, height: 680)
        #endif
    }
}
