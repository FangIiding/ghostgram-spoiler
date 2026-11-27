# Ghostgram Spoiler (Blocked-User Auto-Spoiler & Simplified Chinese)

[简体中文](README.md) · **English** · [Русский](README.ru.md)

[![Build IPA](https://github.com/FangIiding/ghostgram-spoiler/actions/workflows/build.yml/badge.svg)](https://github.com/FangIiding/ghostgram-spoiler/actions/workflows/build.yml)
[![Latest Release](https://img.shields.io/github/v/release/FangIiding/ghostgram-spoiler?label=Release)](https://github.com/FangIiding/ghostgram-spoiler/releases/latest)
[![License: GPL v2](https://img.shields.io/badge/License-GPL%20v2-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-iOS%20(arm64)-lightgrey.svg)](https://github.com/FangIiding/ghostgram-spoiler/releases)

A minimal, auditable fork of [Ghostgram](https://github.com/ichmagmaus111/ghostgram) ([Telegram iOS 13.1.1](https://github.com/TelegramMessenger/Telegram-iOS)), keeping upstream code changes as small as possible while adding:

1. **Blocked-User Auto-Spoiler Mosaic** across text, media, stickers, animated stickers, big emojis, replies, pinned bars, and chat list previews.
2. **Complete Simplified Chinese (`zh`) Localization** for all 29 Ghostgram string namespaces (2,300+ keys).
3. **Standalone Zero-Dependency `AppGroupFix.dylib`** for wildcard certificate sideloading without modifying upstream `AppDelegate.swift`.

> **Disclaimer:** Unofficial open-source client not affiliated with Telegram or the upstream Ghostgram team. All release `.ipa` and `.dylib` assets are compiled transparently from this public repository via GitHub Actions.

---

## Key Additions

### 1. Blocked-User Auto-Spoiler Mosaic
- Automatically overlays Telegram's official spoiler sparkle/mosaic on messages from blocked users in groups and channels — including **text, captions, photos, videos, GIFs, albums, static stickers, animated stickers, big emojis, reply previews, pinned message bars, and chat list previews**.
- **Tap to reveal** temporarily without breaking conversation context.
- **Real-time sync** when blocking or unblocking users locally or on another device.
- Enabled by default; configurable in **Settings → Ghostgram → Privacy → Ghost Mode → Auto-spoiler blocked messages**.

### 2. Full Simplified Chinese (`zh`) Localization
- All **29 Ghostgram namespaces (2,300+ keys)** translated and verified with `Ghostgram/Strings/check.py --strict` (`0 error(s), 0 warning(s)`).
- Auto-activates for common Chinese Telegram language packs (`zh-hans-beta`, `zh-hans-raw`, `classic-zh-cn`, `zhcncc`, etc.), or manually selectable at **Settings → Ghostgram → More → Ghostgram → Language → 简体中文**.

### 3. Zero Upstream Startup Patches + Optional `AppGroupFix.dylib`
- Keeps upstream `AppDelegate.swift` completely untouched and reuses upstream `build-system/ghostgram-configuration.example.json` (which already disables iCloud and Siri).
- [`tools/AppGroupFix/AppGroupFix.m`](tools/AppGroupFix/AppGroupFix.m) is a ~80-line pure Objective-C dylib linking only Apple's `Foundation.framework` (no CydiaSubstrate / ElleKit dependency). It leaves real App Groups untouched and falls back to `Library/Application Support/AppGroupFallback` only when the App Group entitlement is absent.

---

## Installation

Download the latest `.ipa` (and optionally `AppGroupFix.dylib`) from [Releases](https://github.com/FangIiding/ghostgram-spoiler/releases):

- **TrollStore / AltStore / SideStore / Explicit App-Group Certificate:** Install the `.ipa` directly.
- **Wildcard Personal Signing Certificates (ESign / Feather / etc. without App Group entitlements):** Inject the accompanying `AppGroupFix.dylib` when signing the `.ipa` to prevent a white screen on launch.

---

## Building via GitHub Actions

Fork this repository and trigger **Actions → Build Ghostgram IPA (Blocked-User Auto-Spoiler) → Run workflow** (`configuration: release_arm64`, `runner: xcode-27`). Check `create_release` to publish both `.ipa` and `AppGroupFix.dylib` with SHA-256 checksums directly to Releases.

### Building Locally (macOS)

```sh
git clone --recursive -j8 https://github.com/FangIiding/ghostgram-spoiler.git
cd ghostgram-spoiler
cp build-system/ghostgram-configuration.example.json build-system/ghostgram-configuration.json
# Fill in api_id, api_hash, team_id, bundle_id, then build:
build-system/GGBuildRelease.sh <build_number>
```

---

## Minimal Commit Structure (3 Commits Ahead of Upstream)

1. `feat: auto-spoiler messages, media and stickers from blocked users`
2. `i18n: add complete Simplified Chinese (zh) localization`
3. `ci: add GitHub Actions IPA & AppGroupFix.dylib build and docs`

---

## License & Attribution

- Distributed under **[GNU General Public License v2.0 (GPL-2.0)](LICENSE)**, matching upstream [Telegram-iOS](https://github.com/TelegramMessenger/Telegram-iOS) and [Ghostgram](https://github.com/ichmagmaus111/ghostgram).
- Third-party components retain their respective licenses (**Settings → Ghostgram → About → Third-Party Components**).
- Provided **AS IS**, without warranty of any kind.
