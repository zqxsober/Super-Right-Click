import AppKit
import SwiftUI

/// 统一设置页卡片的材质、圆角和边界，保持各功能区视觉连续。
struct AppCard<Content: View>: View {
    private let content: Content
    private let interactive: Bool

    init(interactive: Bool = false, @ViewBuilder content: () -> Content) {
        self.content = content()
        self.interactive = interactive
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .modifier(AppCardAppearance(interactive: interactive))
    }
}

/// 为卡片选择 macOS 26 Liquid Glass 或旧系统 material 回退样式。
private struct AppCardAppearance: ViewModifier {
    let interactive: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            if interactive {
                content.glassEffect(
                    .regular.interactive(),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
            } else {
                content.glassEffect(
                    .regular,
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
            }
        } else {
            content
                .background(
                    .regularMaterial,
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(.quaternary, lineWidth: 1)
                }
        }
    }
}

/// 在 macOS 26 使用系统玻璃按钮，旧系统回退到标准 bordered 按钮。
struct AppLiquidGlassButton<Label: View>: View {
    private let prominent: Bool
    private let action: () -> Void
    private let label: Label

    init(
        prominent: Bool = false,
        action: @escaping () -> Void,
        @ViewBuilder label: () -> Label
    ) {
        self.prominent = prominent
        self.action = action
        self.label = label()
    }

    @ViewBuilder
    var body: some View {
        if #available(macOS 26.0, *) {
            if prominent {
                Button(action: action) {
                    label
                }
                .buttonStyle(.glassProminent)
            } else {
                Button(action: action) {
                    label
                }
                .buttonStyle(.glass)
            }
        } else {
            Button(action: action) {
                label
            }
            .buttonStyle(.plain)
        }
    }
}

/// 设置页顶部的应用介绍和功能摘要。
struct FeatureOverviewView: View {
    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .center, spacing: 16) {
                    Image(nsImage: NSApplication.shared.applicationIconImage)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: 76, height: 76)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .accessibilityLabel("Super Right Click")

                    VStack(alignment: .leading, spacing: 5) {
                        Text("Super Right Click")
                            .font(.title2.weight(.bold))

                        Text("让 Finder 右键菜单更好用")
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text("复制当前路径，或使用你常用的应用打开项目。")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)
                }

                Divider()

                VStack(alignment: .leading, spacing: 4) {
                    Text("在 Finder 中可用")
                        .font(.headline)

                    Text("按需响应右键菜单，不扫描文件，也不常驻后台占用资源。")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 4) {
                    FeatureRow(
                        symbol: "arrow.down.doc",
                        title: "右键空白区域",
                        detail: "复制当前 Finder 文件夹路径"
                    )
                    FeatureRow(
                        symbol: "checkmark.square",
                        title: "选中文件或文件夹",
                        detail: "复制路径，多选时每行一个"
                    )
                    FeatureRow(
                        symbol: "arrow.up.forward.app",
                        title: "打开于",
                        detail: "使用你添加的应用打开当前项目"
                    )
                }
            }
        }
    }
}

/// 功能摘要中的单行说明。
private struct FeatureRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 30, height: 30)
                .background(
                    Color.accentColor.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body.weight(.semibold))

                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
    }
}
