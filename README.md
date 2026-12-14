# Asgard AI for Android — releases

Official Android APK downloads for **Asgard AI** (`com.asgardai.app`), for devices that cannot use Google Play.

- Latest APK: <https://github.com/asgard-ai-platform/asgard-app-android-releases/releases/latest/download/asgard-android.apk>
- Each release lists its `versionName`, `versionCode`, release date and a `SHA-256` checksum (`asgard-android.apk.sha256`).
- The APK is the Google Play–signed universal APK, the same signature as the Play Store version, so updating between the two keeps your data.

If you can use Google Play, install from there instead: <https://play.google.com/store/apps/details?id=com.asgardai.app>

This repository holds release assets only. Source code is not published here.

## Publishing a new version (maintainers)

1. Go to **Actions → Publish APK → Run workflow**.
2. Enter the Play `version_code` (e.g. `302`) and keep **dry_run** checked. The run downloads the Play-signed universal APK, verifies it (package, versionCode, signing certificate, ABIs, no split requirements, no Play automatic-protection `com.pairip` check), and attaches the APK and checksum to the run as an artifact.
3. If the dry run passes, run it again with **dry_run** unchecked to publish release `v{versionName}-{versionCode}`. It is marked as latest only when its versionCode is newer than the current latest release.
4. Signing checks: every signer for Android 16 and below must match repository variable `EXPECTED_SIGNING_CERT_SHA256`. Google Play also adds V3.2 hybrid (post-quantum) signers for Android 17+; their certificate SHA-256s must be listed (comma-separated) in repository variable `EXPECTED_HYBRID_CERT_SHA256S`, otherwise the run fails and prints the values it found. All signers are listed in the run summary.
