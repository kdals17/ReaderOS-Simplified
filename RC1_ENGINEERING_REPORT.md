# ReaderOS Simplified v1.0 RC1 — engineering report

**Status:** locally verified release candidate; **NO-GO for stable/public v1.0** until physical acceptance passes. The v0.3 feature set is frozen; RC1 adds no user-facing feature.

## Changes and files

- `HomeActivity.java`: reader-specific hint, content-height touch targets for larger text, Wi-Fi-change recovery, and removal of full-intent lifecycle logs.
- `SendBooksServer.java`: Wi-Fi-only binding, 96-bit session code, active-socket closure, upload deadline checks, and duplicate `Content-Length` rejection.
- `AndroidManifest.xml`: version 1.0-RC1/code 5; removed app-wide cleartext client permission. HOME and reader visibility remain.
- `build.sh`: existing-key requirement, private password file, candidate signing and certificate pin before publishing. The same signing identity is used.
- `install.sh`, `package-kit.sh`: RC1 names, checksum/signature/certificate checks, and packaging without private materials. `rollback.sh` and `cleanup.sh` are retained and retested.
- `tests/`: expanded transfer limits, expiry, token, QR decode, signing guard, manifest, installer, cleanup, rollback, kit extraction, and tamper checks.
- `README.md`, `QUICK_START.md`, `COMPATIBILITY.md`, `SECURITY_PRIVACY.md`, and `RELEASE_NOTES.md`: release and recovery guidance.

The archived AOSP tree and v0.2/v0.3 checkpoints were not modified.

## Preserved baseline and signing

`../checkpoints/readeros-simple-v0.3-frozen-2026-11-30/` contains exact v0.3 source, tests, scripts, signed APK, kit, and signing material captured before RC1 edits. It is private and read-only. `sha256sum -c` verifies its archive and the still-unchanged v0.3 APK/kit/key. The v0.2 checkpoint also remains intact.

The RC1 build uses a private, re-encrypted copy of the **same** signing key and a separate password file, both mode 600. The v0.3 key is unchanged. Certificate SHA-256: `3b44b8ad1bb6019b45c5fc379fa62672475c1cf6e41a15edc46dab988a0a8632`. Build and installer guard against a missing or different certificate. No private key or password is in the public kit.

## Security audit

| Finding | Correction or limit |
|---|---|
| Receiver listened on every interface despite showing a Wi-Fi URL | Bound to detected Wi-Fi IPv4 address; physical transfer retest pending |
| Stop did not close an in-progress upload | Active connection now closed |
| Upload could continue beyond session expiry | Deadline checked during header/body handling and before file move; stalled reads may linger for their 20-second timeout |
| Shorter session code | Expanded from 48 to 96 random bits; decoded QR URL verified with ZXing |
| Duplicate body-length headers | Explicitly rejected |
| Full incoming intents in lifecycle logs | Removed |
| App-wide cleartext client setting | Removed; browser-based local HTTP transfer remains documented |
| Build could create a replacement key or overwrite a good artifact before signer check | Build now requires original identity and signs a candidate first |
| Broad storage permission and local plain HTTP | Retained for shared `/Books` transfer; user consent and trusted-Wi-Fi limitation documented |

Filename confinement, extension/signature checks, 50 MB body limit, temporary-file cleanup, and duplicate suffix behavior remain and have focused tests. This is lightweight format validation, not full PDF/EPUB parsing.

## Automated regression matrix

| Area | Result | Evidence |
|---|---|---|
| Java/DEX/APK build | PASS | `./build.sh` |
| Reader catalog, defaults, missing choice, favorites, Moon+ variants | PASS | `tests/run-reader-smoke.sh` |
| PDF/EPUB, path confinement, duplicates, invalid/incomplete/oversized upload, expiry, token format | PASS | `tests/run-transfer-smoke.sh` |
| QR URL decoding | PASS | `tests/run-qr-smoke.sh` using local ZXing core JAR |
| Installer: Android/ABI checks, optional KOReader, reader inventory, update, rollback | PASS | `tests/run-installer-smoke.sh` (mock ADB) |
| Cleanup: device/user guard, preview, ledger, restoration, rollback | PASS | `tests/run-cleanup-smoke.sh` (mock ADB) |
| Manifest, version, package visibility, alignment, signature continuity, checksum | PASS | `tests/run-package-check.sh` |
| Missing/wrong signing key cannot replace release APK | PASS | `tests/run-signing-guard.sh` |
| Kit extraction, checksum, mock install/rollback, tamper and wrong-signer rejection | PASS | `tests/run-kit-smoke.sh` |
| Shell syntax | PASS | `bash -n` on release and test scripts |
| Repeated build hash | PASS | Two consecutive builds produced the same APK SHA-256 in this environment |
| v0.2/v0.3 checkpoint integrity | PASS | `sha256sum -c` from workspace root |
| RC1 on-device transfer, navigation, reboot, rollback, third-party readers, memory/battery | NOT TESTED | ADB server socket unavailable in this Codex environment |

RC1 APK SHA-256: `87672eea43f34b1830f37b0352b1d0a9840285252385c758ca888db32a4d448d`. The kit checksum is shipped separately because the kit contains this report.

## Physical acceptance and release decision

On the onn Android 14 tablet, **v0.3 passed** installation, all five reader rows, KOReader primary/favorite launch, Settings → Home, and QR generation. On **v0.2**, EPUB/PDF transfer and KOReader reading-position persistence passed. The user has **not yet reported** v0.3 complete transfer, reboot, rollback, or Kindle/Libby/Play Books/Moon+ launches. No RC1 physical tests are claimed.

Exact Bazzite upgrade command for the existing tablet:

```bash
cd ~/onn-reader/readeros-simple && ./install.sh
```

The consolidated release checklist is in `README.md`. Public stable v1.0 remains **NO-GO** until clean installation, in-place upgrade, reader selection/persistence, primary/favorite launches, Home navigation, EPUB/PDF transfer, reading position, reboot persistence, rollback, optional cleanup restoration, and crash/data-loss review pass on physical devices. Absent third-party readers stay **NOT TESTED**.

The recommended next task is one physical RC1 acceptance session on the onn tablet plus a clean compatible tablet. Fix only release-blocking defects found there, rebuild RC1, and repeat affected checks before considering a stable v1.0 tag.
