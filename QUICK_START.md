# ReaderOS v1.0 — quick start

Stable v1.0 release.

## Upgrade the existing onn tablet on Bazzite

Connect the tablet by USB, unlock it, accept the USB debugging prompt, then run:

```bash
cd ~/onn-reader/readeros-simple && ./install.sh
```

The installer updates ReaderOS in place and preserves KOReader and its data. If more than one ADB device is attached, run `adb devices -l`, then add `--serial DEVICE` to the installer command. If the installer opens Android Home settings, select **ReaderOS** as the Home app.

On the tablet, open **ReaderOS Settings**, choose a preferred installed reader, and optionally mark favorite readers. Tap **Read** on Home. For transferred local EPUB/PDF files, KOReader is recommended.

## Use Send Books

Connect the tablet and sending device to the same trusted Wi-Fi. In ReaderOS tap **Send Books over Wi-Fi**. If prompted, grant ReaderOS **access to manage all files**, return, and tap Send Books again. Scan the QR or enter its address on the sending device. Upload EPUB/PDF files, then open `/storage/emulated/0/Books` from KOReader. Tap **Stop receiving** when finished.

## Recovery

If Home selection or permissions are wrong, open **Android Settings → Apps → Default apps → Home app** and select ReaderOS. ReaderOS Settings links to Android system Settings. If a reader is missing or disabled, ReaderOS Settings shows its status and official installation or app-settings guidance.

To remove ReaderOS, choose the prior Home app and run `./rollback.sh`. It restores any packages changed by the optional v1.0 cleanup tool, then removes only ReaderOS. Books and third-party reader data remain.

For a new device, installation without KOReader is allowed. To install KOReader with consent, supply `./install.sh --koreader /path/to/original-signed-KOReader.apk` using the correct device ABI. The installer never downloads or installs other readers automatically.

See `README.md` for compatibility, security, and the physical release-acceptance checklist.
