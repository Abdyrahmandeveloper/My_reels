#!/usr/bin/env python3
"""Rebuild every app icon from my_reels_logo.jpg.

The source artwork is now a complete, square app icon (dark background with
the My Reels mark already baked in). Each target size is produced by resizing
the master; maskable/adaptive variants keep the mark inside the OS safe zone
by scaling it down onto the app's dark shell colour (#0B0D10).

Usage: python3 tool/make_logo_assets.py
"""

from __future__ import annotations

import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "my_reels_logo.jpg"
ASSET = ROOT / "assets" / "images" / "my_reels_logo.png"

ICON_SIZE = 1024
BACKGROUND = (11, 13, 16, 255)
FULL_RATIO = 0.82
MASKABLE_RATIO = 0.62


def matte_logo() -> Image.Image:
    """Matte out the dark background so only the gallery/play mark stays."""
    image = Image.open(SOURCE).convert("RGB")
    pixels = np.asarray(image).astype(np.int16)
    high = pixels.max(axis=2)
    low = pixels.min(axis=2)
    # The background is the very dark shell colour (#0B0D10); the tiles are
    # noticeably lighter steel blue / cyan. Only the near-black background
    # becomes transparent, so the phone's launcher can paint its own backdrop.
    dark_bg = high < 48
    mask = Image.fromarray((dark_bg * 255).astype(np.uint8), "L")
    mask = mask.filter(ImageFilter.MinFilter(3))
    alpha = ImageOps.invert(mask).filter(ImageFilter.GaussianBlur(0.6))
    logo = image.convert("RGBA")
    logo.putalpha(alpha)
    bbox = logo.getbbox()
    if bbox:
        logo = logo.crop(bbox)
    # Upscale so large icons stay crisp.
    master = 2048
    scale = master / max(logo.width, logo.height)
    if scale > 1:
        logo = logo.resize(
            (round(logo.width * scale), round(logo.height * scale)),
            Image.LANCZOS,
        )
    return logo


def rounded_mask(size: int, radius: int) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle((0, 0, size - 1, size - 1), radius=radius, fill=255)
    return mask


def icon(
    master: Image.Image,
    size: int,
    ratio: float = 1.0,
    *,
    rounded: bool = False,
) -> Image.Image:
    """Dark square (optionally rounded) with the mark filling it."""
    if ratio >= 1.0:
        canvas = Image.new("RGBA", (size, size), BACKGROUND)
        target = int(size * FULL_RATIO)
        scaled = master.copy()
        scaled.thumbnail((target, target), Image.LANCZOS)
        canvas.alpha_composite(
            scaled, ((size - scaled.width) // 2, (size - scaled.height) // 2)
        )
        out = canvas
    else:
        canvas = Image.new("RGBA", (size, size), BACKGROUND)
        target = int(size * ratio)
        scaled = master.copy()
        scaled.thumbnail((target, target), Image.LANCZOS)
        canvas.alpha_composite(
            scaled, ((size - scaled.width) // 2, (size - scaled.height) // 2)
        )
        out = canvas
    if rounded:
        radius = int(size * 0.22)
        out = out.copy()
        out.putalpha(rounded_mask(size, radius))
        # composite onto dark bg so corners aren't transparent in RGB saves
        bg = Image.new("RGBA", (size, size), BACKGROUND)
        bg.alpha_composite(out)
        out = bg
    return out


def foreground(master: Image.Image, size: int, ratio: float = MASKABLE_RATIO) -> Image.Image:
    """Transparent layer for Android adaptive icons (cropped by the launcher)."""
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    target = int(size * ratio)
    scaled = master.copy()
    scaled.thumbnail((target, target), Image.LANCZOS)
    canvas.alpha_composite(
        scaled, ((size - scaled.width) // 2, (size - scaled.height) // 2)
    )
    return canvas


def write_adaptive_icon() -> None:
    res = ROOT / "android/app/src/main/res"
    xml = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
"""
    target = res / "mipmap-anydpi-v26" / "ic_launcher.xml"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(xml)

    values = res / "values" / "colors.xml"
    values.parent.mkdir(parents=True, exist_ok=True)
    values.write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<resources>\n"
        '    <color name="ic_launcher_background">#0B0D10</color>\n'
        "</resources>\n"
    )


def main() -> None:
    master = matte_logo()
    ASSET.parent.mkdir(parents=True, exist_ok=True)
    in_app = master.copy()
    in_app.thumbnail((360, 360), Image.LANCZOS)
    in_app.save(ASSET, optimize=True)
    print(f"wrote {ASSET.relative_to(ROOT)} ({master.width}x{master.height})")

    branding = ROOT / "build" / "branding"
    branding.mkdir(parents=True, exist_ok=True)
    icon(master, ICON_SIZE, rounded=True).save(branding / "my_reels_icon_1024.png")

    densities = {
        "mdpi": 48,
        "hdpi": 72,
        "xhdpi": 96,
        "xxhdpi": 144,
        "xxxhdpi": 192,
    }
    for density, size in densities.items():
        path = (
            ROOT
            / "android/app/src/main/res"
            / f"mipmap-{density}"
            / "ic_launcher.png"
        )
        icon(master, size).convert("RGB").save(path)
        print(f"wrote {path.relative_to(ROOT)}")

    for density, size in densities.items():
        path = (
            ROOT
            / "android/app/src/main/res"
            / f"mipmap-{density}"
            / "ic_launcher_foreground.png"
        )
        foreground(master, int(round(size * 108 / 48))).save(path)
    write_adaptive_icon()
    print("wrote Android adaptive icon")

    ios = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    contents = json.loads((ios / "Contents.json").read_text())
    for entry in contents["images"]:
        filename = entry.get("filename")
        if not filename:
            continue
        points = float(entry["size"].split("x")[0])
        scale = float(entry["scale"].rstrip("x"))
        side = int(round(points * scale))
        icon(master, side).convert("RGB").save(ios / filename, "PNG")
    print("wrote iOS app icons")

    macos = ROOT / "macos/Runner/Assets.xcassets/AppIcon.appiconset"
    if macos.exists():
        mac_entries = json.loads((macos / "Contents.json").read_text())
        for entry in mac_entries["images"]:
            filename = entry.get("filename")
            if not filename:
                continue
            points = float(entry["size"].split("x")[0])
            scale = float(entry["scale"].rstrip("x"))
            side = int(round(points * scale))
            icon(master, side, rounded=True).convert("RGB").save(
                macos / filename, "PNG"
            )
        print("wrote macOS app icons")

    web = ROOT / "web" / "icons"
    icon(master, 192).save(web / "Icon-192.png")
    icon(master, 512).save(web / "Icon-512.png")
    icon(master, 192, MASKABLE_RATIO).save(web / "Icon-maskable-192.png")
    icon(master, 512, MASKABLE_RATIO).save(web / "Icon-maskable-512.png")
    icon(master, 64, 0.86, rounded=True).save(ROOT / "web" / "favicon.png")
    print("wrote web icons")

    ico = icon(master, 256, 0.78, rounded=True)
    ico.save(
        ROOT / "windows/runner/resources/app_icon.ico",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )
    print("wrote windows icon")


if __name__ == "__main__":
    main()
