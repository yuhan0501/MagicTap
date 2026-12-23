# Changelog

All notable changes to MagicTap will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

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

[Unreleased]: https://github.com/yuhan0501/MagicTap/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/yuhan0501/MagicTap/releases/tag/v1.0.0
