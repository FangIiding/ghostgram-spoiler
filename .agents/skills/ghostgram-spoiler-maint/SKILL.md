---
name: ghostgram-spoiler-maint
description: >-
  Maintain, update, localize, build, and release the FangIiding/ghostgram-spoiler
  iOS Telegram client fork (Ghostgram 13.1.1 + blocked-user auto-spoiler mosaic +
  Simplified Chinese UI + zero-dependency AppGroupFix.dylib). Use this skill whenever
  modifying Ghostgram features, updating Simplified Chinese translations, syncing
  upstream ichmagmaus111/ghostgram, running GitHub Actions IPA/dylib builds or
  Releases, or troubleshooting iOS sideloading issues for Ghostgram.
---

# Ghostgram Spoiler Maintenance & Build Runbook

## Repository Overview

| Item | Value |
| --- | --- |
| **Repository** | `https://github.com/FangIiding/ghostgram-spoiler` (Official Public Fork of `ichmagmaus111/ghostgram`, branch `main`) |
| **Upstream Remote** | `https://github.com/ichmagmaus111/ghostgram.git` |
| **Optional CI Secrets** | `TELEGRAM_API_ID` & `TELEGRAM_API_HASH` (GitHub Actions Repository Secrets; never commit or log raw values) |
| **CI Runner** | GitHub Actions `xcode-27` (Xcode 27.1 / iOS 27.1 SDK) |
| **Sideloading Support** | Pure `.ipa` works directly on TrollStore / explicit App Group certificates; wildcard certificates without App Group entitlements should inject the accompanying `AppGroupFix.dylib` |

For the full file-level architecture, commit map, and pitfall catalog, read [architecture.md](./references/architecture.md).

---

## Core Engineering Rules

1. **Maintain Minimal Upstream Diff:**
   - Keep fork changes cleanly separated by concern:
     1. Blocked-user auto-spoiler mosaic (`feat: auto-spoiler messages, media and stickers from blocked users`)
     2. Complete Simplified Chinese (`zh`) localization (`i18n: add complete Simplified Chinese (zh) localization`)
     3. Cloud build workflow, `tools/AppGroupFix/AppGroupFix.m`, and bilingual docs (`ci: add GitHub Actions IPA & AppGroupFix.dylib build and docs`)
   - **Do not patch upstream `AppDelegate.swift`** — keep App Group fallback isolated in `tools/AppGroupFix/AppGroupFix.m`.
   - Keep `.github/workflows/build.yml` based on upstream `build-system/ghostgram-configuration.example.json` (which already disables iCloud and Siri).
2. **Enforce LF (`\n`) Line Endings:**
   - When running `Ghostgram/Strings/generate.py` on Windows, normalize `\r\n` → `\n` on generated Swift files (`GGStrings.swift`, `GGStringsData.swift`) before committing so macOS CI `check.py --strict` matches byte-for-byte.
3. **Strict Pre-Push Validation (Required After Any String Edit):**
   ```sh
   python3 Ghostgram/Strings/generate.py
   python3 Ghostgram/Strings/check.py --strict
   python3 Ghostgram/Strings/tests/test_tools.py
   ```
   - Must report `check.py: 0 error(s), 0 warning(s)` and `Ran 17 tests ... OK`.
   - Simplified Chinese (`zh`) CLDR plural rules use **only `#other`** (do not emit `#one` in `Ghostgram/Strings/zh/*.json`; preserve every `{placeholder}` name verbatim).
4. **Swift `-warnings-as-errors` & Bazel Hygiene:**
   - Avoid unused variables/imports; any compiler warning fails CI.
   - Verify Bazel `BUILD` dependencies when adding imports (e.g. `"//submodules/InvisibleInkDustNode"`; use `EngineMessage.Id` rather than bare `MessageId` where `Postbox` is not a direct dep).

---

## Standard Workflows

### 1. Building & Releasing via GitHub Actions
1. Push verified changes to `main`.
2. Trigger **Actions → Build Ghostgram IPA (Blocked-User Auto-Spoiler) → Run workflow**:
   - Branch: `main`
   - `configuration`: `release_arm64`
   - `runner`: `xcode-27`
   - `create_release`: `true` (publishes both `.ipa` and `AppGroupFix.dylib` with SHA-256 checksums)
3. Expected build duration:
   - **Warm Bazel cache** (config/UI-only changes): ~9–20 minutes.
   - **Cold cache or `GGCore`/`TelegramCore` changes**: ~45–110 minutes.
4. Verify in job logs:
   - `Validate Ghostgram localization strings` passes (`0 error(s), 0 warning(s)`).
   - `Build AppGroupFix.dylib` compiles cleanly (`-Wall -Wextra -Werror`) and `otool -L` links only Apple system frameworks (`Foundation`, `CoreFoundation`, `libobjc`, `libSystem`).
   - `Prepare build configuration` masks `api_id` as `'***'` when custom Secrets are configured.

### 2. Syncing Upstream `ichmagmaus111/ghostgram` Updates
1. Fetch upstream: `git fetch upstream main`
2. Rebase the fork commits onto `upstream/main` and resolve any conflicts cleanly.
3. Run `python3 Ghostgram/Strings/check.py --strict` to identify any newly added English keys missing from `Ghostgram/Strings/zh/*.json`.
4. Translate only the missing keys (keeping `#other`-only plurals), re-run `generate.py` (with LF endings), and confirm `0 error(s), 0 warning(s)` + `17/17 tests OK`.
5. Push and run the GitHub Actions workflow to produce the updated `.ipa` and `AppGroupFix.dylib`.

### 3. Preparing Clean Upstream PRs
- **Never open a PR directly from `main`** (it includes fork-specific CI, `AppGroupFix.m`, and bilingual README).
- **Pure `zh` Localization PR:** Branch from `upstream/main`, cherry-pick the localization commit, remove custom keys (`ghostMode.blocked.spoilerToggle` / `spoilerToggleInfo`) from `Ghostgram/Strings/zh/ghostMode.json`, add `zh` test assertions in `GGLocalizationTests.swift`, regenerate, and verify `check.py --strict`.
- **Blocked-Spoiler Feature PR:** Branch from `upstream/main`, cherry-pick the feature commit, switch `spoilerBlockedMessages` default from `true` to `false` (opt-in for upstream users), and factor shared sticker spoiler overlay code under `Ghostgram/` to minimize `submodules/` diff.
