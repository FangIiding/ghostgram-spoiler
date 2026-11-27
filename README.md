# Ghostgram Spoiler（简体中文版 / 拉黑消息自动剧透遮罩）

**简体中文** · [English](README.en.md) · [Русский](README.ru.md)

[![Build IPA](https://github.com/FangIiding/ghostgram-spoiler/actions/workflows/build.yml/badge.svg)](https://github.com/FangIiding/ghostgram-spoiler/actions/workflows/build.yml)
[![Latest Release](https://img.shields.io/github/v/release/FangIiding/ghostgram-spoiler?label=Release)](https://github.com/FangIiding/ghostgram-spoiler/releases/latest)
[![License: GPL v2](https://img.shields.io/badge/License-GPL%20v2-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-iOS%20(arm64)-lightgrey.svg)](https://github.com/FangIiding/ghostgram-spoiler/releases)

基于 [Ghostgram](https://github.com/ichmagmaus111/ghostgram)（[Telegram iOS 13.1.1](https://github.com/TelegramMessenger/Telegram-iOS)）的官方 Fork，坚持**对上游源码最小化改动**原则，仅在原版基础上叠加两项核心增强与透明的云端构建流程：

1. **拉黑用户消息自动剧透马赛克（Blocked-User Auto-Spoiler）**
2. **Ghostgram 设置全界面简体中文汉化（`zh`）**
3. **独立开源 `AppGroupFix.dylib`**：不侵入上游 `AppDelegate.swift`，通配符自签证书按需注入即可解决无 App Group 启动白屏

> **免责声明：** 本项目为非官方开源客户端，与 Telegram 官方及上游 Ghostgram 团队无隶属关系。所有 Release 产物（`.ipa` 与 `AppGroupFix.dylib`）均由本仓库公开的 GitHub Actions 工作流从源码直接编译生成。

---

## 核心新增特性

### 1. 拉黑用户消息自动剧透马赛克（Blocked-User Auto-Spoiler）
- **全消息类型覆盖**：在群组与频道中，已拉黑用户发送的 **文本、图片/视频/GIF/相册、普通贴纸、动态贴纸、大表情、回复预览、置顶消息栏以及聊天列表预览**，均自动覆上 Telegram 官方剧透马赛克。
- **点击临时查看**：不破坏聊天上下文，需要查看时轻点马赛克即可临时展开。
- **实时状态同步**：本地拉黑/取消拉黑或多端同步拉黑列表后立即生效，无需重启。
- **自由开关**：默认开启，可在 **设置 → Ghostgram → 隐私 → 幽灵模式 → 拉黑消息自动剧透遮罩** 中随时切换。

### 2. Ghostgram 设置全界面简体中文汉化（`zh`）
- 完整翻译全部 **29 个语言表（2,300+ 条词条）**，覆盖 Ghostgram 主菜单与所有子功能页面，并通过 `Ghostgram/Strings/check.py --strict` 零错误/零警告严格校验。
- **自动识别**：当 Telegram 使用常见中文语言包（`zh-hans-beta`、`zh-hans-raw`、`classic-zh-cn`、`zhcncc` 等）时自动切换为简体中文。
- **手动切换**：也可在 **设置 → Ghostgram → 更多 → Ghostgram 设置 → 语言** 中直接选择 **简体中文**（即时生效，无需重启）。

### 3. 纯净源码 + 独立开源 `AppGroupFix.dylib`
- **零侵入启动代码**：完全不修改上游 `AppDelegate.swift`，云端构建直接沿用上游 `build-system/ghostgram-configuration.example.json`（原生已关闭 iCloud 与 Siri）。
- **`AppGroupFix.dylib`**（源码见 [`tools/AppGroupFix/AppGroupFix.m`](tools/AppGroupFix/AppGroupFix.m)）：仅约 80 行纯 Objective-C，只链接 Apple 原生 `Foundation.framework`（**无 CydiaSubstrate / ElleKit 依赖**，支持任意非越狱 iOS 设备）。当真实 App Group 存在时原样放行；仅在无 App Group（返回 `nil`）时自动回退至 `Library/Application Support/AppGroupFallback`。

---

## 下载与安装（iOS）

前往 [Releases 页面](https://github.com/FangIiding/ghostgram-spoiler/releases) 下载最新版本的 `.ipa`（以及按需下载同页附带的 `AppGroupFix.dylib`）：

| 安装方式 | 是否需要注入 `AppGroupFix.dylib` | 说明 |
| --- | --- | --- |
| **TrollStore（巨魔商店）** | **不需要** | 直接安装 `.ipa`，永久有效 |
| **带 App Group 的显式开发者证书 / AltStore / SideStore** | **不需要** | 直接签名安装 `.ipa` |
| **个人通配符证书（全能签 / ESign / Feather / 轻松签等）** | **需要** | 在签名工具里导入 `.ipa`，同时勾选注入本仓库发布的 `AppGroupFix.dylib` 后签名安装即可（不注入会因缺少 App Group 权限启动白屏） |

### 启用中文与检查开关
- **简体中文**：若 Telegram 已使用常见中文语言包会自动生效；否则在 **Settings → Ghostgram → More → Ghostgram → Language** 选择 **简体中文**。
- **拉黑自动剧透**：默认开启，可在 **设置 → Ghostgram → 隐私 → 幽灵模式 → 拉黑消息自动剧透遮罩** 中切换。

---

## 云端编译（GitHub Actions）

无需本地 Mac，Fork 本仓库后即可在 **Actions → Build Ghostgram IPA (Blocked-User Auto-Spoiler) → Run workflow** 一键云端打包（默认 `configuration: release_arm64`、`runner: xcode-27`）：

- 自动执行 `Ghostgram/Strings/check.py --strict` 与字符串单元测试
- 自动编译零依赖 `AppGroupFix.dylib`（`arm64`）
- 自动续期过期假签名描述文件、复用 Bazel 磁盘缓存
- 勾选 `create_release` 即可自动发布包含 `.ipa` + `AppGroupFix.dylib` 与 SHA-256 校验表的 GitHub Release

本地 macOS 编译步骤请见 [English README](README.en.md#building-locally-macos)。

---

## 最小化提交结构（相对上游 `ichmagmaus111/ghostgram`）

本仓库仅领先上游 **3 个清晰可审计的 commit**（可直接在 GitHub 点击 **Compare** 逐行核对）：

1. `feat: auto-spoiler messages, media and stickers from blocked users` — 拉黑用户消息/媒体/贴纸自动剧透功能
2. `i18n: add complete Simplified Chinese (zh) localization` — 全部 29 个简体中文语言表与语言切换支持
3. `ci: add GitHub Actions IPA & AppGroupFix.dylib build and docs` — 云端构建工作流、独立 `AppGroupFix.dylib` 源码与中英文文档

---

## 开源协议与上游致谢

- 本项目遵循 **[GNU General Public License v2.0 (GPL-2.0)](LICENSE)** 协议开源，与上游 [Telegram-iOS](https://github.com/TelegramMessenger/Telegram-iOS) 及 [Ghostgram](https://github.com/ichmagmaus111/ghostgram) 保持一致。
- 第三方依赖库各自保留其原始许可协议，可在应用内 **设置 → Ghostgram → 关于 → 第三方组件** 查看。
- 二次分发请遵守 GPL-2.0 与 [Telegram 开发者规范](https://github.com/TelegramMessenger/Telegram-iOS#creating-your-telegram-application)（使用自有 `api_id`、不得冒充官方 Telegram、保护用户隐私并公开修改后的源码）。
- **无担保声明**：本软件按“现状”提供，不附带任何明示或暗示的担保。
