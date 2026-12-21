<p align="center">
  <img src="docs/logo.png" width="128" alt="MagicTap Logo">
</p>

<h1 align="center">MagicTap</h1>

<p align="center">
  <b>Precision zone tap-to-click, palm rejection, tap-and-a-half drag & live calibration for the Apple Magic Mouse.</b><br>
  <b>English</b> · <a href="README_zh.md">简体中文</a>
</p>

---

## Why MagicTap?

Apple ships tap-to-click on Magic Trackpads, not on Magic Mice. MagicTap gives your Magic Mouse a silent, deeply customizable, zero-latency touch engine built cleanly in **Swift + SwiftUI** with a minimal C bridge for raw multitouch frames.

## Features

- **Interactive Touch Surface & Heatmap**
  - Drag the rear palm deadzone (`minY`), zone split line (`splitX`), and side margins directly on the Magic Mouse silhouette.
  - Real-time active contact ellipses displaying `(y, size, majorAxis)` with color-coded zones (`Left`, `Middle`, `Right`, `Drag`, `Resting`, `Blocked`).
  - Toggleable heatmap overlay showing accepted fingertip hits vs. blocked palm/rear contacts.
- **Profiles, Custom Rules & Auto-Switching**
  - Built-in presets: *Right-Handed Default*, *Left-Handed Mirror*, *Three-Zone Browser*, and *Strict Palm Guard*.
  - Create, duplicate, rename, delete, and **JSON import/export** custom profiles.
  - Map 6 triggers (*Left Tap*, *Right Tap*, *Middle Tap*, *Left Double-Tap & Hold*, *Two-Finger Tap*, *Three-Finger Tap*) to clicks, double-clicks, drag hold, or custom keyboard shortcuts (with interactive key recording).
  - Bind app Bundle IDs to automatically switch profiles when the frontmost application changes.
- **Zero-Delay Clicks & Smart Rejection Engine**
  - Pure zone-based left/right/middle clicks trigger immediately on lift (0 ms artificial wait).
  - Strict zone isolation: blocked rear/edge/seam contacts never interfere with active front-zone taps or trigger scroll cooldown.
  - Resting-finger friendly: resting your middle finger on the right side never blocks an index tap on the left.
  - Multi-layer filtering for hover touches, ultra-short glitches, oversized contacts (`size` / `majorAxis`), cursor travel, scrolling + 150 ms cooldown, and simultaneous landing.
- **Double-Tap & Hold Drag**
  - Tap the left zone once, then within `320 ms` place your finger back on the left zone and move the mouse (`>= 4 px`) to drag cleanly (`clickCount = 1`).
  - Lock-safe `CGEventTap` rewrites `MouseMoved` → `LeftMouseDragged` and suppresses accidental inertial scroll during drag.
  - Synthetic event tagging (`kCGEventSourceUserData = 'MTAP'`) cleanly distinguishes real physical mouse clicks from synthetic drags.
  - Includes a `70 ms` capacitive-flicker grace window to keep drags rock-solid across brief touch dropouts.
- **Analytics Charts & 30-Second Calibration Wizard**
  - Native SwiftUI `Charts`: outcome breakdown bar chart and touch signature scatter plot (`duration` vs. `size`) with live threshold guide lines.
  - Guided 3-step calibration wizard (5 left taps → 5 right taps → 4 rear/palm brushes) that temporarily mutes clicks and recommends personalized thresholds.

## Architecture

```text
MagicTap/
├── Sources/
│   ├── CMultitouchBridge/   # Minimal C bridge loading MultitouchSupport.framework
│   ├── MagicTapCore/        # Pure, unit-tested Swift models, zone classifier, gesture engine & calibrator
│   └── MagicTap/            # AppKit menu bar, CGEventTap interceptor, profile store & SwiftUI dashboard
├── Tests/MagicTapCoreTests/ # Deterministic XCTest suite for gesture & drag state machines
├── scripts/                 # Pure CoreGraphics vector icon & logo generator
├── resources/               # AppIcon.icns & en / zh-Hans Localizable.strings
└── build.sh                 # Release build, app bundle packaging, signing & /Applications install
```

## Requirements

- macOS 13.0 or later
- Apple Magic Mouse (any generation)
- Xcode Command Line Tools (`xcode-select --install`)

## Build, Test & Install

```bash
git clone https://github.com/yuhan/MagicTap.git
cd MagicTap

# Run unit tests
swift test

# Build release bundle, ad-hoc sign, and install to /Applications/MagicTap.app
chmod +x build.sh
./build.sh
```

Options:
- `./build.sh --no-install` — build `build/MagicTap.app` without installing.
- `SIGN_ID="Developer ID Application: Your Name (TEAMID)" ./build.sh` — sign with a Developer ID certificate.

After launching **MagicTap**, allow it in **System Settings → Privacy & Security → Accessibility**.

> Note: When rebuilding locally with ad-hoc signing, macOS resets Accessibility trust because the binary hash changes. Click **Reset & ask again** in the prompt to re-authorize quickly.

## Regenerate Brand Assets

```bash
swift scripts/generate_brand_assets.swift
iconutil -c icns MagicTap.iconset -o resources/AppIcon.icns
rm -rf MagicTap.iconset
```

## License

[MIT License](LICENSE) © 2026 yuhan
