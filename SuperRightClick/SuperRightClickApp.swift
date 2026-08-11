import SwiftUI

/// Super Right Click 的宿主应用，负责展示扩展状态并提供设置入口。
@main
struct SuperRightClickApp: App {
    @NSApplicationDelegateAdaptor(SuperRightClickAppDelegate.self)
    private var appDelegate

    var body: some Scene {
        WindowGroup("Super Right Click") {
            ContentView()
        }
        .defaultSize(width: 640, height: 700)
        .windowResizability(.contentSize)
    }
}
