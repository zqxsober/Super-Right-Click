# Super Right Click

一个 macOS Finder 小工具，在 Finder 右键菜单中复制当前目录、文件或文件夹的绝对路径。

> Lightweight macOS Finder extension that adds a one-click “Copy Path” action for files, folders, and current directories.

## 功能

- 在 Finder 文件夹空白区域右键，选择“复制路径”。
- 选中文件或文件夹右键，选择“复制路径”。
- 多选时复制所有选中项目，每个路径占一行。
- 支持 Finder 侧边栏项目的“复制路径”。

## 实现方式

工具由一个 SwiftUI 宿主应用和一个 Finder Sync Extension 组成，应用名称为 Super Right Click：

- `SuperRightClickFinderSync/FinderSync.swift` 注册 `/` 为菜单覆盖范围。
- Finder 空白区域使用 `targetedURL()` 获取当前目录。
- 文件/文件夹菜单使用 `selectedItemURLs()` 获取当前选择。
- 扩展直接写入 `NSPasteboard.general`，不读取、不修改文件内容。

## 资源占用策略

- Finder Sync 扩展是事件驱动的：没有定时器、轮询、目录扫描、文件监听、缓存、网络请求或常驻后台代理。
- 注册 `/` 只是告诉 Finder 菜单可覆盖所有本地目录，不代表扩展会递归遍历根目录；空闲时不执行目录 I/O。
- 菜单只在 Finder 请求时临时创建一个菜单和一个菜单项，剪贴板只在用户点击后写入。
- 宿主应用只用于启用扩展和查看状态，启用完成后可以退出宿主应用，不需要登录启动或常驻。
- 生产使用建议采用 Release 构建：`CONFIGURATION=Release ./script/build_and_run.sh --verify`。

如果只需要用户主目录下的 Finder 菜单，可以把扩展的注册范围收窄到用户主目录，以进一步减少 Finder 的匹配范围；这会牺牲系统目录、其他用户目录和部分外置卷中的覆盖能力，因此当前实现优先保留完整功能。

## 构建

工程使用 XcodeGen 生成 Xcode 工程：

- 最低支持 macOS 13.0。
- 直接打开仓库内的 `SuperRightClick.xcodeproj` 不需要 XcodeGen。
- 如果修改了 `project.yml`，需要安装 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 后重新生成工程。

```bash
cd SuperRightClick
./script/build_and_run.sh --verify
```

脚本优先使用 XcodeGen 根据 `project.yml` 生成工程；未安装 XcodeGen 时，会使用仓库内已提交的 `SuperRightClick.xcodeproj`。默认构建使用本机 ad hoc 签名，便于在当前 Mac 上验证宿主应用和扩展 bundle；这不是可分发签名。

## 在本机启用 Finder 菜单

1. 如果只在当前 Mac 上试用，可直接使用脚本构建出的 `build/DerivedData/Build/Products/Debug/Super Right Click.app`。
2. 若要使用 Apple Development/Developer ID 签名，用 Xcode 打开 `SuperRightClick.xcodeproj`，在宿主应用和 Finder Sync Extension 两个 Target 的 Signing & Capabilities 中选择你的 Team。
3. 将签名后的 `Super Right Click.app` 放到 `/Applications` 或 `~/Applications`。
4. 打开 Super Right Click，点击“打开 Finder 扩展设置”。
5. 在系统设置的“扩展 → Finder 扩展”中启用 Super Right Click。
6. 重启 Finder，或执行 `killall Finder`，然后在 Finder 中右键验证。

如果菜单没有出现，先确认宿主应用显示“Finder 扩展已启用”，再重新打开一个 Finder 窗口。

## 注意事项

Finder Sync 是 Apple 提供的受控扩展点，菜单只会出现在 Finder；它不修改 Finder 的主程序，也不适用于其他文件管理器。注册 `/` 可以覆盖所有本地 Finder 目录，但系统仍可能对系统保护目录、网络卷或云盘目录进行限制。
