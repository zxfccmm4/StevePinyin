# StevePinyin

[![CI](https://github.com/zxfccmm4/StevePinyin/actions/workflows/ci.yml/badge.svg?branch=ios27-upgrade)](https://github.com/zxfccmm4/StevePinyin/actions/workflows/ci.yml)
[![IPA Release](https://github.com/zxfccmm4/StevePinyin/actions/workflows/ipa-release.yml/badge.svg?branch=ios27-upgrade)](https://github.com/zxfccmm4/StevePinyin/actions/workflows/ipa-release.yml)

**English** · [简体中文](README.zh-CN.md)

Contacts pinyin & avatar toolbox for iOS. It annotates Chinese contact names and company names with pinyin (heteronym-aware), generates T9 dialing indices, detects and merges duplicate contacts, and batch-imports contact avatars — with vCard and China yellow-page import built in.

> **Branch note** — `ios27-upgrade` hosts the iOS app source. `main` is the avatar-package data repository consumed by the app at runtime (vCard / avatar JSON packages). The two branches are maintained independently.

## Features

| Feature | Description |
|---|---|
| Pinyin annotation | Heteronym-aware pinyin for surnames and company names, in toned, plain, or initials format |
| T9 dialing index | Pinyin initials for the dialer keyboard, so contacts can be found from the Phone app |
| Duplicate detection | Merge and clean duplicates by name, phone, email, and pinyin |
| Avatar import | Uniform, sequential, and manual matching modes; URL avatar packages; Apple Intelligence visual QC and semantic recommendations with automatic local fallback |
| vCard & yellow pages | Local `.vcf` files, URL subscriptions, and one-tap import of common China support numbers |
| Siri & Shortcuts | Annotate pinyin, build T9, detect duplicates, import avatars — all via voice or Shortcuts, with in-app search |
| Performance observability | MetricKit + OSLog signposts end to end, with an in-app diagnostics dashboard |

## Download & Install

Every push to this repository builds an IPA automatically — grab it from [Releases](https://github.com/zxfccmm4/StevePinyin/releases).

The IPA is **unsigned** (no signing certificate on CI). Install it with one of:

- **TrollStore** — install directly
- **Sideloadly / AltStore** — re-sign with your own Apple ID, then install

## Requirements

- iOS 27.0+
- Xcode 27.1

## Build & Test

```bash
# Build
xcodebuild -project StevePinyin.xcodeproj -scheme StevePinyin \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build

# Test suite (82 tests / 22 suites)
xcodebuild test -project StevePinyin.xcodeproj -scheme StevePinyin \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:StevePinyinTests
```

Or just open the project in Xcode and hit ⌘R.

Pushes and pull requests run GitHub Actions CI ([ci.yml](.github/workflows/ci.yml)); pushes additionally build and publish an IPA ([ipa-release.yml](.github/workflows/ipa-release.yml)).

## Tech Highlights

- **SwiftUI + Liquid Glass** — unified `StudioPalette` adaptive Light/Dark design system with `glassEffect`, `GlassEffectContainer`, and `.glassProminent`
- **FoundationModels** — `LanguageModelSession.DynamicProfile` with `@Generable` structured output and localized prompts
- **Contacts & vCard pipeline** — 200-contact `CNSaveRequest` batches with 80 ms progress throttling and per-item fallback, plus automatic writable-container resolution and group fallback for vCard imports
- **Image pipeline** — `CGImageSource` downsampling, `NSCache`, single-flight merging
- **What's New** — versioned release catalog (`WhatsNewCoordinator`) with device-local read tracking and automatic/manual presentation
- **Localization** — full `Localizable.xcstrings` coverage (including App Intents and AI prompts) across Simplified Chinese, Traditional Chinese (Taiwan / Hong Kong), English, Japanese, and Korean
- **Dependency** — [ConfettiSwiftUI](https://github.com/simibac/ConfettiSwiftUI) via SwiftPM

## Contact

- Twitter: [@st7evechou](https://twitter.com/st7evechou)
- Telegram: [t.me/st7evee](https://t.me/st7evee)
- Avatar package data: `main` branch / [vCards CN](https://github.com/metowolf/vCards)
