import Cocoa
import FinderSync

/// Finder Sync 扩展：为 Finder 的容器菜单和项目菜单提供路径复制动作。
final class FinderSync: FIFinderSync {
    private let controller = FIFinderSyncController.default()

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
            return makeMenu(
                title: "复制路径",
                action: #selector(copyCurrentDirectoryPath(_:))
            )

        case .contextualMenuForItems:
            guard let selectedURLs = controller.selectedItemURLs(), !selectedURLs.isEmpty else {
                return nil
            }

            return makeMenu(
                title: "复制路径",
                action: #selector(copySelectedPaths(_:))
            )

        case .contextualMenuForSidebar:
            guard controller.targetedURL() != nil else {
                return nil
            }
            return makeMenu(
                title: "复制路径",
                action: #selector(copyCurrentDirectoryPath(_:))
            )

        case .toolbarItemMenu:
            return nil

        @unknown default:
            return nil
        }
    }

    /// 创建 Finder Sync 允许使用的普通菜单项。
    private func makeMenu(title: String, action: Selector) -> NSMenu {
        let menu = NSMenu(title: "")
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        menu.addItem(item)
        return menu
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
