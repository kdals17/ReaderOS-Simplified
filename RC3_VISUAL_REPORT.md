# ReaderOS Simplified v1.0 RC3 — visual refinement report

**Status:** locally verified release candidate. Physical RC3 review is pending; stable v1.0 remains NO-GO.

## What changed

- Home retains the RC2 paper palette and serif title. The Read card padding and gaps are shorter, the Read button remains large, and section labels now read simply `READ` and `SEND BOOKS`.
- The stretchable gap between Send Books and ReaderOS Settings is gone. Those controls now form a consistent vertical sequence. The screen remains scrollable, with bottom padding and `Window.setDecorFitsSystemWindows(true)` to keep content above stock system navigation.
- ReaderOS Settings uses shorter reader rows. Each row retains name, purpose, status, preferred choice, and favorite choice. The two choices sit side by side with at least 48 dp touch height. Unavailable readers have muted names, disabled choices, and their existing official-install or app-settings action.
- The Settings version label now reads 1.0 RC3. No feature, reader detection, preference, launch, transfer, QR, cleanup, or rollback logic changed.

Changed app files: `HomeActivity.java`, `ReaderSettingsActivity.java`, `ReaderStyle.java` (allow button text to wrap), and `AndroidManifest.xml` (version code 7, name 1.0-RC3). Release scripts, tests, and documentation use RC3 artifact names. Non-UI application sources match RC2 byte for byte.

## Verification

| Check | Result |
|---|---|
| Java/DEX/APK build | PASS |
| Manifest, HOME, visibility, alignment, version, checksum, and signing continuity with v0.3/RC1/RC2 | PASS |
| Reader catalog and preferences | PASS |
| Transfer and QR regression | PASS |
| Installer, cleanup, rollback, signing guard, and kit smoke tests | PASS |
| Release/test shell syntax | PASS |
| RC1 and RC2 checkpoint integrity | PASS |
| Layout inspection at 360 dp/1x, 360 dp/2x, and 600 dp/1.5x | PASS for illustrative renders; NOT TESTED on Android runtime |
| Enlarged Android font layout, nav bar clearance, and RC3 physical behavior | NOT TESTED on device |

Both activities use `ScrollView` and wrap-content text/control heights; buttons and choice controls retain minimum touch heights. The density renders in `dist/rc3-previews/` are illustrative compositions. They cannot prove Android font scaling, insets, or physical touch behavior. The tablet screenshots described by the user were not available as files in this workspace.

## Preserved baseline and release decision

RC2 source, APK, kit, and signing material were captured in the private read-only checkpoint `../checkpoints/readeros-simple-v1.0-RC2-frozen-2026-11-30/` before editing. RC1 and older checkpoints remain intact. RC3 uses the same signing certificate SHA-256: `3b44b8ad1bb6019b45c5fc379fa62672475c1cf6e41a15edc46dab988a0a8632`. Private keys are absent from the portable kit. RC3 artifacts have separate names and checksums.

Bazzite update command for the onn tablet:

```bash
cd ~/onn-reader/readeros-simple && ./install.sh
```

Physical RC3 review: Home balance and navigation clearance; Read/favorites appearance and launch; Settings row compactness and selection; enlarged font readability; Send Books; Android Home navigation. Complete the remaining release acceptance checklist in `README.md` before declaring stable v1.0.
