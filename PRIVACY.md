# Privacy Policy

**Effective date:** December 23, 2026

MagicTap is designed to keep all data strictly on your Mac.

## Data Collection

- **No tracking**: MagicTap does not track you across apps or websites.
- **No analytics or telemetry**: MagicTap collects zero usage statistics, crash reports, or device identifiers.
- **No accounts or cloud sync**: MagicTap requires no sign-in and sends no touch data off your device.

## Local Storage

MagicTap stores only local configuration and bounded diagnostic logs inside your home folder:

- **Configuration & preferences**: `~/Library/Application Support/MagicTap/config.json` and standard `UserDefaults` (`vip.himenu.magictap`).
- **Runtime log (max ~256 KB)**: `~/Library/Logs/magictap.log`
- **Event ring log (max 150 lines / 32 KB)**: `~/Library/Logs/magictap-events.log` — records gesture outcome classifications, normalized contact coordinates, durations, and sizes for local debugging. It does **not** record keystrokes, screen contents, window titles, or clicked UI elements.

## Network Requests

MagicTap makes **no background network connections**. Only when you explicitly select **Check for Updates…** does MagicTap perform a single HTTPS GET request to `https://api.github.com/repos/yuhan0501/MagicTap/releases/latest` to compare version numbers. That request is subject to [GitHub's Privacy Statement](https://docs.github.com/en/site-policy/privacy-policies/github-privacy-statement).

## Removing Local Data

To remove all MagicTap data, quit the app and delete `MagicTap.app` along with the paths listed above.

## Contact

For privacy questions, visit [https://magictap.himenu.vip](https://magictap.himenu.vip) or open a discussion on [GitHub](https://github.com/yuhan0501/MagicTap/issues).
