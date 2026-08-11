import Foundation

/// Finder“打开于”菜单中的候选应用配置。
struct OpenWithCandidate: Codable, Hashable, Identifiable {
    let bundleIdentifier: String
    let name: String

    var id: String {
        bundleIdentifier
    }

    /// 从用户选择的应用包中读取稳定的 Bundle ID 和显示名称。
    init?(applicationURL: URL) {
        guard let bundle = Bundle(url: applicationURL),
              let bundleIdentifier = bundle.bundleIdentifier else {
            return nil
        }

        let displayName = (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let bundleName = (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)

        self.bundleIdentifier = bundleIdentifier
        self.name = [displayName, bundleName]
            .compactMap { $0 }
            .first { !$0.isEmpty }
            ?? applicationURL.deletingPathExtension().lastPathComponent
    }

    /// 限制菜单标题长度，避免应用名称挤压 Finder 菜单布局。
    var menuTitle: String {
        name.count > 30 ? String(name.prefix(27)) + "…" : name
    }
}

/// 宿主应用和 Finder Sync 扩展共享的候选应用存储。
enum OpenWithStore {
    static let appGroupIdentifier = "group.com.zqxsober.SuperRightClick"

    private static let storageKey = "openWithCandidates.v1"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }

    /// 读取当前配置的候选应用。
    static func load() -> [OpenWithCandidate] {
        guard let data = defaults.data(forKey: storageKey),
              let candidates = try? JSONDecoder().decode([OpenWithCandidate].self, from: data) else {
            return []
        }
        return candidates
    }

    /// 保存候选应用配置，供宿主应用和 Finder Sync 扩展共同读取。
    static func save(_ candidates: [OpenWithCandidate]) {
        guard let data = try? JSONEncoder().encode(candidates) else {
            return
        }
        defaults.set(data, forKey: storageKey)
    }
}
