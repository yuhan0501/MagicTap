# Changelog

All notable changes to MagicTap will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.1] - 2026-12-24

### Added
- OS-version-aware bilingual (`en` / `zh-Hans`) permission onboarding guide (`MacOSPermissionModel` + `PermissionGuideView`) tailored for macOS 13–26 (**Accessibility**), macOS 27.0–27.2 (**Device Control and Data Access**), and macOS 27.3+ (**System & App Protection Override**), with a transparency card explaining Apple's generic warning checklist, Live Activity hide tip, and `0.75s` live trust polling.
- Non-intrusive Dashboard permission banner and clickable sidebar status pill wired to the permission guide.
- Updated `README.md`, `README_zh.md`, `SECURITY.md`, and `PRIVACY.md` with macOS 27.3+ permission scope documentation and bilingual UI notes.
- Hardened CI and release automation: `check_localization.py`, `shellcheck`, `extract_changelog.py`, SLSA Build Provenance Attestations, Draft Release creation, prerelease detection, `homebrew-tap.yml` automatic cask sync, Dependabot, SHA-pinned Actions, `macos-26` runner pinning, and `docs/RELEASE_WORKFLOW.md`.

### Fixed
- Simplified `CGEventMask` construction in `InputInterceptor.swift` to avoid a Swift 6.1 type-checker timeout on CI runners.
- Forwarded `--keychain` explicitly to `xcrun notarytool submit` in `scripts/release.sh` for reliable temporary keychain notarization in CI.

## [1.0.0] - 2026-12-23

### Added
- Interactive Magic Mouse touch surface with live contact ellipses, rear palm deadzone (`minY`), zone split (`splitX`), side margins, and toggleable heatmap overlay.
- Customizable gesture rules across 7 triggers (*Left Tap*, *Right Tap*, *Middle Tap*, *Left Double-Tap & Hold*, *Two-Finger Tap*, *Three-Finger Tap*, *Two-Finger Pinch*) with shortcut recording.
- Tap-and-a-half drag with `CGEventTap` rewriting, inertial scroll suppression, `70 ms` capacitive flicker grace, and synthetic event tagging (`'MTAP'`).
- Two-finger drag modes selectable per profile: **Toggle Drag (Lock)** with purple locked cursor indicator and **Hold to Drag (Release to Drop)** with blue unlocked cursor indicator, simultaneous-landing arming (`<= 100 ms`), and `70 ms` flicker grace on either finger lift.
- Native smooth two-finger pinch-to-zoom (`CGEvent` gesture lifecycle) with aspect-corrected distance tracking, adjustable sensitivity (`0.4x–2.5x`), inertial scroll/swipe suppression, and mutual exclusion with two-finger drag and chords.
- Bespoke `18×18 pt` CoreGraphics vector template menu bar icon covering active, disconnected, disabled, hold-drag, drag-lock, and missing-permission states.
- Native SwiftUI `Charts` analytics (outcome breakdown and touch signature scatter plot) and 30-second guided calibration wizard.
- Single-instance launch guard that reopens the Dashboard when launched again.
- Manual GitHub Releases update checker in the status bar menu and About window.
- Apple Developer ID signing, Hardened Runtime, notarization, stapled universal binary (`arm64` + `x86_64`), DMG/ZIP packaging, `SHA256SUMS.txt`, and `PrivacyInfo.xcprivacy`.
- English (`en`) and Simplified Chinese (`zh-Hans`) localization.

### Fixed
- Isolated `CGEventTap` on a dedicated high-priority run loop thread with timeout circuit breaker.
- Prevented `MTBridge` AB-BA deadlocks and menu bar lockups during device callbacks.
- Tracked active scroll motion accurately with a bounded ring-buffer event log (`~/Library/Logs/magictap-events.log`).

[Unreleased]: https://github.com/yuhan0501/MagicTap/compare/v1.0.1...HEAD
[1.0.1]: https://github.com/yuhan0501/MagicTap/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/yuhan0501/MagicTap/releases/tag/v1.0.0
