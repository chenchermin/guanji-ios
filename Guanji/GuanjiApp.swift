import SwiftUI

@main
struct GuanjiApp: App {
    @StateObject private var store = Store.shared
    init() {
        // 全局导航/栏样式
        UINavigationBar.appearance().tintColor = UIColor(Color.cinnabar)
    }
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                // 跟随系统外观：浅色「宣纸」/ 深色「夜读」，可在设置中覆盖
                .preferredColorScheme(store.colorScheme)
        }
    }
}
