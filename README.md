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

## Automatic publishing when a version goes live on Play (maintainers)

Instead of running **Publish APK** by hand, you can let the repository publish a version as soon as it is live on the Google Play production track.

1. After submitting a version to Play production, go to **Actions → Start watching Play production → Run workflow** (leave **stop** unchecked). This enables the **Watch Play production** workflow and shows the current GitHub latest release and its versionCode.
2. While enabled, **Watch Play production** runs on a schedule (hourly at minute 17 UTC; change the `cron` line in `.github/workflows/watch-play-production.yml`). Each run reads the Play production track (it opens a Play edit, reads the track and deletes the edit; it never commits anything) and takes the largest versionCode among releases with status `inProgress` (staged rollout) or `completed`. `halted` and `draft` releases are ignored.
3. If that versionCode is larger than the GitHub latest release's versionCode, it calls **Publish APK** (same download and verification, `dry_run: false`, marked as latest), and after a successful publish it **disables itself**. If it is not larger, the run does nothing and the watch stays enabled (for example while Play review is pending).
4. If publishing fails (e.g. a verification check), the run fails, GitHub sends the usual failure email, and the watch stays enabled, so the next run tries again. Fix the cause or stop the watch.
5. To stop watching without publishing (review rejected, version will not ship), run **Start watching Play production** with **stop** checked.

Notes:

- **Watch Play production** is meant to stay disabled when nothing is pending. A disabled workflow cannot be run manually either; enable it with **Start watching Play production** first. You can also run it manually with **dry_run** checked to see which version it would publish without publishing.
- Manual and automatic publishes share the `publish-apk` concurrency group, so they never run at the same time; publishing the same version twice is a no-op.
- If Play returns HTTP 403, the service account lacks the Play Console permission needed to read release tracks through the edits API. The run fails and the summary shows Play's error message; grant the permission in Play Console → Users and permissions.
- Another repository (e.g. Android CI) can start the watch by dispatching `watch-play-control.yml` with a token that has `actions: write` on this repository (`gh workflow run watch-play-control.yml -R <this repo>`).
- The version-selection logic is in `.github/scripts/play-watch.sh`; run `bash .github/scripts/test-play-watch.sh` to test it with fake Play responses.
