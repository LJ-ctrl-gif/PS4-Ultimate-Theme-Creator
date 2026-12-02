#!/usr/bin/env python3
"""Generate BLACK//GRAPHITE artwork and audio source assets.

Requirements: Python 3.10+, numpy, ffmpeg + ffprobe on PATH.
This deliberately creates source assets only. The PS4 builder performs RAF
(DXT1a) conversion and theme assembly; an authorized ATRAC9 encoder is still
required for bgm_home.at9 and authorized Sony publishing tools for a PKG.
"""
from __future__ import annotations

import math
import subprocess
import wave
import zlib
import struct
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "generated"
W, H = 640, 360
FRAMES = 48
FPS = 10
SILVER = np.array([190, 195, 202], dtype=np.float32)


def png(path: Path, arr: np.ndarray) -> None:
    arr = np.asarray(np.clip(arr, 0, 255), dtype=np.uint8)
    if arr.ndim == 2:
        arr = np.repeat(arr[:, :, None], 3, axis=2)
    if arr.shape[2] == 3:
        arr = np.concatenate([arr, np.full((*arr.shape[:2], 1), 255, np.uint8)], axis=2)
    h, w, _ = arr.shape
    raw = b"".join(b"\0" + arr[y].tobytes() for y in range(h))
    def chunk(kind: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def scene(t: float, width: int = W, height: int = H) -> np.ndarray:
    y, x = np.mgrid[0:height, 0:width]
    xx, yy = x / width, y / height
    base = 3.0 + 7.0 * np.exp(-((yy - .52) / .5) ** 2)
    glow = 13 * np.exp(-((yy - (.58 + .06 * np.sin(xx * 5 + t))) / .07) ** 2)
    wave1 = np.exp(-((yy - (.72 + .10 * np.sin(xx * 7 - t * 1.2))) / .022) ** 2)
    wave2 = np.exp(-((yy - (.48 + .07 * np.sin(xx * 5 + t * .8))) / .035) ** 2)
    wave3 = np.exp(-((yy - (.25 + .035 * np.sin(xx * 9 - t))) / .018) ** 2)
    bands = 44 * wave1 + 25 * wave2 + 17 * wave3
    shimmer = 4 * (np.sin(xx * 40 + t * 2) + np.cos(yy * 31 - t)) ** 2
    v = np.clip(base + glow + bands + shimmer, 0, 110)
    img = np.stack([v * .90, v * .93, v], axis=2)
    # Faint moving charcoal fog columns.
    fog = (np.sin(xx * 11 + t * .45) * np.cos(yy * 8 - t * .3) + 1) * 2.6
    img += fog[:, :, None] * np.array([.62, .65, .69])[None, None, :]
    # Silver particles travel slowly, with a deterministic loop.
    rng = np.random.default_rng(20261202)
    for px, py, speed, radius in zip(rng.random(34), rng.random(34), rng.uniform(.025, .09, 34), rng.uniform(1, 2.5, 34)):
        cx = ((px + t * speed) % 1.0) * width
        cy = ((py + .018 * math.sin(t + px * 13)) % 1.0) * height
        d2 = (x - cx) ** 2 + (y - cy) ** 2
        dot = np.exp(-d2 / (radius * radius * 2)) * 115
        img += dot[:, :, None] * np.array([.82, .86, .93])[None, None, :]
    return np.clip(img, 0, 255).astype(np.uint8)


def line(img, x0, y0, x1, y1, color, thickness=3):
    h, w = img.shape[:2]
    steps = max(abs(x1-x0), abs(y1-y0), 1)
    for i in range(steps + 1):
        x = int(x0 + (x1-x0) * i / steps)
        y = int(y0 + (y1-y0) * i / steps)
        xlo, xhi = max(0, x-thickness), min(w, x+thickness+1)
        ylo, yhi = max(0, y-thickness), min(h, y+thickness+1)
        if xlo < xhi and ylo < yhi:
            img[ylo:yhi, xlo:xhi, :3] = color


def circle(img, cx, cy, r, color, fill=False, thickness=3):
    h, w = img.shape[:2]
    y, x = np.ogrid[:h, :w]
    d = np.sqrt((x-cx)**2 + (y-cy)**2)
    mask = d <= r if fill else np.abs(d-r) <= thickness
    img[mask, :3] = color


def make_icon(path: Path, kind: str, size: int):
    img = np.zeros((size, size, 4), dtype=np.uint8)
    img[:, :, 3] = 0
    c = (205, 211, 220, 255)
    mid = size // 2
    # Soft graphite tile with restrained silver outline.
    img[8:size-8, 8:size-8, :3] = (17, 18, 21)
    img[8:size-8, 8:size-8, 3] = 225
    circle(img, mid, mid, int(size*.34), c, False, max(1, size//70))
    if kind == "folder":
        line(img, int(size*.22), int(size*.40), int(size*.78), int(size*.40), c, max(2,size//45))
        line(img, int(size*.22), int(size*.40), int(size*.22), int(size*.68), c, max(2,size//45))
        line(img, int(size*.78), int(size*.40), int(size*.78), int(size*.68), c, max(2,size//45))
        line(img, int(size*.22), int(size*.68), int(size*.78), int(size*.68), c, max(2,size//45))
    elif kind in ("power",):
        line(img, mid, int(size*.19), mid, int(size*.51), c, max(2,size//35))
        circle(img, mid, int(size*.53), int(size*.25), c, False, max(2,size//35))
        img[int(size*.24):int(size*.5), int(size*.35):int(size*.65), :3] = (17,18,21)
    elif kind in ("friend","community","party"):
        circle(img, int(size*.40), int(size*.42), int(size*.10), c, True)
        circle(img, int(size*.62), int(size*.44), int(size*.08), c, True)
        line(img, int(size*.23), int(size*.68), int(size*.55), int(size*.68), c, max(2,size//35))
        line(img, int(size*.50), int(size*.68), int(size*.77), int(size*.68), c, max(2,size//35))
    else:
        # A distinctive four-point graphite/silver star mark.
        line(img, mid, int(size*.24), mid, int(size*.76), c, max(2,size//35))
        line(img, int(size*.24), mid, int(size*.76), mid, c, max(2,size//35))
        line(img, int(size*.32), int(size*.32), int(size*.68), int(size*.68), c, max(1,size//50))
        line(img, int(size*.68), int(size*.32), int(size*.32), int(size*.68), c, max(1,size//50))
    png(path, img)


def tone(path: Path, frequencies, duration=.18, volume=.16):
    rate = 48000
    count = int(rate * duration)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1); wf.setsampwidth(2); wf.setframerate(rate)
        samples = []
        for n in range(count):
            t = n / rate
            envelope = min(1, n / 220) * max(0, 1 - n / count)
            value = sum(math.sin(2 * math.pi * f * t) for f in frequencies) / len(frequencies)
            samples.append(struct.pack("<h", int(32767 * volume * envelope * value)))
        wf.writeframes(b"".join(samples))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    still = scene(0, 1920, 1080)
    png(OUT / "wallpaper_home.png", still)
    png(OUT / "wallpaper_function.png", scene(2.4, 1920, 1080))
    png(OUT / "wallpaper_variant_02.png", scene(4.1, 1920, 1080))
    png(OUT / "wallpaper_variant_03.png", scene(6.7, 1920, 1080))
    png(OUT / "boot_concept.png", scene(1.7, 1920, 1080))
    # Generate a seamless 4.8-second loop at a conservative 640x360/10fps.
    frames = OUT / "frames"
    frames.mkdir(exist_ok=True)
    for i in range(FRAMES):
        png(frames / f"frame_{i:03d}.png", scene(2 * math.pi * i / FRAMES))
    ffmpeg = subprocess.run(
        ["ffmpeg", "-y", "-framerate", str(FPS), "-i", str(frames / "frame_%03d.png"),
         "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", "-movflags", "+faststart",
         str(OUT / "black_graphite_loop.mp4")],
        check=False, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    if ffmpeg.returncode:
        raise SystemExit("FFmpeg failed: " + ffmpeg.stderr[-1600:])
    # All canonical function and content icon filenames expected by the builder.
    for name in ("community","event","friend","message","notification","party","power","setting","trophy"):
        make_icon(OUT / "function_icons" / f"{name}.png", name, 128)
    for name in ("browser","disc","discoverlay","folder","gallery","library","livefromps","shareplay","tvvideo","usbmusic"):
        make_icon(OUT / "content_icons" / f"{name}.png", name, 512)
    tone(OUT / "se_cursor.wav", [880], .07, .10)
    tone(OUT / "se_decide.wav", [660, 990], .16, .13)
    tone(OUT / "se_cancel.wav", [440, 330], .16, .12)
    # A preview/source loop only. Convert to ATRAC9 with the authorized at9tool
    # before assigning it to sound/bgm_home.at9 in the PS4 package builder.
    rate = 48000
    with wave.open(str(OUT / "bgm_source_only.wav"), "wb") as wf:
        wf.setnchannels(1); wf.setsampwidth(2); wf.setframerate(rate)
        data = []
        for n in range(rate * 8):
            t = n / rate
            env = min(1, t * 2, (8-t) * 2)
            v = .07 * env * (math.sin(2*math.pi*110*t) + .45*math.sin(2*math.pi*164.81*t))
            data.append(struct.pack("<h", int(32767*v)))
        wf.writeframes(b"".join(data))
    print(f"Generated BLACK//GRAPHITE assets in: {OUT}")
    print("Animation source: black_graphite_loop.mp4 (48 frames, 640x360, 10 fps)")
    print("Music is WAV source only; PS4 menu music requires authorized ATRAC9 conversion.")
    print("Use the Theme Creator to import images/audio, select Animated background, then export source ZIP.")

if __name__ == "__main__":
    main()
