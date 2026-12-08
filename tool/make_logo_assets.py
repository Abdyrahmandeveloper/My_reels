#!/usr/bin/env python3
"""Rebuild every app icon from my_reels_logo.jpg.

The source artwork was exported with a checkerboard "transparency" pattern
baked into its JPEG pixels, so the background is matted out here first: every
flat, near-white/near-gray pixel becomes transparent while the blue logo (and
its highlights) stay opaque.

The launcher icons are drawn full-bleed on the app's dark shell colour
(#0B0D10) with the mark filling most of the square, so the icon no longer looks
like a small logo floating on a white plate. Android also gets an adaptive
icon (dark background + logo foreground) for launchers that support it.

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
# The app shell is #0B0D10; the icon uses the same colour instead of white.
BACKGROUND = (11, 13, 16, 255)
# How much of the square the mark covers: nearly full for the square icons,
# a bit less for the maskable/adaptive variants that get cropped by the OS.
FULL_RATIO = 0.9
MASKABLE_RATIO = 0.6


def matte_logo() -> Image.Image:
    image = Image.open(SOURCE).convert("RGB")
    pixels = np.asarray(image).astype(np.int16)
    high = pixels.max(axis=2)
    low = pixels.min(axis=2)
    # Checkerboard squares are bright and colourless; the logo is blue or a
    # saturated highlight. Erode the "flat and light" mask so the thin white
    # ribbon highlights inside the mark are not punched out.
    flat_light = (low > 190) & ((high - low) < 16)
    mask = Image.fromarray((flat_light * 255).astype(np.uint8), "L")
    mask = mask.filter(ImageFilter.MinFilter(5))
    alpha = ImageOps.invert(mask).filter(ImageFilter.GaussianBlur(0.8))
    logo = image.convert("RGBA")
    logo.putalpha(alpha)
    logo = logo.crop(logo.getbbox())
    # The cropped mark is only ~505x592. Upscale it once so large icons
    # (iOS 1024, macOS 1024) fill their square instead of thumbnail() refusing
    # to enlarge the artwork.
    master = 2048
    scale = master / max(logo.width, logo.height)
    if scale > 1:
        logo = logo.resize(
            (round(logo.width * scale), round(logo.height * scale)),
            Image.LANCZOS,
        )
    return logo


def icon(
    logo: Image.Image,
    size: int,
    ratio: float = FULL_RATIO,
    *,
    rounded: bool = False,
) -> Image.Image:
    """Dark square (optionally rounded) with the mark centred and filling it."""
    canvas = Image.new("RGBA", (size, size), BACKGROUND)
    draw = ImageDraw.Draw(canvas)
    if rounded:
        radius = int(size * 0.22)
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        draw = ImageDraw.Draw(canvas)
        draw.rounded_rectangle(
            (0, 0, size - 1, size - 1), radius=radius, fill=BACKGROUND
        )

    target = int(size * ratio)
    scaled = logo.copy()
    scaled.thumbnail((target, target), Image.LANCZOS)
    x = (size - scaled.width) // 2
    y = (size - scaled.height) // 2
    canvas.alpha_composite(scaled, (x, y))
    return canvas


def foreground(logo: Image.Image, size: int, ratio: float = MASKABLE_RATIO) -> Image.Image:
    """Transparent layer for Android adaptive icons (cropped by the launcher)."""
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    target = int(size * ratio)
    scaled = logo.copy()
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
    logo = matte_logo()
    ASSET.parent.mkdir(parents=True, exist_ok=True)
    # The in-app header draws the mark at 48 logical pixels; keep the asset at
    # a few times that instead of shipping the full-size original.
    in_app = logo.copy()
    in_app.thumbnail((360, 360), Image.LANCZOS)
    in_app.save(ASSET, optimize=True)
    print(f"wrote {ASSET.relative_to(ROOT)} ({logo.width}x{logo.height})")

    branding = ROOT / "build" / "branding"
    branding.mkdir(parents=True, exist_ok=True)
    icon(logo, ICON_SIZE, rounded=True).save(branding / "my_reels_icon_1024.png")

    # Android launcher icons (legacy, square full-bleed on the dark shell).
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
        icon(logo, size).convert("RGB").save(path)
        print(f"wrote {path.relative_to(ROOT)}")

    # Adaptive icon foregrounds: 108dp canvas, logo inside the safe zone.
    for density, size in densities.items():
        path = (
            ROOT
            / "android/app/src/main/res"
            / f"mipmap-{density}"
            / "ic_launcher_foreground.png"
        )
        foreground(logo, int(round(size * 108 / 48))).save(path)
    write_adaptive_icon()
    print("wrote Android adaptive icon")

    # iOS app icons: names in the asset catalog encode size and scale.
    ios = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    contents = json.loads((ios / "Contents.json").read_text())
    for entry in contents["images"]:
        filename = entry.get("filename")
        if not filename:
            continue
        points = float(entry["size"].split("x")[0])
        scale = float(entry["scale"].rstrip("x"))
        side = int(round(points * scale))
        icon(logo, side).convert("RGB").save(ios / filename, "PNG")
    print("wrote iOS app icons")

    # macOS app icons share the same naming scheme but keep rounded corners.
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
            icon(logo, side, rounded=True).convert("RGB").save(
                macos / filename, "PNG"
            )
        print("wrote macOS app icons")

    # Web icons: the maskable variants need a safe margin.
    web = ROOT / "web" / "icons"
    icon(logo, 192).save(web / "Icon-192.png")
    icon(logo, 512).save(web / "Icon-512.png")
    icon(logo, 192, MASKABLE_RATIO).save(web / "Icon-maskable-192.png")
    icon(logo, 512, MASKABLE_RATIO).save(web / "Icon-maskable-512.png")
    icon(logo, 64, 0.86, rounded=True).save(ROOT / "web" / "favicon.png")
    print("wrote web icons")

    # Windows icon (multi-size .ico).
    ico = icon(logo, 256, 0.78, rounded=True)
    ico.save(
        ROOT / "windows/runner/resources/app_icon.ico",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )
    print("wrote windows icon")


if __name__ == "__main__":
    main()
