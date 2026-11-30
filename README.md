<div align="center">

<img src="StevePinyin/Assets.xcassets/AppLogo.imageset/icon_1024.png" width="96" alt="StevePinyin App Icon" />

# StevePinyin

**Contacts Pinyin, T9 Dialer & Avatar Toolbox for iOS**

[![iOS Build & Release](https://github.com/zxfccmm4/StevePinyin/actions/workflows/ios.yml/badge.svg?branch=ios27-upgrade)](https://github.com/zxfccmm4/StevePinyin/actions/workflows/ios.yml)
[![Release](https://img.shields.io/github/v/release/zxfccmm4/StevePinyin?label=Release)](https://github.com/zxfccmm4/StevePinyin/releases/latest)
![Platform](https://img.shields.io/badge/iOS-27.0%2B-007AFF?logo=apple&logoColor=white)
![Swift](https://img.shields.io/badge/SwiftUI-Liquid%20Glass-F05138?logo=swift&logoColor=white)

**English** · [简体中文](README.zh-CN.md)

[Features](#features) · [Download & Install](#download--install) · [Development](#development) · [Tech Highlights](#tech-highlights) · [Contact](#contact)

</div>

---

StevePinyin annotates Chinese contact names and company names with heteronym-aware pinyin, builds T9 dialing indices, detects and merges duplicate contacts, and batch-imports contact avatars — with vCard and China yellow-page import built in.

> [!NOTE]
> **Branch structure** — `ios27-upgrade` hosts the iOS app source code. `main` is the runtime avatar-package data repository (vCard / avatar JSON packages). Both branches are maintained independently.

## Features

| Category | Capability | Details |
|---|---|---|
| **Contacts & Pinyin** | Pinyin annotation | Heteronym-aware pinyin for surnames and company names in toned, plain, or initials format |
| | T9 dialing index | Generates pinyin initials for the Phone app dialer keyboard for instant lookup |
| | Duplicate detection | Detects, merges, and cleans duplicate contacts by name, phone, email, and pinyin |
| **Avatars & AI** | Smart avatar import | Uniform, sequential, and manual matching modes with URL avatar packages |
| | Apple Intelligence | On-device visual quality check and semantic avatar recommendations with automatic local fallback |
| **Import & System** | vCard & yellow pages | Local `.vcf` files, URL subscriptions, writable-container resolution, and one-tap China support numbers |
| | Siri & Shortcuts | App Intents for pinyin annotation, T9 indexing, duplicate checks, avatar import, and in-app search |
| **Observability** | Performance diagnostics | End-to-end MetricKit + OSLog signposts with an in-app diagnostics dashboard |

## Download & Install

Every push to `ios27-upgrade` automatically builds and publishes an IPA on [**Releases**](https://github.com/zxfccmm4/StevePinyin/releases).

> [!IMPORTANT]
> Release IPAs are **unsigned** (no signing certificate on CI). Choose one of the installation methods below:

| Method | How to install |
|---|---|
| **TrollStore** | Install the downloaded `.ipa` directly |
| **Sideloadly / AltStore** | Re-sign with your own Apple ID, then install |

## Development

### Requirements

- **iOS** 27.0+
- **Xcode** 27.1

### Build & Test

Open `StevePinyin.xcodeproj` in Xcode and press `⌘R`, or run from the command line:

```bash
# Build
xcodebuild -project StevePinyin.xcodeproj -scheme StevePinyin \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build

# Test suite (82 tests / 22 suites)
xcodebuild test -project StevePinyin.xcodeproj -scheme StevePinyin \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:StevePinyinTests
```

Every non-doc push to `ios27-upgrade`, every `v*` tag, and manual workflow dispatch run [iOS Build & Release](.github/workflows/ios.yml) — executing simulator unit tests, packaging an unsigned IPA with auto-generated release notes via `gh release create`, and supporting optional TestFlight uploads.

## Tech Highlights

- **SwiftUI + Liquid Glass** — Unified `StudioPalette` adaptive Light/Dark design system built on `glassEffect`, `GlassEffectContainer`, and `.glassProminent`.
- **FoundationModels** — `LanguageModelSession.DynamicProfile` with `@Generable` structured output and localized prompts.
- **Contacts & vCard Pipeline** — 200-contact `CNSaveRequest` batches, 80 ms progress throttling, per-item failure fallback, plus automatic writable-container resolution and group fallback for vCard imports.
- **Image Pipeline** — `CGImageSource` downsampling, `NSCache` caching, and single-flight request deduplication.
- **What's New** — Versioned release catalog (`WhatsNewCoordinator`) with device-local read tracking and automatic/manual presentation.
- **Localization** — Full `Localizable.xcstrings` coverage (including App Intents and AI prompts) across Simplified Chinese, Traditional Chinese (Taiwan / Hong Kong), English, Japanese, and Korean.
- **Dependency** — [ConfettiSwiftUI](https://github.com/simibac/ConfettiSwiftUI) via Swift Package Manager.

<details>
<summary><strong>Project Structure</strong></summary>

```text
StevePinyin/
├── Assets.xcassets/        # App icon, logo, and asset catalog
├── Extensions/             # Swift & Contacts extensions
├── Intents/                # App Intents & Siri Shortcuts
├── Models/                 # Domain models & What's New catalog
├── Services/               # Contacts, vCard, Avatar packages, Intelligence, Performance
├── Theme/                  # StudioPalette & Liquid Glass design system
├── UseCases/               # Business use cases (pinyin, avatar matching/import/deletion)
├── Utilities/              # Shared helpers
├── ViewModels/             # Feature view models
├── Views/                  # SwiftUI screens & reusable components
└── Localizable.xcstrings   # String catalog (7 locales)
```

</details>

## Contact

- **Twitter**: [@st7evechou](https://twitter.com/st7evechou)
- **Telegram**: [t.me/st7evee](https://t.me/st7evee)
- **Avatar Package Data**: `main` branch · [vCards CN](https://github.com/metowolf/vCards)
