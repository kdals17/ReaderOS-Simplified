# Advanced Linux/Bazzite installation

ReaderOS is an Android Home app. Installation does not remove Android, your old launcher, books, or reader history. The installer updates an existing ReaderOS installation in place.

Most users can use the [direct Android APK guide](INSTALL_ANDROID.md); [Windows users](INSTALL_WINDOWS.md) can install with platform-tools alone. This Linux kit provides checksum and signing-certificate checks, ADB installation, optional compatible KOReader APK handling, rollback, and optional device-specific cleanup. Cleanup is separate and unnecessary for normal ReaderOS use.

## Before you start

- A stock Android 11 or newer tablet and a USB data cable.
- A Linux computer with Bash and `sha256sum`; Bazzite Linux is the tested desktop environment.
- Java, Android SDK **platform-tools** (`adb`), and **build-tools 36.0.0** (`aapt`, `apksigner`). Set `ANDROID_HOME` if your SDK is outside `~/Android/Sdk`; set `JAVA_HOME` if Java is outside the installer’s default path.
- The [complete v1.0 kit](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0-kit.tar.gz) and its [checksum file](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0-kit.sha256).

## Connect the tablet

1. In Android Settings, open **About tablet** and tap **Build number** repeatedly until Developer options are enabled. Menu names vary by device.
2. Open **Developer options**, enable **USB debugging**, connect USB, and approve the tablet’s debugging prompt. Leave the tablet unlocked.
3. On the computer run `adb devices -l`. Your tablet should show `device`. If it says `unauthorized`, approve the tablet prompt. If absent, check the cable, USB mode, and SDK installation.

## Install

In the folder containing both downloads:

```bash
sed 's#  dist/#  #' ReaderOS-Simple-v1.0-kit.sha256 | sha256sum -c -
tar -xzf ReaderOS-Simple-v1.0-kit.tar.gz
cd readeros-simple-v1.0
./install.sh
```

If several devices appear, pass `--serial DEVICE` using the exact ID from `adb devices -l`. The installer checks Android version, APK identity, checksum and signature, installs ReaderOS, and verifies its version. It does **not** disable apps. It will not install KOReader unless you provide a compatible original APK with `--koreader /path/to/APK`.

On the tablet choose **ReaderOS** under **Settings → Apps → Default apps → Home app**. Press the system Home button to check. In ReaderOS Settings choose an installed preferred reader and optional favorites. For KOReader local books, open KOReader once, grant its requested storage access, and browse `/Books`.

To send books, grant ReaderOS **access to manage all files** when prompted, return, and tap Send Books again. This permission is needed only for the shared `/Books` transfer folder. Use a trusted local Wi-Fi network.

## If something fails

- **ADB missing:** install Android SDK platform-tools or set `ANDROID_HOME`.
- **No authorized device:** check `adb devices -l`, unlock the tablet, and approve USB debugging.
- **Wrong APK/checksum/signature:** download the kit again; do not bypass verification.
- **KOReader CPU mismatch:** use the original KOReader APK for the tablet’s ABI, or install ReaderOS without KOReader.
- **Home does not open ReaderOS:** select it in Android’s Default Home settings.
- **Transfer cannot start:** connect Wi-Fi and grant ReaderOS all-files access in Android Settings.

[Recovery and uninstall](UNINSTALL.md) preserves books and reader history. For the known onn setup, the source checkout command is `cd ~/onn-reader/readeros-simple && ./install.sh`.
