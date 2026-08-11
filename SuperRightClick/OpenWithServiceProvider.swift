import AppKit
import os.log

/// 通过 macOS Services 接收 Finder 提供的文件 URL，并交给候选应用打开。
final class OpenWithServiceProvider: NSObject {
    private let logger = Logger(
        subsystem: "com.zqxsober.SuperRightClick",
        category: "OpenWithService"
    )

    /// Services 的固定入口，文件 URL 由系统以服务请求的形式交给宿主 App。
    @objc(openWithService:userData:error:)
    func openWithService(
        _ pasteboard: NSPasteboard,
        userData: String?,
        error: AutoreleasingUnsafeMutablePointer<NSString?>
    ) {
        let bundleIdentifierType = NSPasteboard.PasteboardType(
            rawValue: OpenWithService.bundleIdentifierPasteboardType
        )
        guard let bundleIdentifier = pasteboard.string(forType: bundleIdentifierType),
              !bundleIdentifier.isEmpty else {
            reportError("没有收到候选应用标识", to: error)
            return
        }

        let readingOptions: [NSPasteboard.ReadingOptionKey: Any] = [
            .urlReadingFileURLsOnly: true
        ]
        let objects = pasteboard.readObjects(
            forClasses: [NSURL.self],
            options: readingOptions
        ) ?? []
        let urls = objects.compactMap { object -> URL? in
            guard let url = object as? NSURL else {
                return nil
            }
            return url as URL
        }

        guard !urls.isEmpty else {
            reportError("没有收到 Finder 文件路径", to: error)
            return
        }

        guard let applicationURL = NSWorkspace.shared.urlForApplication(
            withBundleIdentifier: bundleIdentifier
        ) else {
            reportError("候选应用未安装: \(bundleIdentifier)", to: error)
            return
        }

        if let serviceName = OpenWithService.systemServiceName(
            for: bundleIdentifier,
            applicationURL: applicationURL
        ) {
            let serviceURLs = OpenWithService.terminalDirectories(for: urls)
            if !OpenWithService.performSystemService(serviceName, with: serviceURLs) {
                reportError("调用系统打开服务失败: \(serviceName)", to: error)
            }
            return
        }

        let scopedURLs = urls.filter { $0.startAccessingSecurityScopedResource() }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.open(
            urls,
            withApplicationAt: applicationURL,
            configuration: configuration
        ) { _, openError in
            scopedURLs.forEach { $0.stopAccessingSecurityScopedResource() }
            if let openError {
                self.logger.error(
                    "服务打开候选应用失败，应用: \(bundleIdentifier, privacy: .public)，错误: \(openError.localizedDescription, privacy: .public)"
                )
            }
        }
    }

    /// 将服务失败原因反馈给 macOS，并记录到统一日志。
    private func reportError(
        _ message: String,
        to error: AutoreleasingUnsafeMutablePointer<NSString?>
    ) {
        error.pointee = message as NSString
        logger.error("服务请求失败: \(message, privacy: .public)")
    }
}
