# ORBIT THEME STUDIO — Android app

ORBIT is a native Flutter Android workspace for organizing PS4 theme assets, with an optional connection to the repository's existing FastAPI theme engine.

## Native offline workspace

- Create and reopen local theme projects.
- Import image, audio and other asset files from Android storage.
- Keep project metadata and imported assets inside the app's private documents directory.
- Preview imported images locally.
- Play supported audio files using the device audio player.
- Export a ZIP backup of a project and restore it later.
- The workspace does not require the Python server for these local project tasks.

The preview in this native workspace is an asset preview, not a pixel-perfect PS4 simulator. The full console-screen preview, media conversion, theme validation and source export remain in the existing web theme engine.

## Build locally

Install Flutter and the Android SDK, then run:

```bash
cd android_app
flutter create . --platforms=android
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The release APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

## Automated APK build

The GitHub Actions workflow `.github/workflows/orbit-android.yml` runs on pushes affecting `android_app/`, pull requests, and manual dispatch. It generates the Android platform scaffold, resolves dependencies, runs analysis and tests, builds a release APK, and uploads the APK as the `orbit-theme-studio-android-apk` workflow artifact.

The APK is not committed to the repository. Download it from the successful workflow run's Artifacts section.

## Connect the full PS4 theme engine

Start the existing Python theme studio first. On the same phone, use `http://127.0.0.1:8000`; on a trusted private Wi-Fi network, enter the host device's LAN URL.

The Android app does not bundle Python, FFmpeg, or Sony's proprietary packaging executables. The full theme engine still requires its documented host environment. A genuine PS4 PKG can only be built where the project's authorized packaging toolchain is installed; the app does not fabricate or label a source ZIP as an installable package.

## Local network note

The Android manifest permits cleartext HTTP so the app can connect to a local development server. Use localhost or a trusted private network only. Do not expose the editor server or FTP service to the public internet.
