#!/usr/bin/env python3
"""Generate the BLACK VOID image preset ZIP consumed by /api/preset/black-void/import.

Requires Pillow: python -m pip install Pillow
The archive contains all 23 image slots at the exact dimensions expected by
app/config.py. It creates artwork locally; no network access is used.
"""
from __future__ import annotations

import hashlib
import math
import struct
import zipfile
from pathlib import Path

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError as exc:
    raise SystemExit("Pillow is required. Install it with: python -m pip install Pillow") from exc

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "BLACK-VOID-theme-assets.zip"
FUNCTIONS = ["community", "event", "friend", "message", "notification", "party", "power", "setting", "trophy"]
CONTENTS = ["browser", "disc", "discoverlay", "folder", "gallery", "library", "livefromps", "shareplay", "tvvideo", "usbmusic"]
LABELS = {
    "community":"C", "event":"E", "friend":"F", "message":"M", "notification":"N",
    "party":"P", "power":"P", "setting":"S", "trophy":"T",
    "browser":"B", "disc":"D", "discoverlay":"D", "folder":"F", "gallery":"G",
    "library":"L", "livefromps":"L", "shareplay":"S", "tvvideo":"T", "usbmusic":"U",
}

def font(size: int):
    for name in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/system/fonts/Roboto-Regular.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()

def background(size: tuple[int, int], variant: int = 0) -> Image.Image:
    w, h = size
    im = Image.new("RGB", size)
    px = im.load()
    cx, cy = w * (0.70 if variant % 2 == 0 else 0.34), h * 0.48
    scale = max(w, h)
    for y in range(h):
        for x in range(w):
            glow = max(0.0, 1.0 - math.hypot(x-cx, y-cy) / (scale * 0.72))
            wave = 0.5 + 0.5 * math.sin((x / w * 5.0) + (y / h * 2.0) + variant)
            v = int(4 + glow * 19 + wave * 3)
            px[x, y] = (v, v + 1, v + 3)
    d = ImageDraw.Draw(im, "RGBA")
    # Subtle orbital arcs and metallic horizon lines.
    for i in range(5):
        pad = int(min(w, h) * (0.16 + i * 0.105))
        d.arc((cx-pad, cy-pad*0.58, cx+pad, cy+pad*0.58), 195, 345,
              fill=(190, 198, 210, max(12, 42-i*6)), width=max(1, w//1400))
    d.line((0, int(h*.79), w, int(h*.73)), fill=(190, 198, 210, 35), width=max(1, h//500))
    d.ellipse((int(cx-w*.012), int(cy-h*.025), int(cx+w*.012), int(cy+h*.025)),
              outline=(220, 225, 235, 105), width=max(2, w//500))
    # BLACK VOID wordmark.
    f = font(max(18, w//34))
    d.text((int(w*.065), int(h*.77)), "BLACK VOID", font=f, fill=(225, 230, 238, 220))
    d.text((int(w*.067), int(h*.77 + h*.055)), "PLAYSTATION THEME  /  SILVER EDITION",
           font=font(max(10, w//105)), fill=(130, 140, 154, 180))
    return im

def icon(size: int, key: str, idx: int) -> Image.Image:
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = size / 2
    # A restrained silver ring with a small highlight break.
    width = max(2, size // 28)
    r = size * 0.34
    d.arc((c-r, c-r, c+r, c+r), 28, 332, fill=(204, 211, 222, 245), width=width)
    d.arc((c-r*.82, c-r*.82, c+r*.82, c+r*.82), 205, 340,
          fill=(105, 116, 132, 210), width=max(1, width//2))
    # Individual glyph badge; initials keep every icon distinct and legible.
    glyph = LABELS[key]
    f = font(int(size * (0.34 if len(glyph) == 1 else 0.25)))
    box = d.textbbox((0, 0), glyph, font=f)
    tw, th = box[2]-box[0], box[3]-box[1]
    d.text((c-tw/2, c-th/2-box[1]), glyph, font=f, fill=(238, 241, 246, 255))
    # tiny index dot adds a consistent premium accent without using colour.
    d.ellipse((int(c+r*.72)-size//45, int(c-r*.72)-size//45,
               int(c+r*.72)+size//45, int(c-r*.72)+size//45), fill=(245, 247, 250, 230))
    return im

def png_bytes(im: Image.Image) -> bytes:
    from io import BytesIO
    buf = BytesIO()
    im.save(buf, format="PNG", optimize=True)
    return buf.getvalue()

def main() -> None:
    files: dict[str, bytes] = {}
    # Base image is deliberately the exact static PS4 background resolution.
    home = background((1920, 1080), 0)
    files["Image0/texture/background/homescreen.png"] = png_bytes(home)
    files["Image0/texture/background/functionscreen.png"] = png_bytes(background((1920, 1080), 1))
    files["Image0/texture/preview.png"] = png_bytes(background((740, 416), 2))
    files["Sc0/sce_sys/icon0.png"] = png_bytes(background((512, 512), 3))
    for i, name in enumerate(FUNCTIONS):
        files[f"Image0/texture/function_icon/{name}.png"] = png_bytes(icon(128, name, i))
        files[f"Image0/texture/function_icon/{name}_glow.png"] = png_bytes(icon(152, name, i))
    for i, name in enumerate(CONTENTS):
        files[f"Image0/texture/content_icon/{name}.png"] = png_bytes(icon(512, name, i))
    manifest = "".join(f"{hashlib.sha256(blob).hexdigest()}  {name}\n"
                       for name, blob in sorted(files.items()))
    files["MANIFEST.sha256"] = manifest.encode("utf-8")
    with zipfile.ZipFile(OUT, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=8) as zf:
        for name, blob in sorted(files.items()):
            zf.writestr(name, blob)
    print(f"Created {OUT} with {len(files)-1} PNG slots + SHA-256 manifest.")
    print("Import in the running builder with the BLACK VOID preset import endpoint.")

if __name__ == "__main__":
    main()
