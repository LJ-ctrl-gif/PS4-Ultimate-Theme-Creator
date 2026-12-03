# BLACK//GRAPHITE Dynamic Edition

A black / charcoal / graphite / silver PS4 theme artwork preset for PS4 Ultimate Theme Creator.

## Generate the assets (Android / Termux or desktop)

```bash
pkg update -y
pkg install -y python python-numpy ffmpeg
python -m pip install --upgrade pip
python presets/black-graphite/generate_assets.py
```

On desktop, install Python 3.10+, NumPy and FFmpeg, then run the same script.

The generator creates:
- 1920×1080 home, function, alternate and boot-concept wallpapers
- a seamless 48-frame 640×360 animated MP4 source with charcoal fog, silver waves, particles and moving highlights
- all 9 canonical PS4 function icons and 10 content icons
- cursor, confirm and cancel WAV source effects
- an original WAV music source for preview/conversion

## Import into the theme creator

1. Start the existing creator with `bash run-termux.sh` (Android) or `run.ps1` (Windows).
2. In Backgrounds, select **Animated**, upload `generated/black_graphite_loop.mp4`, and keep the resolution at **640×360** with **48 frames**. The app converts the source into the console's RAF/DDS scene.
3. Upload `wallpaper_home.png` as the required theme image. Upload `wallpaper_function.png` for the top menu when using static mode; animated mode uses the RAF scene on both screens.
4. Upload the generated function/content icons in the Icons tab.
5. Upload the three WAV effects in the Sounds tab.
6. Menu music requires an authorized ATRAC9 encoder to convert `bgm_source_only.wav` into `bgm_home.at9`. Do not rename WAV to AT9.
7. Use the Preview tab offline after assets have been imported. Export the theme source ZIP from Package.

## Compatibility and honest limits

- The animated wallpaper is a PS4 RAF scene, not an MP4 installed directly on the console.
- The builder enforces the tested 6 MiB RAF payload limit and 48-frame maximum. This preset uses 640×360 / 48 frames to stay within the known limits.
- PS4 themes can customize supported theme backgrounds, icons and sound slots. A standard theme cannot replace the actual firmware boot animation; `boot_concept.png` is a separate artwork concept only.
- WAV effects are source files; the builder converts them to VAG. Menu music must be ATRAC9 `.at9`.
- An exported source ZIP is not an installable PKG. A real PKG requires the authorized Sony publishing tools already documented by the parent project. The generator does not create fake packages or bypass that requirement.
- Test the resulting theme on the target console before treating it as release-ready.

All artwork is generated locally and does not require a network connection after dependencies are installed.
