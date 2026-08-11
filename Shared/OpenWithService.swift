import AppKit

/// Finder 扩展调用宿主 App 服务时使用的固定标识。
enum OpenWithService {
    static let menuItemName = "Super Right Click 打开于"
    static let bundleIdentifierPasteboardType = "com.zqxsober.SuperRightClick.bundleIdentifier"
    static let filenamesPasteboardType = "NSFilenamesPboardType"

    /// 返回候选应用可直接接收 Finder 路径的系统服务名称。
    static func systemServiceName(
        for bundleIdentifier: String,
        applicationURL: URL? = nil
    ) -> String? {
        switch bundleIdentifier {
        case "io.appmakes.otty":
            return "Open in Otty"
        case "com.googlecode.iterm2":
            return "New iTerm2 Tab Here"
        case "fun.tw93.kaku":
            return "New Kaku Tab Here"
        default:
            break
        }

        guard let applicationURL,
              let services = Bundle(url: applicationURL)?.object(
                  forInfoDictionaryKey: "NSServices"
              ) as? [[String: Any]] else {
            return nil
        }

        return services.compactMap { service -> (name: String, score: Int)? in
            guard let menuItem = service["NSMenuItem"] as? [String: Any],
                  let name = menuItem["default"] as? String else {
                return nil
            }

            let sendTypes = service["NSSendTypes"] as? [String] ?? []
            let sendFileTypes = service["NSSendFileTypes"] as? [String] ?? []
            let acceptsPaths = sendTypes.contains(filenamesPasteboardType)
                || sendFileTypes.contains("public.folder")
                || sendFileTypes.contains("public.directory")
            guard acceptsPaths else {
                return nil
            }

            let normalizedName = name.lowercased()
            let isDirectoryAction = normalizedName.contains("here")
                || normalizedName.contains("folder")
                || normalizedName.contains("directory")
                || normalizedName.contains("位置")
            guard isDirectoryAction else {
                return nil
            }

            let score: Int
            if normalizedName.contains("tab") {
                score = 100
            } else if normalizedName.contains("workspace") {
                score = 95
            } else if normalizedName.contains("window") {
                score = 90
            } else {
                score = 50
            }
            return (name, score)
        }
        .max { lhs, rhs in lhs.score < rhs.score }?
        .name
    }

    /// 通过系统 Services 传递路径列表，不读取文件内容，也不创建常驻进程。
    static func performSystemService(_ serviceName: String, with urls: [URL]) -> Bool {
        let pasteboardName = NSPasteboard.Name(
            "com.zqxsober.SuperRightClick.SystemService.\(UUID().uuidString)"
        )
        let pasteboard = NSPasteboard(name: pasteboardName)
        pasteboard.clearContents()

        let paths = urls.map(\.path)
        let filenamesType = NSPasteboard.PasteboardType(
            rawValue: filenamesPasteboardType
        )
        guard pasteboard.setPropertyList(paths, forType: filenamesType) else {
            return false
        }

        _ = pasteboard.setString(paths.joined(separator: "\n"), forType: .string)
        return NSPerformService(serviceName, pasteboard)
    }

    /// 将文件转换为父目录，满足终端服务只接收文件夹的约定，并保持目录去重。
    static func terminalDirectories(for urls: [URL]) -> [URL] {
        var directories: [URL] = []
        var seenPaths = Set<String>()

        for url in urls {
            let targetURL: URL
            if let isDirectory = try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory,
               isDirectory == false {
                targetURL = url.deletingLastPathComponent()
            } else {
                targetURL = url
            }

            if seenPaths.insert(targetURL.path).inserted {
                directories.append(targetURL)
            }
        }

        return directories
    }
}
