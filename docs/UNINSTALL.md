# Uninstall and restore Android Home

ReaderOS is a launcher app. Android and the original launcher remain on the tablet. Books in `/Books`, KOReader history, and data in other reader apps are separate from ReaderOS.

For direct APK or Windows installations, first choose your previous Home app in **Android Settings → Apps → Default apps → Home app**. Then use **Settings → Apps → ReaderOS → Uninstall**. Ordinary Android uninstall removes ReaderOS app data, unlike the kit's data-retaining rollback. A Windows user with an authorized USB connection can run `.\adb.exe uninstall com.readeros.simple` from the platform-tools folder instead. Neither method removes separate reader apps or books.

The steps below apply to the **advanced Linux kit** and its `rollback.sh` script:

1. Open **ReaderOS Settings → Android system Settings**. Go to **Apps → Default apps → Home app** and choose the tablet’s previous launcher.
2. Connect USB, unlock the tablet, approve USB debugging, and open a terminal in the extracted v1.0 kit.
3. Run `./rollback.sh`. If multiple devices are connected, use `./rollback.sh --serial DEVICE`.
4. Press Home. Confirm the old launcher opens and your books and reader apps remain.

Rollback first restores any packages recorded by the optional ReaderOS cleanup tool, then removes ReaderOS for Android user 0 with `cmd package uninstall -k`. The `-k` option asks Android to retain ReaderOS app data for a possible reinstall; actual retention can vary by device. Repeated rollback is safe if ReaderOS is already absent.

The cleanup tool is **never run by normal installation**. On the verified onn Android 14 profile only, `./cleanup.sh preview` shows a conservative list; `./cleanup.sh apply` requires typing `DISABLE`; `./cleanup.sh restore` re-enables only packages in ReaderOS’s ledger. On other devices it proposes no cleanup. If restoration fails, retry `./cleanup.sh restore --serial DEVICE` before rerunning rollback.

If the old Home app is hard to find, open Android Settings through the notification shade and choose it under Default apps. [Installation help](INSTALLATION.md) covers ADB connection problems.
