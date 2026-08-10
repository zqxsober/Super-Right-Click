import Cocoa
import FinderSync
import os.log

/// Finder Sync 扩展：为 Finder 的容器菜单和项目菜单提供路径复制动作。
final class FinderSync: FIFinderSync {
    private let controller = FIFinderSyncController.default()
    private static let hostApplicationBundleIdentifier = "com.zqxsober.SuperRightClick"
    private static let menuIconSize = NSSize(width: 16, height: 16)
    private static let logger = Logger(
        subsystem: "com.zqxsober.SuperRightClick",
        category: "FinderSync"
    )

    /// 缓存候选应用的 URL 和菜单图标，避免每次右键都重复查询 Launch Services。
    private static let applicationMetadataCache = NSCache<NSString, ApplicationMenuMetadata>()

    private final class ApplicationMenuMetadata: NSObject {
        let applicationURL: URL
        let icon: NSImage
        let expiresAt: Date

        init(applicationURL: URL, icon: NSImage) {
            self.applicationURL = applicationURL
            self.icon = icon
            self.expiresAt = Date().addingTimeInterval(30)
        }
    }

    /// 复用系统复制文稿图标，保持 Finder 菜单风格并避免额外图片资源。
    private static let copyPathIcon: NSImage? = {
        let image = NSImage(
            systemSymbolName: "doc.on.doc",
            accessibilityDescription: "复制路径"
        )
        image?.isTemplate = true
        return image
    }()

    /// 从嵌套的宿主 App 读取品牌图标，避免在 Finder 扩展内重复打包图标资源。
    private static let brandIcon: NSImage? = {
        guard let applicationURL = hostApplicationURL else {
            return nil
        }
        return menuIcon(for: NSWorkspace.shared.icon(forFile: applicationURL.path))
    }()

