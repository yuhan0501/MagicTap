<p align="center">
  <img src="docs/logo.png" width="128" alt="MagicTap Logo">
</p>

<h1 align="center">MagicTap</h1>

<p align="center">
  <b>Precision zone tap-to-click, palm rejection, dual drag modes, smooth pinch zoom & live calibration for the Apple Magic Mouse.</b><br>
  <a href="https://magictap.himenu.vip">Website</a> · <a href="https://github.com/yuhan0501/MagicTap/releases">Releases</a> · <b>English</b> · <a href="README_zh.md">简体中文</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-13%2B-blue" alt="macOS 13+">
  <img src="https://img.shields.io/badge/arch-arm64%20%7C%20x86__64-informational" alt="Universal Binary">
  <img src="https://img.shields.io/badge/Apple-Notarized-success" alt="Apple Notarized">
  <img src="https://img.shields.io/badge/dependencies-zero-brightgreen" alt="Zero Dependencies">
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="MIT License">
</p>

<p align="center">
  <a href="https://magictap.himenu.vip/#surface">
    <img src="docs/magictap-hero.gif" width="760" alt="MagicTap — Interactive touch surface, palm rejection, dual drag modes &amp; pinch zoom for Apple Magic Mouse">
  </a>
</p>

<p align="center">
  <a href="https://magictap.himenu.vip/#surface"><b>Try Interactive Touch Surface Online →</b></a> · <a href="https://github.com/yuhan0501/MagicTap/releases/latest"><b>Download Universal DMG</b></a> · <code>brew install --cask yuhan0501/tap/magictap</code>
</p>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/preview-surface.png" alt="Interactive Touch Surface, Palm Deadzone &amp; Heatmap"><br>
      <sub><b>Interactive Touch Surface, Palm Deadzone &amp; Heatmap</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/preview-gestures.png" alt="Dual Two-Finger Drag Modes &amp; Smooth Pinch-to-Zoom"><br>
      <sub><b>Dual Two-Finger Drag Modes &amp; Smooth Pinch-to-Zoom</b></sub>
    </td>
  </tr>
</table>

---

## Why MagicTap?

Apple ships tap-to-click and smooth pinch gestures on Magic Trackpads, not on Magic Mice. MagicTap gives your Magic Mouse a silent, zero-latency, deeply customizable touch engine built cleanly in **Swift + SwiftUI** with a minimal C bridge for raw multitouch frames — **zero third-party dependencies**, signed with Apple Developer ID and notarized.

## Features

- **Interactive Touch Surface & Heatmap**
  - Drag the rear palm deadzone (`minY`), zone split line (`splitX`), and side margins directly on the Magic Mouse silhouette.
  - Real-time active contact ellipses displaying `(y, size, majorAxis)` with color-coded states (`Left`, `Middle`, `Right`, `Drag`, `Pinch`, `Resting`, `Blocked`).
  - Toggleable heatmap overlay showing accepted fingertip hits vs. blocked palm/rear contacts, plus a dedicated pinch zoom sensitivity slider (`0.4x–2.5x`).
- **Dual Two-Finger Drag Modes & Tap-and-a-Half Drag**
  - **Left Double-Tap & Hold Drag**: tap the left zone once, then within `320 ms` place your finger back on the left zone and move (`>= 4 px`) to drag cleanly (`clickCount = 1`).
  - **Two-Finger Toggle Drag (Lock)**: two-finger tap locks or unlocks dragging (a single clean tap also releases), shown with a **purple locked** floating click-through cursor indicator.
  - **Two-Finger Hold to Drag (Release to Drop)**: land two fingers simultaneously (`<= 100 ms`) and move the cursor (`>= 4 px` within `0.60 s`) to drag continuously; lifting either finger releases after a `70 ms` capacitive-flicker grace window, shown with a **blue unlocked** cursor indicator.
  - Dedicated high-priority `CGEventTap` thread rewrites `MouseMoved` → `LeftMouseDragged`, suppresses accidental inertial scroll during drag, and tags synthetic events (`kCGEventSourceUserData = 'MTAP'`) to cleanly separate physical clicks from synthetic drags.
