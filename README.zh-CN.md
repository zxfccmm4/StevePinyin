<div align="center">

<img src="StevePinyin/Assets.xcassets/AppLogo.imageset/icon_1024.png" width="96" alt="StevePinyin 应用图标" />

# StevePinyin

**iOS 联系人拼音、T9 拨号索引与头像工具箱**

[![iOS Build & Release](https://github.com/zxfccmm4/StevePinyin/actions/workflows/ios.yml/badge.svg?branch=ios27-upgrade)](https://github.com/zxfccmm4/StevePinyin/actions/workflows/ios.yml)
[![Release](https://img.shields.io/github/v/release/zxfccmm4/StevePinyin?label=Release)](https://github.com/zxfccmm4/StevePinyin/releases/latest)
![Platform](https://img.shields.io/badge/iOS-27.0%2B-007AFF?logo=apple&logoColor=white)
![Swift](https://img.shields.io/badge/SwiftUI-Liquid%20Glass-F05138?logo=swift&logoColor=white)

[English](README.md) · **简体中文**

[核心功能](#核心功能) · [下载安装](#下载安装) · [开发与构建](#开发与构建) · [技术要点](#技术要点) · [联系与数据源](#联系与数据源)

</div>

---

StevePinyin 为中文联系人补齐姓名与公司拼音（支持多音字识别），生成 T9 拨号索引，检测并合并重复联系人，支持批量匹配导入头像，并内置 vCard 与中国黄页导入能力。

> [!NOTE]
> **分支说明** — `ios27-upgrade` 为本仓库的 iOS App 源码分支；`main` 为运行时头像包数据源分支（vCard / 头像 JSON 包）。两个分支独立维护。

## 核心功能

| 模块 | 功能 | 说明 |
|---|---|---|
| **联系人与拼音** | 拼音注音 | 多音字姓氏与机构名精准注音，支持带声调、全拼、首字母格式 |
| | T9 拨号索引 | 生成拨号键盘拼音缩写，便于在电话 App 中直接检索联系人 |
| | 重复检测 | 按姓名、电话、邮箱、拼音多维检测、合并与清理重复联系人 |
| **头像与智能** | 批量头像导入 | 支持统一 / 按序 / 手动三种匹配模式，支持 URL 头像包、jsDelivr 镜像回退与按需解析 |
| | Apple Intelligence | 设备端视觉质检与语义头像推荐，模型不可用时自动平滑回退本地规则 |
| **导入与系统集成** | vCard 与黄页 | 支持本地 `.vcf`、URL 订阅、自动解析可写容器与群组回退，内置 195 条离线中国黄页 |
| | Siri 与快捷指令 | 批量加拼音、生成 T9、查重复、导入头像均可语音 / 快捷指令触发，支持应用内搜索 |
| **可观测性** | 性能诊断 | MetricKit + OSLog signpost 全链路打点，内置 App 内诊断看板 |

## 下载安装

每次推送到 `ios27-upgrade` 都会自动构建并发布 IPA 到 [**Releases**](https://github.com/zxfccmm4/StevePinyin/releases)。

> [!IMPORTANT]
> CI 构建的 IPA 为**未签名**版本，可任选以下方式安装：

| 方式 | 安装说明 |
|---|---|
| **TrollStore** | 下载 `.ipa` 后直接安装 |
| **Sideloadly / AltStore** | 使用个人 Apple ID 重签后安装 |

## 开发与构建

### 环境要求

- **iOS** 27.0+
- **Xcode** 27.1+

### 构建与测试

使用 Xcode 打开 `StevePinyin.xcodeproj` 按 `⌘R` 运行，或通过命令行执行：

```bash
# 构建
xcodebuild -project StevePinyin.xcodeproj -scheme StevePinyin \
  -destination 'platform=iOS Simulator,name=iPhone 17' build

# 测试套件（92 个测试 / 22 个套件）
xcodebuild test -project StevePinyin.xcodeproj -scheme StevePinyin \
  -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:StevePinyinTests
```

每次非文档推送至 `ios27-upgrade`、推送 `v*` 标签或手动触发均会运行 [iOS Build & Release](.github/workflows/ios.yml)：自动执行模拟器单元测试、打包未签名 IPA 并通过 `gh release create` 自动生成或提取 `CHANGELOG.md` 发布说明，同时支持手动触发上传 TestFlight。

## 技术要点

- **SwiftUI + Liquid Glass** — 统一设计系统：`StudioPalette` 明暗自适应色板、`glassEffect`、`GlassEffectContainer`、`.glassProminent` 与悬浮任务进度条。
- **FoundationModels** — `LanguageModelSession.DynamicProfile` + `@Generable` 结构化输出，提示词全面本地化。
- **联系人与 vCard 管线** — 拼音维护采用 200 条 / 批 `CNSaveRequest` 写入与 80 ms 进度节流；头像导入采用 20 条分块流式拉取、5 条 / 批图片写入与 `Sendable` `TaskGroup` 解析（`ResolvedIconData`）；vCard 导入支持自动解析可写容器、群组回退、195 条内置离线中国黄页及多镜像 URL 回退。
- **图片管线** — `CGImageSource` 降采样（上限 512 px / 250 KB）、响应内存警告的 `NSCache` 缓存、`GitHubMirrorURLResolver` 多镜像回退与单飞请求合并。
- **新功能导览** — `WhatsNewCoordinator` 版本化特性目录，本机记录已读状态，支持升级自动展示与手动重温。
- **本地化** — 全量 `String(localized:)` 迁移，覆盖 `Localizable.xcstrings`（含 App Intents 与 AI 提示词）及 `InfoPlist.xcstrings` 权限提示，完整支持英语、简体中文、繁体中文（`zh-Hant`、`zh-Hant-TW`、`zh-HK`）、日语与韩语共 7 个语言区域。
- **依赖** — [ConfettiSwiftUI](https://github.com/simibac/ConfettiSwiftUI)（Swift Package Manager）。

<details>
<summary><strong>项目结构</strong></summary>

```text
StevePinyin/
├── Assets.xcassets/        # 应用图标、Logo 与资源目录
├── Extensions/             # Swift 与 Contacts 扩展
├── Intents/                # App Intents 与 Siri 快捷指令
├── Models/                 # 领域模型与 What's New 版本目录
├── Resources/              # 内置离线中国黄页数据源（195 条）
├── Services/               # 联系人、vCard、头像包、智能服务与性能监控
├── Theme/                  # StudioPalette 与 Liquid Glass 设计系统
├── UseCases/               # 业务用例（拼音维护、头像匹配 / 导入 / 删除）
├── Utilities/              # GitHub 镜像解析、触觉反馈与节流工具
├── ViewModels/             # 视图模型
├── Views/                  # SwiftUI 界面与复用组件
├── InfoPlist.xcstrings     # 多语言 Info.plist 权限词条（7 个语言区域）
└── Localizable.xcstrings   # 多语言词条目录（7 个语言区域）
```

</details>

## 联系与数据源

- **Twitter**：[@st7evechou](https://twitter.com/st7evechou)
- **Telegram**：[t.me/st7evee](https://t.me/st7evee)
- **头像包数据**：`main` 分支 · [vCards CN](https://github.com/metowolf/vCards)
