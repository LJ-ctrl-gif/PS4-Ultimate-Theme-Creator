# ORBIT THEME STUDIO — Android companion

This Flutter app provides an Android launcher and WebView shell for the existing PS4 Ultimate Theme Creator.

## Build

Install Flutter and Android SDK, then:

```bash
cd android_app
flutter create . --platforms=android
flutter pub get
flutter run
flutter build apk --release
```

## Connect

Start the existing Python theme studio first. On the same phone use `http://127.0.0.1:8000`; for a trusted local network, enter the host device's LAN URL.

This initial Android companion does not bundle Python or the PS4 packaging toolchain. It connects to the existing local FastAPI studio, preserving the current editor and its upload/export endpoints. The Android app cannot create a genuine PS4 PKG without the project's authorized packaging executables.
