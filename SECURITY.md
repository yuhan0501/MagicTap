# Security Policy

## Supported Versions

Only the latest published release receives security updates and bug fixes.

| Version | Supported |
| ------- | --------- |
| 1.0.x   | Yes       |
| < 1.0.0 | No        |

## Reporting a Vulnerability

If you discover a security vulnerability in MagicTap, please **do not** open a public issue.

Instead, report it privately via one of the following channels:
- **GitHub Security Advisories**: [Report a vulnerability](https://github.com/yuhan0501/MagicTap/security/advisories/new)
- **Website**: [https://magictap.himenu.vip](https://magictap.himenu.vip)

Please include steps to reproduce, affected version, macOS version, and potential impact. We aim to acknowledge reports within 72 hours and coordinate a fix before public disclosure.

## Technical Transparency

MagicTap is an open-source utility distributed outside the Mac App Store using **Apple Developer ID signing, Hardened Runtime, and Apple Notarization**. It cannot run inside the Mac App Store App Sandbox for two architectural reasons:

1. **Accessibility & `CGEventTap`** — Required to synthesize tap-to-click actions, smooth tap-and-a-half drags, drag lock, and pinch-to-zoom events, and to suppress accidental inertial scroll during drag operations. MagicTap tags all synthetic events with `kCGEventSourceUserData = 'MTAP'` to cleanly distinguish them from physical mouse clicks.
2. **`MultitouchSupport.framework`** — MagicTap's minimal C bridge (`Sources/CMultitouchBridge/MTBridge.c`) dynamically loads Apple's system `MultitouchSupport.framework` solely to read raw capacitive contact frames from external Magic Mice. Magic Trackpads (family IDs `128–135`) and built-in trackpads are explicitly ignored.

MagicTap collects **zero telemetry**, embeds **no third-party SDKs**, and makes **no background network requests**. The only network request MagicTap ever performs is a user-initiated check against the GitHub Releases API when you click **Check for Updates…**.
