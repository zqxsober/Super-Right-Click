import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// 管理 Finder“打开于”二级菜单中的候选应用。
struct OpenWithCandidatesView: View {
    @Binding var candidates: [OpenWithCandidate]

    @State private var message: String?

    var body: some View {
        AppCard(interactive: true) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "arrow.up.forward.app")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 32, height: 32)
                        .background(
                            Color.accentColor.opacity(0.12),
                            in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                        )

                    VStack(alignment: .leading, spacing: 4) {
                        Text("打开于候选应用")
                            .font(.headline)

                        Text("添加后，可以在 Finder 右键菜单的“打开于”中使用。")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)

                    AppLiquidGlassButton(action: {
                        addApplications()
                    }) {
                        Label("添加应用", systemImage: "plus")
                    }
                    .controlSize(.large)
                }

                if candidates.isEmpty {
                    emptyState
                } else {
                    candidatesList

                    Text("已添加 \(candidates.count) 个应用")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let message {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    /// 尚未添加应用时的引导状态。
    private var emptyState: some View {
        HStack(spacing: 10) {
            Image(systemName: "app.dashed")
                .font(.title3)
                .foregroundStyle(.secondary)

            Text("添加一个常用应用，让 Finder 右键菜单更顺手。")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
    }

    /// 显示候选应用列表，应用较多时在卡片内部滚动。
    private var candidatesList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(candidates.enumerated()), id: \.element.id) { index, candidate in
                    candidateRow(candidate)

                    if index < candidates.count - 1 {
                        Divider()
                            .padding(.leading, 48)
                    }
                }
            }
        }
        .frame(maxHeight: 190)
    }

    /// 构造单个候选应用行，并提供移除操作。
    private func candidateRow(_ candidate: OpenWithCandidate) -> some View {
        HStack(spacing: 12) {
            candidateIcon(candidate)
                .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(candidate.name)
                    .font(.body.weight(.medium))
                    .lineLimit(1)

                Text(candidate.bundleIdentifier)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            Button(role: .destructive) {
                remove(candidate)
            } label: {
                Image(systemName: "minus.circle")
                    .font(.body)
            }
            .buttonStyle(.borderless)
            .help("移除 \(candidate.name)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
    }

    /// 读取候选应用的系统图标，应用不可用时显示占位图标。
    @ViewBuilder
    private func candidateIcon(_ candidate: OpenWithCandidate) -> some View {
        if let applicationURL = NSWorkspace.shared.urlForApplication(
            withBundleIdentifier: candidate.bundleIdentifier
        ) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: applicationURL.path))
                .resizable()
                .interpolation(.high)
                .scaledToFit()
        } else {
            Image(systemName: "app.fill")
                .font(.title3)
                .foregroundStyle(.secondary)
        }
    }

    /// 打开应用选择面板，并将用户选择的应用加入候选列表。
    private func addApplications() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.applicationBundle]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = "添加"

        guard panel.runModal() == .OK else {
            return
        }

        let additions = panel.urls.compactMap { OpenWithCandidate(applicationURL: $0) }
        let existingIdentifiers = Set(candidates.map(\.bundleIdentifier))
        let newCandidates = additions.filter {
            !existingIdentifiers.contains($0.bundleIdentifier)
        }

        guard !newCandidates.isEmpty else {
            message = additions.isEmpty ? "未能读取所选应用信息。" : "所选应用已在候选列表中。"
            return
        }

        candidates.append(contentsOf: newCandidates)
        OpenWithStore.save(candidates)
        message = nil
    }

    /// 从候选列表和共享存储中移除应用。
    private func remove(_ candidate: OpenWithCandidate) {
        candidates.removeAll { $0.id == candidate.id }
        OpenWithStore.save(candidates)
    }
}
