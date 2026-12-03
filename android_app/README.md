# BLACK//GRAPHITE Theme Studio — Android Companion

The Flutter app lets you assign your own background, icon, and audio assets, preview the project, and export an editable ZIP backup.

## Online PS4 PKG build

The Export screen can upload a project ZIP to the repository API route `POST /api/android/pkg-build`. The service uses the existing desktop theme assembly and PKG builder.

The build API must run on a trusted **Windows host** with the required packaging executables installed locally. See [Android Online Build Service](../docs/android-online-build.md) for setup, token configuration, and limitations.

The app sends the project ZIP, theme name, and editable PS4 Title ID, then saves and shares the returned `.pkg`. The app checks the PKG signature/header before saving.

## Offline mode

Offline mode currently validates that the required local project assets are present. It does **not** create a PS4 PKG because the repository's current package toolchain depends on Windows executables and no Android-native replacement has been integrated.

A project ZIP is an editable backup, not a console-installable package.
