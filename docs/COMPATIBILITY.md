# Compatibility and tested devices

ReaderOS v1.0 is a Java-only launcher APK (`com.readeros.simple`, version code 8). It requires Android 11 (API 30) or newer. The installer checks Android version and, when an original KOReader APK is supplied, its CPU architecture. ReaderOS was built against Android API 37 and targets API 32.

| Environment | Evidence |
|---|---|
| onn 7-inch model 100135924, Android 14 | Home and Settings, preferred reader and favorites, KOReader launch, EPUB/PDF transfer, reading-position and reboot persistence, visual review passed. |
| Disposable Android 37 emulator | Installation, Home selection, preference retention, rollback/reinstall, old Home restoration, cleanup guard, selective fixture restoration, repeated rollback passed. |
| Other stock Android tablets | Not physically verified. Home selection, storage permissions, Wi-Fi behavior, and installed reader availability vary. |

Kindle, Libby, Google Play Books, and Moon+ Reader have not all been physically launch-tested. Transfer saves local files to `/storage/emulated/0/Books`; commercial readers may not import them. Cleanup is restricted to the verified onn profile and is optional. Recovery was tested on the emulator, not the physical onn tablet.