    override init() {
        super.init()

        // 这里只声明菜单覆盖范围，不会递归扫描根目录或读取目录内容。
        // 扩展本身保持事件驱动：只有 Finder 请求菜单或用户点击菜单时才执行工作。
        controller.directoryURLs = [URL(fileURLWithPath: "/")]
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        switch menuKind {
        case .contextualMenuForContainer:
            guard controller.targetedURL() != nil else {
                return nil
            }
            return makeMenu(pathAction: #selector(copyCurrentDirectoryPath(_:)))

        case .contextualMenuForItems:
            guard let selectedURLs = controller.selectedItemURLs(), !selectedURLs.isEmpty else {
                return nil
            }

            return makeMenu(pathAction: #selector(copySelectedPaths(_:)))

        case .contextualMenuForSidebar:
            guard controller.targetedURL() != nil else {
                return nil
            }
            return makeMenu(pathAction: #selector(copyCurrentDirectoryPath(_:)))

        case .toolbarItemMenu:
            return nil

        @unknown default:
            return nil
        }
    }

    /// 创建复制路径菜单和“打开于”二级菜单。
    private func makeMenu(pathAction: Selector) -> NSMenu {
        let menu = NSMenu(title: "")
        let copyItem = NSMenuItem(
            title: "复制路径",
            action: pathAction,
            keyEquivalent: ""
        )
        copyItem.image = Self.copyPathIcon
        copyItem.target = self
        menu.addItem(copyItem)

        let openWithItem = NSMenuItem(title: "打开于", action: nil, keyEquivalent: "")
        openWithItem.image = Self.brandIcon
        openWithItem.submenu = makeOpenWithSubmenu()
        menu.addItem(openWithItem)
        return menu
    }

    /// 构造“打开于”二级菜单，候选应用由宿主应用配置。
    private func makeOpenWithSubmenu() -> NSMenu {
        let submenu = NSMenu(title: "打开于")
        let candidates = OpenWithStore.load()

        if candidates.isEmpty {
            let emptyItem = NSMenuItem(
                title: "请在 Super Right Click 中添加应用",
                action: nil,
                keyEquivalent: ""
            )
            emptyItem.isEnabled = false
            submenu.addItem(emptyItem)
            return submenu
        }

        for (candidateIndex, candidate) in candidates.enumerated() {
            let item = NSMenuItem(
                title: candidate.menuTitle,
                action: #selector(openWithCandidate(_:)),
                keyEquivalent: ""
            )
            item.target = self
            // Finder 会跨扩展边界复制菜单项，使用标准 tag 传递候选索引。
            item.tag = candidateIndex

            if let metadata = Self.applicationMetadata(
                for: candidate.bundleIdentifier
            ) {
                item.image = metadata.icon
            } else {
                item.isEnabled = false
                item.toolTip = "应用未安装或已移动"
            }

            submenu.addItem(item)
        }

        return submenu
    }

    /// 按短 TTL 缓存应用元数据，应用移动或卸载后最多 30 秒自动刷新。
    private static func applicationMetadata(
        for bundleIdentifier: String
    ) -> ApplicationMenuMetadata? {
        let cacheKey = bundleIdentifier as NSString

        if let cachedMetadata = applicationMetadataCache.object(forKey: cacheKey) {
            if cachedMetadata.expiresAt > Date() {
                return cachedMetadata
            }
            applicationMetadataCache.removeObject(forKey: cacheKey)
        }

        guard let applicationURL = NSWorkspace.shared.urlForApplication(
            withBundleIdentifier: bundleIdentifier
        ) else {
            return nil
        }

        let icon = menuIcon(for: NSWorkspace.shared.icon(forFile: applicationURL.path))
        let metadata = ApplicationMenuMetadata(applicationURL: applicationURL, icon: icon)
        applicationMetadataCache.setObject(metadata, forKey: cacheKey)
        return metadata
    }

    /// 查找当前 Finder 扩展所属的宿主 App，找不到时回退到系统应用注册表。
    private static var hostApplicationURL: URL? {
        let extensionURL = Bundle(for: FinderSync.self).bundleURL
        let embeddedApplicationURL = extensionURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        if embeddedApplicationURL.pathExtension == "app",
           FileManager.default.fileExists(atPath: embeddedApplicationURL.path) {
            return embeddedApplicationURL
        }

        return NSWorkspace.shared.urlForApplication(
            withBundleIdentifier: hostApplicationBundleIdentifier
        )
    }

    /// 将系统应用图标缩放为 Finder 菜单使用的尺寸。
    private static func menuIcon(for image: NSImage) -> NSImage {
        let menuImage = image.copy() as? NSImage ?? image
        menuImage.size = menuIconSize
        menuImage.isTemplate = false
        return menuImage
    }

    /// 复制右键空白区域对应的当前 Finder 目录路径。
    @objc private func copyCurrentDirectoryPath(_ sender: Any?) {
        guard let targetURL = controller.targetedURL() else {
            return
        }
        copyPaths([targetURL])
    }

    /// 复制 Finder 当前选中的文件或文件夹路径。
    @objc private func copySelectedPaths(_ sender: Any?) {
        guard let selectedURLs = controller.selectedItemURLs(), !selectedURLs.isEmpty else {
            return
        }
        copyPaths(selectedURLs)
    }

    /// 使用候选应用打开当前 Finder 目录或选中的项目。
    @objc private func openWithCandidate(_ sender: NSMenuItem) {
        let candidates = OpenWithStore.load()
        guard candidates.indices.contains(sender.tag) else {
            Self.logger.error("找不到打开于候选应用，菜单索引: \(sender.tag, privacy: .public)")
            return
        }

        let candidate = candidates[sender.tag]
        guard let applicationMetadata = Self.applicationMetadata(
            for: candidate.bundleIdentifier
        ) else {
            Self.logger.error(
                "候选应用未安装: \(candidate.bundleIdentifier, privacy: .public)"
            )
            return
        }

        let urls = currentFinderURLs()
        guard !urls.isEmpty else {
            Self.logger.error("打开于动作未获取到 Finder 项目 URL")
            return
        }

        if let serviceName = OpenWithService.systemServiceName(
            for: candidate.bundleIdentifier,
            applicationURL: applicationMetadata.applicationURL
        ) {
            let serviceURLs = OpenWithService.terminalDirectories(for: urls)
            if !OpenWithService.performSystemService(serviceName, with: serviceURLs) {
                Self.logger.error(
                    "调用系统打开服务失败，服务: \(serviceName, privacy: .public)"
                )
            }
            return
        }

        let scopedURLs = urls.filter { $0.startAccessingSecurityScopedResource() }
        Self.logger.info(
            "Finder 项目安全范围访问结果: \(scopedURLs.count, privacy: .public)/\(urls.count, privacy: .public)"
        )
        defer {
            scopedURLs.forEach { $0.stopAccessingSecurityScopedResource() }
        }

        let pasteboardName = NSPasteboard.Name(
            "com.zqxsober.SuperRightClick.OpenWith.\(UUID().uuidString)"
        )
        let pasteboard = NSPasteboard(name: pasteboardName)
        pasteboard.clearContents()

        guard pasteboard.writeObjects(urls as [NSURL]) else {
            Self.logger.error("准备 Finder 服务请求失败")
            return
        }

        let bundleIdentifierType = NSPasteboard.PasteboardType(
            rawValue: OpenWithService.bundleIdentifierPasteboardType
        )
        guard pasteboard.setString(
            candidate.bundleIdentifier,
            forType: bundleIdentifierType
        ) else {
            Self.logger.error("写入候选应用标识失败")
            return
        }

        guard NSPerformService(OpenWithService.menuItemName, pasteboard) else {
            Self.logger.error(
                "调用 Finder 服务失败，应用: \(candidate.bundleIdentifier, privacy: .public)"
            )
            return
        }
    }

    /// 在 Finder 菜单动作执行时重新读取当前项目，避免跨扩展边界传递自定义对象。
    private func currentFinderURLs() -> [URL] {
        if let selectedURLs = controller.selectedItemURLs(), !selectedURLs.isEmpty {
            return selectedURLs
        }

        if let targetedURL = controller.targetedURL() {
            return [targetedURL]
        }

        return []
    }

    /// 将路径写入系统剪贴板，多选项目使用换行分隔。
    private func copyPaths(_ urls: [URL]) {
        let paths = urls.map(\.path).joined(separator: "\n")
        guard !paths.isEmpty else {
            return
        }

        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        _ = pasteboard.setString(paths, forType: .string)
    }
}
