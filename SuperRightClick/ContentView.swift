import FinderSync
import SwiftUI

/// Super Right Click 宿主应用的状态与操作页面。
struct ContentView: View {
    @State private var extensionEnabled = FIFinderSyncController.isExtensionEnabled

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(Color.accentColor)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Super Right Click")
                        .font(.title2.weight(.semibold))
                    Text("在 Finder 右键菜单中复制绝对路径")
                        .foregroundStyle(.secondary)
                }
            }

            GroupBox {
                VStack(alignment: .leading, spacing: 12) {
                    instructionRow(
                        symbol: "arrow.down.doc",
                        title: "右键空白区域",
                        detail: "复制当前 Finder 文件夹路径"
                    )
                    instructionRow(
                        symbol: "checkmark.square",
                        title: "选中文件或文件夹",
                        detail: "复制路径，多选时每行一个"
                    )
                }
                .padding(4)
            }

            HStack(spacing: 8) {
                Circle()
                    .fill(extensionEnabled ? .green : .orange)
                    .frame(width: 9, height: 9)

                Text(extensionEnabled ? "Finder 扩展已启用" : "Finder 扩展尚未启用")
                    .font(.callout)

                Spacer()

                Button("刷新状态") {
                    refreshExtensionStatus()
                }
                .buttonStyle(.link)
            }

            if !extensionEnabled {
                Text("首次使用请打开系统设置，在“扩展 → Finder 扩展”中启用 Super Right Click。")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Spacer()
                Button("打开 Finder 扩展设置") {
                    FIFinderSyncController.showExtensionManagementInterface()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .onAppear {
            refreshExtensionStatus()
        }
    }

    /// 构造说明行，统一图标、标题和功能描述的布局。
    private func instructionRow(symbol: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol)
                .frame(width: 20)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .fontWeight(.medium)
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// 从系统读取 Finder Sync 扩展当前是否已启用。
    private func refreshExtensionStatus() {
        extensionEnabled = FIFinderSyncController.isExtensionEnabled
    }
}
