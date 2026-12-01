# Security and privacy notes — v1.0

ReaderOS is a local launcher and transfer receiver. It has no account, analytics, telemetry, cloud service, background service, or third-party SDK. Reader choice and favorites are stored in app-private preferences; backup is disabled. ReaderOS does not read reader histories, bypass DRM, or modify third-party reading apps.

## Send Books

- The receiver starts only after a tap, binds to the detected Wi-Fi IPv4 address, and has a 15-minute session deadline. Stop closes an active upload connection. An upload that reaches the deadline is rejected and its temporary file deleted; a stalled socket can take up to its 20-second read timeout to notice expiry.
- The temporary URL contains a fresh 96-bit random code. Requests without the code are rejected. The server limits headers, applies socket timeouts, rejects transfer encoding and duplicate `Content-Length`, and limits each upload to 50 MB.
- Names are reduced to a safe basename, invalid characters are replaced, only `.epub` and `.pdf` are accepted, PDF/EPUB signatures are checked, and duplicate names receive a numeric suffix. Uploads are written to a temporary file and moved only after validation. ReaderOS never overwrites an existing book.
- Transfer uses **plain HTTP** on the local network. Anyone able to observe traffic or obtain the temporary link may submit files while the session is active. Use only a trusted Wi-Fi network, do not share the link, and stop receiving when done. A copied link can remain in the system clipboard until replaced.
- Books are stored in shared `/storage/emulated/0/Books` so KOReader can access them. Android's `MANAGE_EXTERNAL_STORAGE` permission is broad; the user must grant it explicitly for transfer. The app does not use it for reader launching. [Android documents the scope and policy of all-files access](https://developer.android.com/training/data-storage/manage-all-files). Google Play distribution eligibility has not been established for this permission.

## Installation and recovery

The installer verifies APK checksum, package identity, min Android version, APK signature, and the pinned ReaderOS signing-certificate fingerprint. Android enforces signing compatibility on in-place upgrades. The build refuses a missing or different signing key and signs a candidate before replacing a release APK. The private signing key and password file remain outside the public kit at mode 600. The kit includes no private keys, archives, or development intermediates.

`cleanup.sh` is separate and opt-in. It only proposes verified nonessential packages on the recorded onn Android 14 profile, prompts before per-user disabling, and journals attempted changes. `rollback.sh` restores that ledger before removing ReaderOS. Neither tool clears reader data or books.

## Remaining security limits

The receiver has no TLS because it is designed for short sessions on trusted local Wi-Fi. File validation is lightweight (format signatures, not complete semantic parsing). Network exposure and stop behavior need physical retesting after Wi-Fi binding changes. The release signing identity is the existing local key; the release owner must keep all private checkpoints and signing files secured and plan future developer-registration requirements before broad distribution.
