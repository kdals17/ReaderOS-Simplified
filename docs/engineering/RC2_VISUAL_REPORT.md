# ReaderOS Simplified v1.0 RC2 — visual release report

**Status:** locally built and tested; physical RC2 acceptance is pending. The v0.3 feature set remains frozen. RC2 changes presentation and version metadata only.

## Design changes

- Home: warm ivory canvas, charcoal type, serif editorial heading, clear reading panel and primary dark Read action, two-column optional favorites, quieter outlined Send Books action, and a simple Settings footer.
- ReaderOS Settings: matching heading and colors, a single reader list with subtle separators, accessible native choice controls, retained installation guidance, and understated system Settings access.
- Shared `ReaderStyle.java` centralizes colors, native button treatment, type, rules, and dp spacing. Both activities remain scrollable with sp text and touch targets at least 48 dp.
- `ReaderSettingsActivity` version label now matches the manifest. No reader choice, favorite, Send Books, Home navigation, or Android Settings behavior was intentionally changed.

Changed app files: `HomeActivity.java`, `ReaderSettingsActivity.java`, new `ReaderStyle.java`, and `AndroidManifest.xml` (version code 6, name 1.0-RC2). Release scripts, tests, and documentation use RC2 artifact names. The transfer server, reader catalog and persistence, rollback, cleanup rules, and manifest permissions/exports are unchanged.

## Verification

| Check | Result | Evidence |
|---|---|---|
| Java/DEX/APK build and signing | PASS | `./build.sh` |
| Manifest, version, launcher, visibility, alignment, checksum, signing continuity | PASS | `tests/run-package-check.sh` |
| Reader catalog, missing choice, favorites | PASS | `tests/run-reader-smoke.sh` |
| Transfer, QR, installer, cleanup, rollback, signer guard, kit extraction | PASS | Existing smoke scripts |
| Syntax | PASS | `bash -n` release/test shell scripts |
| Representative density renders | PASS as illustrative renders | Home and Settings at 360 dp/1x, 360 dp/2x, 600 dp/1.5x in `dist/previews/`; these are not Android runtime screenshots |
| RC1 checkpoint and artifacts | PASS | Checkpoint SHA-256 verification and RC1 APK/kit checksums |
| RC2 physical layout, navigation, transfer, reboot, rollback | NOT TESTED | Android device access unavailable here |

The 360 dp and 600 dp renders were visually inspected for hierarchy, spacing, and readability. Native Android fonts, controls, wrapping, and system insets must be checked on the tablet. The source uses `ScrollView` on both screens and minimum touch target sizes to accommodate smaller viewports and text scaling.

## Packaging and release decision

RC2 uses the same certificate SHA-256 as v0.3 and RC1: `3b44b8ad1bb6019b45c5fc379fa62672475c1cf6e41a15edc46dab988a0a8632`. The private key stays outside the portable kit. RC1 APK and kit are preserved under their original names and in a private read-only checkpoint. RC2 files are named separately and have their own checksums.

Exact Bazzite update command for the onn tablet:

```bash
cd ~/onn-reader/readeros-simple && ./install.sh
```

**Stable public v1.0: NO-GO** until the physical acceptance checklist in `README.md` passes. Prior v0.3 and v0.2 device results are historical evidence, not RC2 results.
