# ReaderOS Simplified v1.0

Stable release based on the physically accepted RC3 launcher. No features or layout were added. The installer uses the same signing identity and updates in place. Rollback uses `adb shell cmd package uninstall -k --user 0` to retain ReaderOS preferences where supported. The separate cleanup tool remains opt-in.

Verified on the onn Android 14 tablet: Home, reader selection and favorites, EPUB/PDF Wi-Fi transfer, reading-position preservation, reboot persistence, and visual design. Disposable Android 37 emulator recovery passed install, Home selection, preference retention across upgrade and rollback/reinstall, original Home restoration, selective cleanup restoration, and repeated rollback.

Kindle, Libby, Google Play Books, and Moon+ Reader launches have not all been physically verified. Cleanup profiles are device-specific; stock Android compatibility varies. Recovery was validated on the emulator, not the physical onn tablet.