- **Native Smooth Two-Finger Pinch-to-Zoom**
  - Synthesizes native macOS magnify gesture events (`CGEvent` gesture lifecycle) for smooth, continuous zooming centered on the cursor across Safari, Chrome, Preview, Photos, Figma, Maps, and more.
  - Aspect-corrected physical millimeter distance tracking with adjustable sensitivity (`0.4x–2.5x`).
  - Automatically suppresses native scroll/two-finger swipe during pinch and for `200 ms` afterward to eliminate inertial scroll tail.
  - Mutually exclusive with two-finger hold-drag and tap chords, so spreading fingers zooms while moving the cursor drags — never both at once.
- **Profiles, Custom Rules & Auto-Switching**
  - Built-in presets: *Right-Handed Default*, *Left-Handed Mirror*, *Three-Zone Browser*, and *Strict Palm Guard*.
  - Create, duplicate, rename, delete, and **JSON import/export** custom profiles (backward-compatible with older configs).
  - Bind app Bundle IDs to automatically switch profiles when the frontmost application changes.
- **Zero-Delay Clicks & Smart Palm Rejection**
  - Pure zone-based left/right/middle clicks trigger immediately on lift (0 ms artificial wait).
  - Strict zone isolation: blocked rear/edge/seam contacts never interfere with active front-zone taps or trigger scroll cooldown.
  - Resting-finger friendly: resting your middle finger on the right side never blocks an index tap on the left.
  - Multi-layer filtering for hover touches, ultra-short glitches, oversized contacts (`size` / `majorAxis`), cursor travel, scrolling + `150 ms` cooldown, and simultaneous landing.
- **Bespoke Vector Status Bar Icon, Charts, Calibration & Updates**
  - Custom `18×18 pt` CoreGraphics template menu bar icon adapting cleanly to Light and Dark Mode across 6 states: *Active*, *Disconnected*, *Disabled*, *Hold-Drag*, *Drag Lock*, and *Needs Permission*.
  - Native SwiftUI `Charts`: outcome breakdown bar chart and touch signature scatter plot (`duration` vs. `size`) with live threshold guide lines.
  - Guided 3-step calibration wizard (5 left taps → 5 right taps → 4 rear/palm brushes) that mutes clicks temporarily and recommends personalized thresholds.
  - Bilingual UI (**English** & **Simplified Chinese**), automatically matching your macOS system language, plus an OS-version-aware permission onboarding guide.
  - Single-instance launch guard and optional manual **Check for Updates…** against GitHub Releases.

## Gestures at a Glance

| Trigger | Default Action | Available Options |
| :--- | :--- | :--- |
| Left Zone Tap | Left Click | Disabled, Left/Right/Middle/Double Click, Toggle Drag, Shortcut |
| Right Zone Tap | Right Click | Disabled, Left/Right/Middle/Double Click, Toggle Drag, Shortcut |
| Middle Zone Tap | Disabled | Enable Middle Zone first; same actions as above |
| Left Double-Tap & Hold | Drag Hold | Disabled, Drag Hold |
| Two-Finger Gesture | Toggle Drag (Lock) | **Toggle Drag (Lock)**, **Hold to Drag (Release to Drop)**, Clicks, Shortcut, Disabled |
| Three-Finger Tap | Disabled | Disabled, Clicks, Toggle Drag, Shortcut |
| Two-Finger Pinch | Pinch to Zoom | Disabled, Pinch to Zoom (`0.4x–2.5x` sensitivity) |

## Requirements & Compatibility

- **macOS 13.0 (Ventura)** or later (`arm64` / `x86_64` Universal Binary)
- **Apple Magic Mouse**:
  - Magic Mouse 1 & Magic Mouse 2 (Lightning) — supported out of the box
  - Magic Mouse (USB-C, A3204) — supported on **macOS Sequoia 15.1+** (earlier macOS versions do not enable native Multi-Touch drivers for A3204)
- Built-in MacBook trackpads and external Magic Trackpads (family IDs `128–135`) are automatically ignored.
- Building from source requires Xcode Command Line Tools (`xcode-select --install`).

## Installation

### Download Notarized Release (Recommended)

