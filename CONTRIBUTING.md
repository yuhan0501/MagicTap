# Contributing to MagicTap

Thank you for your interest in contributing to MagicTap!

## Prerequisites

- macOS 13.0 (Ventura) or later
- Xcode Command Line Tools (`xcode-select --install`) or full Xcode
- An Apple Magic Mouse (for manual hardware testing)

## Local Development

```bash
git clone https://github.com/yuhan0501/MagicTap.git
cd MagicTap

# Run unit tests
swift test

# Build an ad-hoc signed app bundle without installing
./build.sh --no-install --adhoc

# Build a universal binary (arm64 + x86_64) without installing
./build.sh --no-install --universal --adhoc

# Build and install to /Applications/MagicTap.app
./build.sh
```

## Architecture Overview

- `Sources/CMultitouchBridge/` — Minimal C bridge dynamically loading `MultitouchSupport.framework`. Keep locking strictly outside driver start/stop callbacks to prevent AB-BA deadlocks.
- `Sources/MagicTapCore/` — Pure, deterministic Swift models, zone classifier, gesture state machine, guided calibrator, and `AppVersion` parser. No AppKit or private framework imports; all core logic should be covered by unit tests.
- `Sources/MagicTap/` — Menu bar app, `CGEventTap` input interceptor (dedicated background thread), event synthesizer, profile storage, bounded ring logger, update checker, and SwiftUI dashboard.
- `Tests/MagicTapCoreTests/` — Deterministic `XCTest` suite covering gesture detection, rejection rules, drag lock, pinch zoom, JSON compatibility, and version parsing.

## Pull Request Checklist

- [ ] `swift test` passes with zero failures.
- [ ] `./build.sh --no-install --adhoc` builds cleanly (and `--universal` if you touched C bridge or linker settings).
- [ ] New UI text is localized in both `resources/loc/en.lproj/Localizable.strings` and `resources/loc/zh-Hans.lproj/Localizable.strings`.
- [ ] Changes to `MagicTapCore` include corresponding `XCTest` cases.
- [ ] No certificates, keys, logs, or build artifacts are committed.
- [ ] Update `CHANGELOG.md` under `[Unreleased]` for user-visible changes.

## Releasing

Release signing, notarization, SLSA Build Provenance attestations, Draft Release publishing, Homebrew tap sync, and the one-time GitHub security checklist are documented in [`docs/RELEASE_WORKFLOW.md`](docs/RELEASE_WORKFLOW.md).

## Reporting Bugs

Please open an issue at [GitHub Issues](https://github.com/yuhan0501/MagicTap/issues) and include your macOS version, Magic Mouse generation, MagicTap version, and relevant excerpts from `~/Library/Logs/magictap.log` or `~/Library/Logs/magictap-events.log` (review them first to ensure nothing sensitive is included).
