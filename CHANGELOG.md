# Changelog

All notable changes to **StevePinyin** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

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
