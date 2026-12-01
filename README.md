# ReaderOS Simplified

## Official Project

ReaderOS Simplified is an independently developed, AI-assisted and human-directed project created by Kyle Dal Santo as part of dals_vibes. It began as a personal experiment to turn an inexpensive Android tablet into a more focused reading device.

This repository is the official public home for ReaderOS Simplified, its free releases, installation instructions, and development history. The project is available free of charge under the [MIT license](LICENSE). If you encounter a paid third-party distribution, the original project and installation files are available here for free. See [Project identity](docs/PROJECT_IDENTITY.md) for attribution and distribution details.

ReaderOS turns a compatible stock Android tablet into a quiet reading space. It is a **Home launcher**, not a replacement operating system: Android Settings, Wi-Fi, your other apps, and the ordinary system navigation remain available. The screen has a large **Read** button, optional reader favorites, **Send Books over Wi-Fi**, and **ReaderOS Settings**.

ReaderOS was tested on an onn 7-inch Android 14 tablet. The installer requires Android 11 or newer; other devices may behave differently. [Compatibility notes](docs/COMPATIBILITY.md) explain the evidence and limits.

## Download and install

**Option A — Direct APK installation (recommended).** On an Android 11 or newer tablet, download the [official v1.0 APK](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0.apk) and follow the [Android guide](docs/INSTALL_ANDROID.md). No computer or USB debugging is required. This installation path is **NOT TESTED**.

**Option B — Windows 10/11 installation.** Use Google's platform-tools and a USB data cable with the same [APK](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0.apk). Follow the [Windows guide](docs/INSTALL_WINDOWS.md). This method is **NOT TESTED**.

**Option C — Advanced Linux installation.** Download the [complete v1.0 kit](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0-kit.tar.gz) and its [checksum](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0-kit.sha256). Follow the [Linux installation guide](docs/INSTALLATION.md). The kit adds checksum and signature checks, ADB installation, optional compatible KOReader APK handling, rollback, and optional device-specific cleanup. Cleanup is not needed to use ReaderOS.

ReaderOS is a **Home launcher**, not a replacement Android operating system. It does not include KOReader or books. [Quick Start](docs/QUICK_START.md) compares the paths; [uninstall instructions](docs/UNINSTALL.md) explain how to restore the original Home screen. No root or firmware changes are needed.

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

## Support the Project

ReaderOS Simplified is free. You can support it by starring this repository, sharing it, reporting device compatibility, contributing fixes or documentation, and offering feedback or suggestions through [community channels](docs/FEEDBACK.md). Voluntary sponsorship options may be added in the future.

## Commercial Inquiries

I am open to discussing collaborations that help bring affordable, reading-focused devices to more people, including manufacturer or retailer partnerships, hardware integration and compatibility testing, customized Android experiences, factory installation and onboarding, commercial development and technical support, official project branding, and content or product partnerships through dals_vibes. The existing code remains available for commercial use under the MIT license.

For commercial inquiries, manufacturer partnerships, sponsorships, and collaborations, contact dals_vibes at [dals.vibes.business@gmail.com](mailto:dals.vibes.business@gmail.com). For technical feedback and community support, use [Feedback and community help](docs/FEEDBACK.md).

## Documentation

### Getting started

- [Quick Start](docs/QUICK_START.md)
- [Direct Android APK installation](docs/INSTALL_ANDROID.md)
- [Windows 10/11 installation](docs/INSTALL_WINDOWS.md)
- [First-time tutorial](docs/TUTORIAL.md)
- [Advanced Linux installation](docs/INSTALLATION.md)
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
- [Project identity and attribution](docs/PROJECT_IDENTITY.md)

## ReaderOS Screenshots

### Home
![ReaderOS Home](docs/screenshots/home.png)

### Reader Settings
![ReaderOS Settings](docs/screenshots/settings.png)

### Wi-Fi Book Transfer
![ReaderOS Send Books](docs/screenshots/send-books.png)
