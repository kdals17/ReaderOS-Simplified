# ReaderOS Simplified

ReaderOS turns a compatible stock Android tablet into a quiet reading space. It is a **Home launcher**, not a replacement operating system: Android Settings, Wi-Fi, your other apps, and the ordinary system navigation remain available. The screen has a large **Read** button, optional reader favorites, **Send Books over Wi-Fi**, and **ReaderOS Settings**.

ReaderOS was tested on an onn 7-inch Android 14 tablet. The installer requires Android 11 or newer; other devices may behave differently. [Compatibility notes](docs/COMPATIBILITY.md) explain the evidence and limits.

## Download and install

- [Complete v1.0 installation kit](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0-kit.tar.gz) · [SHA-256 checksum](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0-kit.sha256)
- [Standalone APK](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0.apk) · [SHA-256 checksum](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0.sha256)

The kit contains a desktop ADB installer, rollback and optional cleanup scripts, and the signed APK. It does not include KOReader or books. Start with [Quick Start](docs/QUICK_START.md); use the detailed [installation guide](docs/INSTALLATION.md) if ADB is new to you. No root, bootloader changes, flashing, or firmware changes are needed.

## Your first read

1. On the tablet, choose **ReaderOS** as the default Home app when Android asks.
2. Open **ReaderOS Settings** and select an installed reading app. ReaderOS supports KOReader, Kindle, Libby, Google Play Books, and Moon+ Reader. Mark other installed readers as favorites if you like.
3. Tap **Read** to open your preferred app. That app manages your books, accounts, reading history, and reading position.
4. To send local EPUB/PDF files, open **Send Books over Wi-Fi**. Use its address or QR code from a phone or computer on the same trusted Wi-Fi. Files arrive in `/storage/emulated/0/Books`; KOReader is recommended for opening them. ReaderOS does not supply books or import them into commercial readers.

See the [first-time tutorial](docs/TUTORIAL.md) for the full walk-through.

## Return to ordinary Android

ReaderOS Settings opens standard Android Settings. To remove ReaderOS, choose your previous Home app in **Settings → Apps → Default apps → Home app**, then follow [Uninstall and recovery](docs/UNINSTALL.md). Rollback leaves third-party readers, books, and reading history alone. Android cleanup is separate, optional, restricted to a verified device profile, and reversible.

## Community

Use [Feedback](docs/FEEDBACK.md) for questions, bug reports, device compatibility, and suggestions. [Customization](docs/CUSTOMIZATION.md) explains how to fork, change the look or reader list, build, and sign a personal version. [Contributing](CONTRIBUTING.md) explains how to share improvements. The source is [MIT licensed](LICENSE), with a [third-party notice](THIRD_PARTY_NOTICES.md). Do not post serial numbers, passwords, personal screenshots, or unredacted logs.

ReaderOS v1.0 is a completed community resource. Commercial reader launches have not all been physically verified. The [security and privacy notes](docs/SECURITY_PRIVACY.md) describe local transfer and storage permissions.

## Documentation

### Getting started

- [Quick Start](docs/QUICK_START.md)
- [First-time tutorial](docs/TUTORIAL.md)
- [Installation for first-time ADB users](docs/INSTALLATION.md)
- [Uninstall and recovery](docs/UNINSTALL.md)

### Using and adapting ReaderOS

- [Compatibility and tested devices](docs/COMPATIBILITY.md)
- [Feedback and community help](docs/FEEDBACK.md)
- [Customization guide](docs/CUSTOMIZATION.md)
- [Security and privacy](docs/SECURITY_PRIVACY.md)

### Project and release records

- [Release notes](RELEASE_NOTES.md)
- [Engineering and visual reports](docs/engineering/)
- [Contributing](CONTRIBUTING.md)
- [Third-party notices](THIRD_PARTY_NOTICES.md)

## ReaderOS Screenshots

### Home
![ReaderOS Home](docs/screenshots/home.png)

### Reader Settings
![ReaderOS Settings](docs/screenshots/settings.png)

### Wi-Fi Book Transfer
![ReaderOS Send Books](docs/screenshots/send-books.png)
