import SwiftUI

/// Super Right Click 的宿主应用，负责展示扩展状态并提供设置入口。
@main
struct SuperRightClickApp: App {
    var body: some Scene {
        WindowGroup("Super Right Click") {
            ContentView()
        }
        .defaultSize(width: 520, height: 390)
        .windowResizability(.contentSize)
    }
}
