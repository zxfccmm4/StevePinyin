# Changelog

All notable changes to **StevePinyin** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [3.0.4] - 2026-12-01

### Fixed
- **修复真机 Release 模式下批量导入头像闪退（`swift::AsyncTask::completeFuture` → `__cxa_pure_virtual` / `SIGABRT`）。** 规避 Swift 6.3/6.4 在 `-O` 优化下的 LLVM DSE 编译缺陷（`swiftlang/swift#92698` / `#93208`）：将 `ContactAvatarImportUseCase.resolveImageData` 中的 `withTaskGroup` 由 `do/catch` 返回元组改为命名 `Sendable` 结构体 `ResolvedIconData` 与独立单返回异步方法，并补齐 `Icon` / `AvatarImageDataResolving` 的 `Sendable` 约束。
- **加固其余泛型异步闭包并补充 `-O` 回归测试。** 将 `AvatarThumbnailStore` 与 `AvatarPackageService` 中多分支 `Task` / `PerformanceMonitor` 泛型闭包抽离为具体异步方法，并在 `ContactAvatarImportUseCaseTests` 增加并发延迟 24 图标回归测试，确保 `-O -wmo` 与 Debug 全部通过。

## [3.0.3] - 2026-12-01

### Added
- **内置离线中国黄页数据源。** 将 195 条官方中国黄页打包进应用资源，远端多镜像出现 TLS 失败或超时时自动无缝回退本地导入，国内网络与离线环境均可一键导入。

### Fixed
- **修复中国黄页导入容器/群组回退不全及确认弹窗吞提示问题。** 扩展 `VCardImportService` 对非 207 错误（含受限权限 `CNError 100`）与中途分组写入失败的无分组兜底，在首页补充导入遮罩、任务取消与确认弹窗关闭后的提示缓冲。
- **修复批量导入头像与重复检测闪退风险。** 改为按 20 条分块流式拉取联系人、写入前去重并用 20 MB 有界 `NSCache` + `autoreleasepool` 控制内存与 XPC 峰值；为 GitHub 头像包/图标增加 jsDelivr 镜像回退；修复 `DuplicateContactDetectionUseCase` 重复键崩溃与 `MetricKit` 日志句柄用法，补全日语格式词条。
- **修复 SwiftUI 弹窗与列表转场冲突。** 将悬浮进度条动画从根 `TabView` 收缩至悬浮容器，移除 `MatchPreviewView` 中与 `.onMove` 冲突的 `.reorderContainer` 并对菜单图标去重，消除多弹窗共用 zoom 转场源 ID 与连续切换竞态。

## [3.0.2] - 2026-12-01

### Fixed
- **修复头像导入报 `Image data was not prepared` 错误。** 在 `ContactAvatarImportUseCase` 中为未命中预加载缓存的头像增加按需解析兜底，避免中断批量写入并保留真实底层错误。
- **修复中国黄页下载报 TLS 安全连接失败问题。** 在 `VCardImportService` 新增多源顺序回退下载，并在 `ImportVCardViewModel` 优先使用 `cdn.jsdelivr.net` / `fastly.jsdelivr.net` 镜像再回退至 GitHub 直连。

## [3.0.1] - 2026-12-01

### Added
- **新增版本化新功能导览（What's New）。** 升级或首次安装后自动展示核心特性，并在关于页面支持手动重温，已读状态仅保存在本机。
- **补充容器与分批导入单元测试。** 新增 `WhatsNewTests` 与 `VCardImportServiceTests`，覆盖版本匹配、只读容器降级与大批量 vCard 分批写入。

### Changed
- **焕新 Liquid Glass 视觉与全量本地化。** 统一 `StudioPalette` 明暗自适应色板与各页面玻璃卡片层级，完成 `Localizable.xcstrings`（含 App Intents 与 AI 提示词）7 个语言区域的全量覆盖。
- **优化 vCard 容器解析与分组回退策略。** 当默认通讯录容器为只读（`CNError 207`）或不支持创建分组时，自动切换至可写容器或降级为直接写入联系人。

### Fixed
- **修复头像批量导入与黄页导入闪退及写入失败问题。** 将 `MainTabView` 动态 `tabViewBottomAccessory` 改为安全悬浮进度条以避免弹窗转场布局崩溃；消除 `ImportConfirmationSheet` 关闭竞态；将头像单批写入降至 5 条并限制图片尺寸至 512px / 300KB，降低 `contactsd` XPC 载荷峰值。
- **修复中国黄页导入 URL 编码与并发点击问题。** 对 `全部.vcf` 路径进行标准百分号编码，增加导入遮罩与防重入锁，并在 vCard 导入失败时保留底层 `CNError` 错误码。
- **完善 `ContactError` 本地化错误透传。** 遵循 `LocalizedError` 协议，避免弹窗吞掉系统真实错误描述。
