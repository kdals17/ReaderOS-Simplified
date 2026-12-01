# REL-100 — v1.0 release gate report

**Decision: NO-GO for public stable v1.0.** Retain the physically accepted RC3 APK and kit unchanged. The feature set and visual design are frozen. No physical tablet was accessed by this work.

## Physical evidence supplied by the owner

**PASS on the onn 100135924 / Android 14 with RC3:** installation and in-place upgrades; default Home; EPUB and PDF sent together and opened; KOReader reading-position persistence; reboot retaining ReaderOS as Home; books/history preserved; visual review. Reader selection, favorites, and Home navigation passed in earlier release-candidate testing.

**NOT TESTED physically:** ReaderOS rollback; optional cleanup restoration; Kindle, Libby, Google Play Books, and Moon+ launches.

## Preserved release baseline

Before editing, `../checkpoints/readeros-simple-v1.0-RC3-frozen-2026-11-30/` captured RC3 source/scripts, APK, kit, and signing material in a private read-only archive. Its SHA-256 ledger verifies the original APK, kit, key, and source archive. RC1, RC2, v0.3, and v0.2 checkpoints remain intact. The original RC3 APK and kit hashes remain:

- APK: `a2bdb91dcc5ed9ed8d111ec112ccaff1d71aaea5557cca94a730822f62c71af2`
- Kit: `e4fbb12cdd2c6e6ec5d7da127fdfcf3ed76d824dd7aecf77a91db219f5d61849`

Signing certificate SHA-256 remains `3b44b8ad1bb6019b45c5fc379fa62672475c1cf6e41a15edc46dab988a0a8632`. The key and password are private and absent from the RC3 public kit. Two isolated RC3 builds produced the same APK SHA-256, matching the preserved original.

## Recovery correction under test

`rollback.sh` now requests `adb uninstall -k com.readeros.simple`, retaining ReaderOS app data where Android supports it, while still removing the launcher package. [Android's ADB documentation](https://developer.android.com/tools/adb) defines `-k` as keeping data and cache directories after package removal. Books and reading history belong to other apps and remain outside the rollback command. `cleanup.sh` has only a corrected generic no-ledger message. The **preserved RC3 kit has the earlier rollback script**; this correction is in the working tree and was tested in an isolated copy, not repackaged as a stable release.

The host-only mock gained failure injection, multiple-device output, and package-version tracking. New `tests/run-recovery-smoke.sh` checks fresh and repeated install, failed installs/upgrades, a missing host record, interrupted cleanup restoration and retry, data-retaining rollback, repeated rollback, older-build reinstall, uninstall failure, original launcher package presence, and preservation of KOReader/book sentinel files. These prove script decisions against the mock; they do not prove Android package-manager data retention, actual Home restoration, or APK downgrade behavior.

## Local regression results

| Check | Result |
|---|---|
| RC3 Java/DEX/APK build twice; bit-identical output | PASS |
| Reader model, favorites, missing reader | PASS (host model test) |
| EPUB/PDF validation, transfer limits, QR | PASS (host tests) |
| Installer, cleanup, rollback, signing guard, kit extraction/tamper rejection | PASS (mock ADB and host checks) |
| Expanded recovery scenarios | PASS (mock ADB only) |
| Manifest, HOME, package visibility, version, alignment, certificate continuity, checksums | PASS |
| Shell syntax and RC3 checkpoint integrity | PASS |
| Disposable emulator install/rollback/data/Home test | BLOCKED: isolated ADB server cannot open its socket (`Operation not permitted`) |
| Physical rollback and cleanup restoration | NOT TESTED; the onn tablet was deliberately untouched |
| Third-party commercial-reader launches | NOT TESTED where unavailable |

The full suite ran from a disposable project copy, so kit generation and signing tests did not overwrite the validated RC3 artifacts. No archived AOSP files were changed.

## Executable emulator acceptance harness

`tests/run-emulator-recovery.sh` is ready for the running Android 37 AVD. It requires `--serial emulator-5554` and the exact AVD name `Medium_Phone_API_37.0_2`, checks emulator properties and boot completion, and refuses the protected physical serial before any device modification. It installs the preserved RC3 APK and an original x86_64 KOReader APK only on that emulator. It exercises HOME resolution and system Home key, selects a KOReader favorite through the actual UI, verifies that choice after an in-place update and `uninstall -k`/reinstall, checks original launcher restoration, and runs repeated rollback. For cleanup it first verifies that the onn-specific `apply` mode refuses the emulator, then installs two disposable test packages, restores only the ledger-recorded one through `cleanup.sh restore`, and confirms the unrecorded one remains disabled. The test fixtures are re-enabled and removed afterward. Package lists, HOME resolution, activity state, UI XML, and logcat are saved in a private `test-results/REL100-emulator-*` directory.

Run exactly this in Bazzite Konsole:

```bash
cd ~/onn-reader/readeros-simple && ./tests/run-emulator-recovery.sh --serial emulator-5554 --avd Medium_Phone_API_37.0_2 --koreader ../core-dev/koreader-android-x86_64-v2026.07.2-352-g55471ca_2026-11-23.apk
```

The harness itself passed shell syntax, UI-parser fixture, protected-serial refusal, and missing-serial refusal checks. Its Android scenarios are **NOT TESTED** from Codex: the isolated ADB server cannot create a socket in this sandbox. A `PASS` line and its result directory from the Bazzite host are required before upgrading those scenarios to PASS.

## Release blockers and next evidence

1. Run the emulator harness above and review its `RESULT.txt` plus captured package, HOME, UI, and log files. If `uninstall -k`/reinstall does not retain the favorite or the original Home does not resolve, fix the demonstrated issue and rerun the harness. A same-version forward reinstall is the supported recovery path; downgrade to an older APK is not assumed to preserve data.
2. Require the emulator's selective fixture restoration to pass and retain the existing mocked onn allowlist/apply tests. The actual onn cleanup mode remains NOT TESTED physically and must be documented as a compatibility limit. Do not change the accepted onn tablet without authorization.
3. After those gates pass, create and test the final version-code increment, signed `ReaderOS-Simple-v1.0.apk`, public kit, checksums, and updated release documentation. Run the kit's install/rollback smoke test and compare the final app code with RC3; then approve stable v1.0.

Until then, **no artifact is labeled stable v1.0**. RC3 remains the current physically accepted candidate.
