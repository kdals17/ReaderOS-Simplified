# Install directly on an Android tablet

**Status: NOT TESTED as a direct APK installation method.** ReaderOS v1.0 was physically exercised on an onn Android 14 tablet after installation by the advanced kit. These instructions follow standard Android installation behavior; menu labels vary by device.

ReaderOS is a **Home launcher**, not a replacement operating system. It leaves Android and your original launcher available. You need Android 11 (API 30) or newer. Check **Settings → About tablet → Android version** before downloading. Amazon Fire OS devices and tablets whose manufacturer restricts third-party Home apps may not offer ReaderOS as a default Home choice. See [compatibility](COMPATIBILITY.md).

## Install without a computer

1. On the tablet, open the [official ReaderOS v1.0 GitHub release](https://github.com/kdals17/ReaderOS-Simplified/releases/tag/v1.0). Under **Assets**, tap [ReaderOS-Simple-v1.0.apk](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0.apk). Download only from this repository. If your browser warns about an APK, confirm that the file name and release address match before continuing.
2. Open the downloaded file from your browser's downloads or the tablet's Files app. When Android asks, allow **Install unknown apps** for the app that opened the APK (often the browser or Files). This is a permission for that source, not a global security switch. Approve the ReaderOS installation prompt and tap **Open** when it finishes.
3. Press **Home**. If Android offers a Home-app chooser, select **ReaderOS** and choose **Always** if you want it as the default. Otherwise open **Android Settings → Apps → Default apps → Home app** and choose ReaderOS. Some devices use different menu names or do not permit a third-party default launcher.
4. Open **ReaderOS Settings** on the ReaderOS screen. Choose a reading app already installed on the tablet as your preferred reader. ReaderOS does not contain a reading app or books. If you want KOReader for local EPUB/PDF files, install its compatible Android APK separately from the [official KOReader releases](https://github.com/koreader/koreader/releases), then open KOReader once and grant the file access it requests. Availability of other reader apps depends on the device and app store.
5. To send EPUB/PDF files, connect the tablet and sending phone or computer to the **same trusted local Wi-Fi**. Tap **Send Books over Wi-Fi**, approve ReaderOS's requested all-files access for the shared Books folder, return and tap it again. Open the displayed address or QR code on the sending device, upload files, and stop receiving when done. Files go to `/storage/emulated/0/Books`; in KOReader, browse `/Books` and grant KOReader its requested storage access. Commercial reading apps may not import these files.
6. If you no longer need to install APKs from that source, return to **Android Settings → Apps → Special app access → Install unknown apps**, select the browser or Files app you allowed, and turn its permission off. Menu names vary.

## Common problems

- **APK will not download:** Check Wi-Fi and free space. Use the release page's **Assets** link in a browser; check the browser's Downloads list. Avoid unofficial mirrors.
- **Installation blocked:** Open the APK again and grant **Install unknown apps** to the specific browser or Files app Android names. If a device policy blocks sideloading, ask its administrator; do not bypass the policy.
- **Installed, but Home did not change:** Select ReaderOS in Android's **Default apps → Home app**, then press Home. Installation alone does not switch the default.
- **ReaderOS missing from Home choices:** Restart the tablet and recheck the default Home menu. A manufacturer or managed-device policy may disallow third-party launchers.
- **No reading app:** Install a supported reader separately, then select it in ReaderOS Settings.
- **KOReader cannot see books:** Open KOReader once, grant its requested storage access, and browse `/Books`. Confirm the files actually reached the tablet's Books folder.
- **Wi-Fi transfer will not start:** Join the same trusted Wi-Fi on both devices, grant ReaderOS the requested all-files access, return and tap Send Books again. Network isolation or a VPN may prevent the sending device from reaching the tablet.

To restore the old screen, open **ReaderOS Settings → Android system Settings → Apps → Default apps → Home app** and select the previous launcher. You can then uninstall ReaderOS in Android's Apps settings. See [uninstall and recovery](UNINSTALL.md).

The standalone APK does not run the kit's checksum/signature verification, install KOReader, create a desktop installation record, or provide its rollback and optional cleanup scripts. No ReaderOS account is required. [Security and privacy](SECURITY_PRIVACY.md) explains local transfer permissions.
