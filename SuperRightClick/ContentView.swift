import FinderSync
import SwiftUI

/// Super Right Click 宿主应用的状态与操作页面。
struct ContentView: View {
    @State private var extensionEnabled = FIFinderSyncController.isExtensionEnabled
    @State private var openWithCandidates = OpenWithStore.load()

    var body: some View {
        ScrollView {
            pageSections
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 28)
                .padding(.vertical, 28)
        }
        .frame(minWidth: 620, minHeight: 680)
        .onAppear {
            refreshExtensionStatus()
            openWithCandidates = OpenWithStore.load()
        }
    }

    /// 在 macOS 26 将相邻卡片放入同一个玻璃容器，旧系统直接使用同样的布局。
    @ViewBuilder
    private var pageSections: some View {
        if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing: 20) {
                cardSections
            }
        } else {
            cardSections
        }
    }

    /// 设置页的稳定内容顺序，避免玻璃效果和业务状态互相影响布局。
    private var cardSections: some View {
        VStack(alignment: .leading, spacing: 20) {
            FeatureOverviewView()
            OpenWithCandidatesView(candidates: $openWithCandidates)
            extensionStatusCard
        }
    }

    /// 展示 Finder 扩展状态及系统设置入口。
    private var extensionStatusCard: some View {
        AppCard(interactive: true) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    Circle()
                        .fill(extensionEnabled ? Color.green : Color.orange)
                        .frame(width: 10, height: 10)
                        .padding(.top, 5)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(extensionEnabled ? "Finder 扩展已启用" : "Finder 扩展尚未启用")
                            .font(.headline)

                        Text(
                            extensionEnabled
                                ? "现在可以在 Finder 右键菜单中使用 Super Right Click。"
                                : "启用后，复制路径和打开于功能才会出现在 Finder 右键菜单中。"
                        )
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)

                    Button("刷新状态") {
                        refreshExtensionStatus()
                    }
                    .buttonStyle(.link)
                }

                if !extensionEnabled {
                    Text("请在系统设置的“扩展 → Finder 扩展”中启用 Super Right Click。")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(.leading, 22)
                }

                HStack {
                    Spacer()

                    AppLiquidGlassButton(prominent: true, action: {
                        FIFinderSyncController.showExtensionManagementInterface()
                    }) {
                        Text("打开 Finder 扩展设置")
                    }
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
                }
            }
        }
    }

    /// 从系统读取 Finder Sync 扩展当前是否已启用。
    private func refreshExtensionStatus() {
        extensionEnabled = FIFinderSyncController.isExtensionEnabled
    }
}