1. Download `MagicTap-1.0.0-universal.dmg` from [GitHub Releases](https://github.com/yuhan0501/MagicTap/releases).
2. Open the DMG and drag **MagicTap** into **Applications**.
3. Launch MagicTap and follow the built-in permission onboarding guide:
   - **macOS 27.3+**: **System Settings → Privacy & Security → System & App Protection Override** → click **+** (or pick MagicTap under **Recent Requests**) and allow **Override System Protections** (global) so taps and drags work across the Desktop and all apps.
   - **macOS 27.0–27.2**: **System Settings → Privacy & Security → Device Control and Data Access** → enable **MagicTap**.
   - **macOS 13–26**: **System Settings → Privacy & Security → Accessibility** → enable **MagicTap**.

> **Why does macOS 27.3+ mention hidden photos, browsing history, or monitoring everything?**  
> That checklist is Apple's fixed worst-case warning shown for *any* app that sends global mouse events (`CGEvent`). MagicTap cannot customize or trim those items. It only reads external Magic Mouse capacitive frames and mouse/scroll/gesture events — it **never** registers keyboard listeners and **never** accesses Photos, browser history, passwords, files, or screen contents (see [`SECURITY.md`](SECURITY.md)). If you prefer to hide the blue Live Activity badge in the menu bar while MagicTap runs, click the **(i)** button next to MagicTap in **System & App Protection Override**.

Release builds are signed with an **Apple Developer ID Application** certificate, Hardened Runtime enabled, and notarized by Apple (no Gatekeeper warnings). Updating to a newer signed release preserves your permission.

### Homebrew Cask

Install the notarized Universal binary directly via the official tap [`yuhan0501/homebrew-tap`](https://github.com/yuhan0501/homebrew-tap) (recipe mirrored at [`packaging/homebrew/magictap.rb`](packaging/homebrew/magictap.rb)):

```bash
brew install --cask yuhan0501/tap/magictap
```

### Build from Source

```bash
git clone https://github.com/yuhan0501/MagicTap.git
cd MagicTap

# Run unit tests
swift test

# Build release bundle (auto-detects Developer ID if available, or pass --adhoc)
chmod +x build.sh
./build.sh
```

Build options:
- `./build.sh --no-install` — build `build/MagicTap.app` without installing.
- `./build.sh --universal` — build a universal binary (`arm64` + `x86_64`).
- `./build.sh --adhoc` — sign locally with an ad-hoc signature.
- `./scripts/release.sh` — test, build universal, notarize, staple, package DMG/ZIP, and emit `dist/SHA256SUMS.txt`.

## Architecture

```text
MagicTap/
├── Sources/
│   ├── CMultitouchBridge/   # Minimal C bridge dynamically loading MultitouchSupport.framework
│   ├── MagicTapCore/        # Pure, unit-tested Swift models, zone classifier, gesture engine & calibrator
│   └── MagicTap/            # AppKit menu bar, vector StatusBarIcon, CGEventTap interceptor, store & SwiftUI UI
├── Tests/MagicTapCoreTests/ # Deterministic XCTest suite (gesture engine, drag modes, pinch zoom, version parser)
├── packaging/               # Homebrew Cask recipe & release packaging files
├── scripts/                 # Brand asset generator & notarized release script
├── resources/               # AppIcon.icns, entitlements, PrivacyInfo.xcprivacy & en / zh-Hans strings
└── build.sh                 # Release build, app bundle packaging, signing & /Applications install
```

## Privacy, Security & Troubleshooting

- **Zero telemetry**: no analytics, no crash reporting, no third-party SDKs, and no background network requests (see [`PRIVACY.md`](PRIVACY.md) and `resources/PrivacyInfo.xcprivacy`).
- **Permission transparency**: why MagicTap requires Accessibility / System & App Protection Override and loads `MultitouchSupport.framework` is documented in [`SECURITY.md`](SECURITY.md).
- **Local logs** (bounded, no keystrokes or screen content):
  - Runtime log (~256 KB max): `~/Library/Logs/magictap.log`
  - Event ring log (150 lines / 32 KB max): `~/Library/Logs/magictap-events.log`
- **Permission prompt after local rebuild**: Ad-hoc rebuilds change the binary hash and cause macOS to invalidate trust. Click **Reset & Ask Again** in the MagicTap permission guide to clear the stale entry and re-authorize quickly.

## Regenerate Brand Assets

```bash
swift scripts/generate_brand_assets.swift
iconutil -c icns MagicTap.iconset -o resources/AppIcon.icns
rm -rf MagicTap.iconset
```

## Contributing

Contributions, bug reports, and feature ideas are welcome! Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) and review [`CHANGELOG.md`](CHANGELOG.md) before opening a pull request.

## License

[MIT License](LICENSE) © 2026 yuhan0501
