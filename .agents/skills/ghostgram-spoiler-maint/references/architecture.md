# Ghostgram Spoiler Architecture & Pitfall Reference

## Modular Change Map (Relative to Upstream `ichmagmaus111/ghostgram`)

### 1. Blocked-User Auto-Spoiler Mosaic (`30854c91`)
Automatically applies Telegram's official spoiler sparkle/mosaic overlay to messages from blocked users in groups and channels (text, captions, photos, videos, GIFs, albums, reply previews, pinned message bars, chat list previews, static stickers, animated stickers, and big emojis; tap to reveal; real-time block/unblock sync; default `true`):
- **Settings & Sync:**
  - `Ghostgram/Features/Shared/Sources/GhostMode/GhostModeSettings.swift` (`spoilerBlockedMessages`, default `true`)
  - `Ghostgram/Features/GhostMode/Sources/GhostBlockedUsers.swift`, `GhostAccounts.swift`, `GGGhostModeModule.swift`, `GhostMenu.swift`
  - `Ghostgram/GGHooks/Core/GGAccountHooks.swift` (`peerBlockedDidChange`)
  - `submodules/TelegramCore/Sources/TelegramEngine/Privacy/BlockedPeers.swift`
  - `submodules/TelegramCore/Sources/State/AccountStateManagementUtils.swift`
- **Message, Media, Reply, Pinned & Chat List Hooks:**
  - `Ghostgram/GGHooks/UI/Chat/GGMessageDecorationHooks.swift` (`forcesSpoilers` overrides `revealsSpoilers`, `applyText`, `applySpoilers`, `hasMediaSpoiler`)
  - `Ghostgram/GGHooks/ChatListUI/GGChatListHooks.swift` & `submodules/ChatListUI/Sources/Node/ChatListItem.swift`
  - `submodules/TelegramUI/Components/Chat/ChatMessageInteractiveMediaNode/Sources/ChatMessageInteractiveMediaNode.swift`
  - `submodules/TelegramUI/Components/Chat/ChatMessageReplyInfoNode/Sources/ChatMessageReplyInfoNode.swift`
  - `submodules/TelegramUI/Sources/ChatPinnedMessageTitlePanelNode.swift`
- **Stickers, Animated Stickers & Big Emojis:**
  - `submodules/TelegramUI/Components/Chat/ChatMessageStickerItemNode/{BUILD,Sources/ChatMessageStickerItemNode.swift}`
  - `submodules/TelegramUI/Components/Chat/ChatMessageAnimatedStickerItemNode/{BUILD,Sources/ChatMessageAnimatedStickerItemNode.swift}`
  - Adds `"//submodules/InvisibleInkDustNode"` Bazel dep and overlays `MediaDustNode` with tap-to-reveal and cell-recycling reset via `spoilerMessageId: EngineMessage.Id?`.
- **Base Strings:** `Ghostgram/Strings/{en,ru,uk,ar}/ghostMode.json` + generated `GGStrings.swift` / `GGStringsData.swift`.

### 2. Complete Simplified Chinese (`zh`) Localization (`6e717e2e`)
All 29 namespaces (~2,300+ keys) translated and validated (`0 error(s), 0 warning(s)`):
- `Ghostgram/Strings/strings_model.py` (registers `"zh"` in `LANGUAGES` and `"zh": ["other"]` in `PLURAL_CATEGORIES`; keeps `COMPLETE_LANGUAGES = ["en", "ru"]`)
- `Ghostgram/Strings/tests/test_tools.py` & `Ghostgram/GGCore/Tests/GGLocalizationTests.swift`
- `Ghostgram/GGCore/Sources/Strings/GGLocalization.swift`:
  - `normalizedLanguageCode(_:)` maps common Chinese Telegram language pack codes (`zh`, `cn`, `hans`, `hant`, `chinese`) → `"zh"`.
  - `GGPluralRules.category(for:language:)` adds `case "zh": return .other`.
- `Ghostgram/GGSettingsUI/Sources/Screens/GGSettingsDataScreens.swift`: adds `"zh"` to `ggMenuLanguageCodes`.
- `Ghostgram/Strings/zh/*.json` (29 files, `"core.languageNativeName": "简体中文"`) + regenerated `GGStringsData.swift`.

