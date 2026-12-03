# Android Online PKG Build Service

The Android companion uploads its editable project ZIP to:

`POST /api/android/pkg-build`

The service validates the manifest and assets, converts supported audio, assembles the theme, invokes the repository's existing PS4 package builder, and returns the resulting `.pkg` as an octet-stream response.

## Host requirements

- Windows 10/11 host (the current `orbis-pub-cmd.exe` packaging integration is Windows-only).
- Python 3.10 or newer.
- Dependencies from `requirements.txt`.
- FFmpeg and FFprobe on PATH.
- The required packaging files installed locally under `tools/`: `orbis-pub-cmd.exe`, `ext/sc.exe`, `ext/di.exe`, and `ext/libatrac9.dll`.
- `at9tool.exe` is optional. Without it, background music must already be a compatible 48 kHz ATRAC9 `.at9` file.

The proprietary packaging executables are intentionally not included or redistributed by this repository. Install only tools you are authorized to use.

## Start the service

From PowerShell in the repository directory:

```powershell
$env:ANDROID_PKG_BUILD_TOKEN = "replace-with-a-long-random-secret"
.\run.ps1
```

Keep the service behind a trusted network or HTTPS reverse proxy. Do not expose an unauthenticated build endpoint to the public internet. The token is checked against the `X-Build-Token` request header. If the environment variable is unset, token authentication is disabled; set it before accepting remote requests.

## Configure the Android app

In BLACK//GRAPHITE Theme Studio, open Export, choose Configure server, and enter the HTTPS base URL of this service plus the same build token. Enter a valid PS4 Title ID in the export screen, such as `CUSA12345`, then select Build PKG online.

## Current limitations

- The Android app uploads the supported still-image and audio slots. Animated RAF scenes and the full desktop builder's 23 image slots are not yet transferred by this companion endpoint.
- The music slot must be ATRAC9 `.at9` unless `at9tool.exe` is installed on the Windows host for conversion.
- Offline Android PKG creation is not implemented. Offline mode performs project checks only.
- A successful HTTP response is checked for the PS4 PKG magic header before the app saves it. This is a format sanity check, not a guarantee that every console will accept every theme.
