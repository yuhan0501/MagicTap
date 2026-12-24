# Release Workflow & GitHub Security Hardening

This document covers the one-time GitHub Web UI security setup, the day-to-day release runbook, and artifact verification commands for MagicTap.

## One-Time GitHub Settings Checklist (~2 minutes)

These controls live in GitHub repository settings and cannot be configured solely through Git files:

### 1. Protected `release` Environment (隔离签名证书与公证私钥)
Go to **Settings → Environments → New environment**, name it `release`:
- Enable **Required reviewers** and add yourself so every signed release requires manual approval before touching signing secrets.
- Under **Deployment branches and tags**, select **Selected branches and tags** and add tag rule `v*.*.*`.
- Move all 5 Apple signing/notarization secrets into **Environment secrets** (and remove them from global Repository secrets):
  - `DEVELOPER_ID_CERTIFICATE_BASE64`
  - `DEVELOPER_ID_CERTIFICATE_PASSWORD`
  - `APPLE_NOTARY_KEY_BASE64`
  - `APPLE_NOTARY_KEY_ID`
  - `APPLE_NOTARY_ISSUER_ID`

### 2. Homebrew Tap Sync Token (`HOMEBREW_TAP_TOKEN`)
Create a **Fine-grained personal access token** scoped strictly to `yuhan0501/homebrew-tap`:
- Repository permissions: **Contents → Read and write** (no other permissions).
- Add it as a repository secret named `HOMEBREW_TAP_TOKEN` in **yuhan0501/MagicTap → Settings → Secrets and variables → Actions**.

### 3. Branch & Tag Rulesets (防强推与防篡改历史版本)
Go to **Settings → Rules → Rulesets**:
- **Branch ruleset for `main`**:
  - Require pull request before merging (optional for solo maintainer) or at minimum require status check `build-and-test` (`CI`).
  - Block **force pushes** and **deletions**.
- **Tag ruleset for `v*.*.*`**:
  - Block **deletions** and **updates** (so published release tags cannot be overwritten).

### 4. Code Security Features (密钥防泄漏与漏洞私报)
Go to **Settings → Code security**:
- Enable **Secret scanning** and **Push protection** to prevent accidental pushes of `.p12` certificates or `.p8` API keys.
- Ensure **Private vulnerability reporting** is enabled (matches the link in `SECURITY.md`).

---

## Standard Release Runbook

1. **Bump version & changelog**
   - Update `VERSION` (e.g., `1.1.0`) and move entries from `## [Unreleased]` to `## [1.1.0] - YYYY-MM-DD` in `CHANGELOG.md`.
   - Commit and merge to `main`, wait for `CI` to pass (`check_localization.py`, `shellcheck`, `swift test`, universal build, preview artifact).
2. **Tag & push**
   ```bash
   git tag -s v1.1.0 -m "MagicTap v1.1.0"   # or: git tag v1.1.0
   git push origin v1.1.0
   ```
   The tag version must strictly match `VERSION`, or `release.yml` fails fast.
3. **Approve & review Draft Release**
   - Approve the pending `release` environment deployment in GitHub Actions.
   - `release.yml` signs, notarizes, staples, verifies Gatekeeper, generates **SLSA Build Provenance Attestations**, extracts `CHANGELOG.md` notes + `SHA256SUMS.txt`, and creates a **Draft Release** (prereleases matching `-alpha`/`-beta`/`-rc` are marked automatically).
4. **Publish**
   - Inspect the Draft Release on GitHub and click **Publish release**.
   - `homebrew-tap.yml` runs automatically on stable releases, verifies the DMG URL & SHA256 digest, updates `yuhan0501/homebrew-tap/Casks/magictap.rb`, validates Ruby syntax, and pushes to `main`.

> **Dry runs**: Run the **Release** workflow manually via **Actions → Release → Run workflow** with `dry_run: true` (default) to test packaging without creating a GitHub Release.

---

## End-User Artifact Verification

Users can verify both file integrity and that a release DMG was built directly from the public GitHub Actions workflow:

```bash
# 1. Verify SHA-256 checksum
shasum -a 256 -c SHA256SUMS.txt

# 2. Verify SLSA Build Provenance attestation
gh attestation verify MagicTap-1.0.0-universal.dmg --owner yuhan0501
```

## Automated Dependency Hygiene

- All GitHub Actions are pinned to full 40-character commit SHAs.
- `.github/dependabot.yml` opens weekly pull requests every Monday to keep pinned Actions up to date.
