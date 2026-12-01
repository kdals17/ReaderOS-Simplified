# ReaderOS Simplified v1.0 — validation report

The application code and visual design are inherited from RC3. Version code 8 and version name 1.0 identify this release. The original signing certificate SHA-256 is `3b44b8ad1bb6019b45c5fc379fa62672475c1cf6e41a15edc46dab988a0a8632`.

Physical onn Android 14 evidence: installation, updates, Home, reader selection and favorites, EPUB/PDF transfer, reading position, reboot persistence, and visual review passed. Disposable Android 37 emulator evidence in `test-results/REL100-emulator-20261130T214637Z-rIeQG1/RESULT.txt`: installation, Home, preference survival, data-retaining rollback/reinstall, original Home restoration, cleanup guard and selective restoration, repeated rollback passed. The corrected rollback uses `adb shell cmd package uninstall -k --user 0 com.readeros.simple`.

Local regression: Java/DEX build, reader catalog, transfer, QR, installer, cleanup, recovery mock, manifest/signing, signing guard, extracted kit and checksum checks passed. The final extracted kit contains the stable APK, installer, rollback and optional cleanup; no signing keys or development archives are distributed. RC3 and earlier checkpoints remain unchanged.

Limits: commercial reader launches have not all been physically verified; cleanup allowlists are device-specific; stock Android devices vary; recovery was exercised on a disposable emulator, not the physical onn tablet.
