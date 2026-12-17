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
                .preferredColorScheme(.light)
        }
    }
}
