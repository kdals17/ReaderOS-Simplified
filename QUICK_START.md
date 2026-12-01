# Quick Start

You need a stock Android 11 or newer tablet, a computer with Bash, Java, Android SDK platform-tools and build-tools 36.0.0, a USB cable, and the [v1.0 installation kit](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0-kit.tar.gz). Bazzite Linux was used for release testing.

1. On the tablet, enable **Developer options → USB debugging**. Connect it by USB, unlock it, and accept the debugging prompt.
2. Download the kit and its [checksum](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0-kit.sha256) into the same folder. In a terminal in that folder, run:

   ```bash
   sed 's#  dist/#  #' ReaderOS-Simple-v1.0-kit.sha256 | sha256sum -c -
   tar -xzf ReaderOS-Simple-v1.0-kit.tar.gz
   cd readeros-simple-v1.0
   ./install.sh
   ```

3. On the tablet, select **ReaderOS** as the Home app. In ReaderOS Settings, choose your installed reader. KOReader is recommended for local EPUB/PDF files.
4. To transfer books, connect the tablet and sending device to the same trusted Wi-Fi, tap **Send Books over Wi-Fi**, grant the requested all-files access, and scan the temporary QR code. Stop receiving afterward.

For multiple connected devices, run `adb devices -l` and then `./install.sh --serial DEVICE`. ReaderOS can install without KOReader. To add an original KOReader APK with your consent, use `./install.sh --koreader /path/to/original-KOReader.apk` with a compatible CPU version.

[Detailed installation](INSTALLATION.md) · [First-time tutorial](TUTORIAL.md) · [Uninstall and recovery](UNINSTALL.md)
