# ReaderOS Simplified v1.0

ReaderOS converts a compatible stock Android tablet into a simple reading space. It is a HOME launcher and ADB installation kit, not a custom OS. The v0.3 feature set is frozen. **v1.0 is the stable release.**

## Read with your app

ReaderOS detects KOReader, Amazon Kindle, Libby, Google Play Books, and Moon+ Reader (free or Pro). In **ReaderOS Settings**, choose one installed reader for the main Read button and optionally favorite others. Choices persist across app restarts. Missing or disabled apps show guidance; ReaderOS never tries to control reading position or DRM. KOReader is recommended for local EPUB/PDF files sent to `/storage/emulated/0/Books`.

Official reader sources are linked from ReaderOS Settings and printed by the installer. The installer never downloads or installs another reader without the user supplying a KOReader APK through `--koreader`.

## Install or upgrade on Bazzite

Requirements: Android 11/API 30 or newer, USB debugging authorized, Bash, Android SDK platform-tools and build-tools 36.0.0, and Java. The installer checks the APK checksum, signing certificate, package identity, device API and ABI where relevant, and installed version. It updates ReaderOS without clearing data.

For the existing onn tablet with KOReader already installed, connect and unlock it, accept the USB debugging prompt, then run exactly:

```bash
cd ~/onn-reader/readeros-simple && ./install.sh
```

If more than one device is attached, use `adb devices -l` and add `--serial DEVICE`. If KOReader is absent and desired, provide `--koreader /path/to/original-signed-KOReader.apk` for the correct ABI. ReaderOS can install without KOReader. The installer reports supported-reader status and official sources. It opens Android Home selection if possible; choose ReaderOS at **Settings → Apps → Default apps → Home app**. In ReaderOS Settings, select the preferred reader.

A portable kit contains the APK, scripts, and documentation. From a directory holding the kit and its checksum:

```bash
sha256sum -c ReaderOS-Simple-v1.0-kit.sha256
tar -xzf ReaderOS-Simple-v1.0-kit.tar.gz
cd readeros-simple-v1.0
./install.sh
```

[Quick start](QUICK_START.md) has the short workflow. [Compatibility](COMPATIBILITY.md) distinguishes physical evidence from expected Android support. [Security and privacy](SECURITY_PRIVACY.md) explains permission and local-network risks. [Release notes](RELEASE_NOTES.md) list v1.0 changes.

## Send Books and rollback

Tap **Send Books over Wi-Fi** on ReaderOS Home. If prompted, grant ReaderOS all-files access, return, and tap again. Use the temporary QR/address from another device on the same trusted Wi-Fi. The browser reports upload progress and results; ReaderOS shows the count and time remaining. EPUB/PDF files up to 50 MB are saved in `/Books`; invalid files are rejected and duplicate names receive a suffix. Tap **Stop receiving** after use. Other readers may not automatically import these files.

The separate `./cleanup.sh inventory|preview|apply|restore` tool is opt-in and limited to the recorded onn Android 14 profile. Normal installation changes no system package. `apply` prints proposed changes and requires typing `DISABLE`; `restore` re-enables recorded changes. Google Play Books and other supported readers are excluded from cleanup.

Before removal, select your prior Home app in Android Settings, then run `./rollback.sh`. It restores any cleanup ledger and removes only ReaderOS. Third-party readers, books, and reading history remain untouched.

## Build and local regression checks

The full source tree (not the portable kit) has build and test scripts:

```bash
./build.sh
./tests/run-reader-smoke.sh
./tests/run-transfer-smoke.sh
./tests/run-qr-smoke.sh
./tests/run-installer-smoke.sh
./tests/run-cleanup-smoke.sh
./tests/run-package-check.sh
./tests/run-signing-guard.sh
./tests/run-kit-smoke.sh
```

Illustrative visual renders at 360 dp/1x, 360 dp/2x, and 600 dp/1.5x are in `dist/rc3-previews/` in the source tree; they are not Android screenshots. The build requires the existing private signing identity and refuses to create a new key. The public kit does not contain keys, archived AOSP files, or build intermediates. v0.2, v0.3, RC1, RC2, and RC3 checkpoints are private and read-only under `../checkpoints/`.

## Release evidence and limits

The onn Android 14 tablet passed installation, in-place updates, Home navigation, reader selection and favorites, EPUB/PDF Wi-Fi transfer, reading-position preservation, reboot persistence, and visual review. The disposable Android 37 emulator passed rollback/reinstallation with preference retention, original Home restoration, cleanup protection and selective restoration, and repeated rollback. See `V1_ENGINEERING_REPORT.md`.

Kindle, Libby, Google Play Books, and Moon+ Reader launches have not all been physically verified. Cleanup profiles are device-specific. Stock Android device behavior varies. Recovery was validated on the emulator, not the physical onn tablet.