### 3. CI Workflow, Zero-Dependency `AppGroupFix.dylib` & Docs (`bdb3887c`)
- `tools/AppGroupFix/AppGroupFix.m` (~94 lines, pure Objective-C + `<objc/runtime.h>`, links ONLY Apple system frameworks — NO `CydiaSubstrate` / `ElleKit`):
  - Uses `method_setImplementation` on `-[NSFileManager containerURLForSecurityApplicationGroupIdentifier:]`: preserves real App Group when available, falls back to `<Sandbox>/Library/Application Support/AppGroupFallback` only when `nil`.
  - Hooks concrete class cluster `object_getClass([NSURLSessionConfiguration defaultSessionConfiguration])` for `setSharedContainerIdentifier:` to clear the identifier when the real App Group is unavailable.
- `.github/workflows/build.yml`:
  - Uses `xcode-27` runner (Xcode 27.1 / iOS 27.1 SDK).
  - Runs `check.py --strict` and `test_tools.py`.
  - Compiles `AppGroupFix.dylib` (`-arch arm64 -mios-version-min=15.0 -fobjc-arc -O2 -Wall -Wextra -Werror -install_name @rpath/AppGroupFix.dylib`) and prints `file` + `otool -L`.
  - Builds `build-system/ci-configuration.json` from upstream `build-system/ghostgram-configuration.example.json` (preserving upstream `enable_icloud: false`, `enable_siri: false`) plus `TELEGRAM_API_ID` / `TELEGRAM_API_HASH` Secrets when present.
  - Refreshes expired `build-system/fake-codesigning/profiles/*.mobileprovision` (+3 years via `security cms -S`).
  - Restores/saves Bazel disk cache (`actions/cache/restore@v4` + `save@v4` with `if: always()`).
  - Uploads `.ipa` + `AppGroupFix.dylib` artifacts and optionally publishes a GitHub Release with SHA-256 checksums.
- `README.md` (Simplified Chinese) & `README.en.md` (English).

---

## Known Pitfalls & Verified Fixes

1. **White screen on launch with wildcard signing certificates (`Error 2`):**
   - Wildcard certificates lack App Group entitlements → `containerURL(forSecurityApplicationGroupIdentifier:)` returns `nil` → `AppDelegate.swift` exits before `makeKeyAndVisible()`.
   - Solution: Inject `AppGroupFix.dylib` when signing with wildcard certificates (TrollStore and explicit App Group certificates install the pure `.ipa` directly).
2. **`CloudKit` (`CKContainer.default()`) crash on launch:**
   - Avoid enabling `enable_icloud` on sideloaded builds; inherit `enable_icloud: false` and `enable_siri: false` from upstream `build-system/ghostgram-configuration.example.json`.
3. **Expired fake-codesigning provisioning profiles in Bazel:**
   - Upstream `.mobileprovision` files expired on `2026-10-30`; `.github/workflows/build.yml` refreshes them automatically (+3 years) after `ImportCertificates.py`.
4. **Xcode SDK mismatch (`UIView has no member 'reservedRegions'`):**
   - Ghostgram 13.1.1 requires Xcode 27.1 / iOS 27.1 SDK (`xcode-27` runner).
5. **Windows CRLF line endings failing macOS CI `check.py --strict`:**
   - Always normalize `\r\n` → `\n` on generated `GGStrings*.swift` and edited files.
6. **Optional Future Enhancement — Built-in Hidden QR Code Login:**
   - Upstream `Telegram-iOS` already contains full official QR login (`submodules/TelegramCore/Sources/TelegramEngine/Auth/AuthTransfer.swift` → `auth.exportLoginToken` → `tg://login?token=...`) in `submodules/AuthorizationUI/Sources/AuthorizationSequencePhoneEntryControllerNode.swift` (lines 507–509, 713–788), gated behind `#if DEBUG && false`.
   - Note: Apple Passkeys (`ASAuthorizationPlatformPublicKeyCredentialProvider`) cannot work on third-party re-signed builds due to iOS AASA (`telegram.org/.well-known/apple-app-site-association`) TeamID/BundleID enforcement; QR login via an already-logged-in official mobile client is the supported SMS-free alternative.
