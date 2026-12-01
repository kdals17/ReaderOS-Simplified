# Install from Windows 10/11

**Status: NOT TESTED on Windows or a physical tablet by this method.** This is a documentation-only PowerShell walkthrough. ReaderOS is a Home launcher for Android 11 or newer, not a replacement operating system. A normal Windows account is enough; Android Studio, Java, and Administrator access are not needed for this APK install.

1. On the tablet, check **Settings → About tablet → Android version**. It must be Android 11 or newer. Download [Google's SDK Platform-Tools for Windows](https://developer.android.com/tools/releases/platform-tools) on the PC and accept Google's download terms. Extract the ZIP; it creates a `platform-tools` folder.
2. Download the [official ReaderOS v1.0 APK](https://github.com/kdals17/ReaderOS-Simplified/releases/download/v1.0/ReaderOS-Simple-v1.0.apk) from the [release page](https://github.com/kdals17/ReaderOS-Simplified/releases/tag/v1.0). Copy `ReaderOS-Simple-v1.0.apk` into the extracted `platform-tools` folder. Do not rename it. This standalone path does not perform the advanced kit's checksum and signing-certificate checks.
3. On the tablet, enable **Developer options** by tapping **Build number** repeatedly in **Settings → About tablet**. Turn on **USB debugging** in Developer options. Connect with a USB **data** cable and unlock the tablet.
4. In File Explorer, open the `platform-tools` folder, click its address bar, type `powershell`, and press Enter. The prompt should show that folder. Run:

   ```powershell
   .\adb.exe devices
   ```

   Accept the **Allow USB debugging?** prompt on the tablet. Run the command again; its status should be `device`. If multiple devices are listed, disconnect the others before continuing.
5. With the APK in that same folder, install it:

   ```powershell
   .\adb.exe install -r ".\ReaderOS-Simple-v1.0.apk"
   ```

   `Success` means Android accepted the installation. `-r` updates an existing ReaderOS install while retaining its app data when Android permits. Confirm the package is present:

   ```powershell
   .\adb.exe shell pm path com.readeros.simple
   ```

   A `package:` line confirms its installation. If ADB reports a signature mismatch, use the official release APK and seek help before removing an existing installation.
6. On the tablet, open **Settings → Apps → Default apps → Home app**, select **ReaderOS**, and press Home. Open **ReaderOS Settings** and choose an installed reader. Install KOReader separately from its [official releases](https://github.com/koreader/koreader/releases) if desired; use a compatible Android build and grant its requested storage access. ReaderOS does not include books or KOReader. Test **Read** with your chosen reader. For local transfer, follow the [Android guide](INSTALL_ANDROID.md#install-without-a-computer) on a trusted Wi-Fi network.
7. When finished, disable **USB debugging** in Developer options if you no longer need it.

If the APK is elsewhere, quote its full Windows path, for example `.\adb.exe install -r "C:\Users\YourName\Downloads\ReaderOS-Simple-v1.0.apk"`. Standard PowerShell path quoting is sufficient.

## Problems and recovery

- **PowerShell cannot find ADB:** Make sure you opened PowerShell inside the extracted `platform-tools` folder and include the leading `.\` in `.\adb.exe`.
- **No device appears:** Unlock the tablet, use a data-capable cable and another USB port, check the tablet's USB connection prompt, and install the manufacturer's Windows USB driver if its device requires one. Google's [OEM driver guide](https://developer.android.com/studio/run/oem-usb) has vendor links.
- **`unauthorized`:** Unlock the tablet, accept its debugging prompt, then rerun `.\adb.exe devices`.
- **`device offline`:** Unplug and reconnect USB, unlock the tablet, wait for it to finish starting, and rerun `.\adb.exe devices`.
- **Home does not change or ReaderOS is absent:** Check Android's default Home setting. Some manufacturers or managed devices restrict third-party launchers. See [compatibility](COMPATIBILITY.md).

To restore the old screen, select the previous launcher in **Android Settings → Apps → Default apps → Home app**. To remove ReaderOS afterward, use **Settings → Apps → ReaderOS → Uninstall**, or, while the authorized tablet is connected, run:

```powershell
.\adb.exe uninstall com.readeros.simple
```

The ADB uninstall command removes ReaderOS app data; books and separate reader apps are outside ReaderOS. The Linux kit's `rollback.sh` uses a different data-retaining command and handles any opt-in cleanup ledger. See [uninstall and recovery](UNINSTALL.md). No ReaderOS account is required.
