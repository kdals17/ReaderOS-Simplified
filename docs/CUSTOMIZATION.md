# Make a personal ReaderOS build

[**Fork this repository**](https://github.com/kdals17/ReaderOS-Simplified/fork) to keep your changes separate from the signed public release. The project uses Java and Android SDK command-line tools, with no cloud service or third-party runtime library.

- Colors, type, spacing and button styling: `src/com/readeros/simple/ReaderStyle.java`.
- Home layout: `HomeActivity.java`; ReaderOS Settings layout: `ReaderSettingsActivity.java`.
- Reader names, package IDs and official links: `ReaderCatalog.java`.
- HOME behavior and package visibility: `AndroidManifest.xml`. Keep a valid HOME intent filter and an exported Home activity.

To build, install Java, Android SDK platform API 37 and build-tools 36.0.0. The public source intentionally **does not include the official private signing key**. In your fork, create a personal keystore with `keytool -genkeypair -keystore build/my-signing.jks -alias readeros -keyalg RSA -keysize 3072 -validity 3650`; answer its password prompts privately. Save that password in a file outside the repository, readable only by you, then set `READEROS_KEYSTORE` and `READEROS_SIGNING_PASS_FILE` to those paths. Do not place passwords in command arguments or Git. Keep the key backed up privately; future updates to your fork need the same signing identity.

`build.sh` pins the official certificate, so your fork must replace `expected_cert` with your keystore's SHA-256 certificate fingerprint before running `./build.sh`. You can read the fingerprint with `keytool -list -v -keystore build/my-signing.jks -alias readeros` (remove colons and use lowercase for the script). Update the certificate check in `install.sh` to that same value. Change output filenames and app version metadata for your fork, so its builds cannot be mistaken for the official v1.0 release. Keep checksum and signature verification enabled. Then run `./build.sh` and the relevant smoke tests.

Independently signed forks cannot update the official APK in place. You may need to select your old Home app, uninstall official ReaderOS, and then install your fork; backup or record ReaderOS preferences first. Reader apps, books and reading history live outside ReaderOS. Give a fork a distinct package name if it will coexist with the official release.

Verify your APK, manifest, signer, and installation kit before sharing. Never commit or distribute the official signing key or your own private key. Respect [the project license](../LICENSE) and [third-party notice](../THIRD_PARTY_NOTICES.md).
