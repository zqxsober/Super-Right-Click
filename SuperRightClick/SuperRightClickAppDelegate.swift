import AppKit

/// 注册宿主 App 的 macOS Services 服务入口。
final class SuperRightClickAppDelegate: NSObject, NSApplicationDelegate {
    private let serviceProvider = OpenWithServiceProvider()

    /// App 启动完成后注册服务提供者，并刷新系统服务目录。
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = serviceProvider
        NSUpdateDynamicServices()
    }
}
