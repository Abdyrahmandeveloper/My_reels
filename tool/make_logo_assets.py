#!/usr/bin/env python3
"""Rebuild every app icon from the My Reels mark.

The mark is drawn in code (tool/my_reels_logo.py), so the icons no longer come
from a bitmap source and there is no matting noise to clean up. Adaptive and
maskable variants keep the mark inside the OS safe zone by scaling the whole
plate down onto the app's dark shell colour (#0B0D10).

Usage: python3 tool/make_logo_assets.py
"""

from __future__ import annotations

import json
from pathlib import Path

from my_reels_logo import render

ROOT = Path(__file__).resolve().parent.parent
ASSET = ROOT / "assets" / "images" / "my_reels_logo.png"

ICON_SIZE = 1024
FULL_RATIO = 1.0
MASKABLE_RATIO = 0.72

DENSITIES = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}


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
    branding = ROOT / "build" / "branding"
    branding.mkdir(parents=True, exist_ok=True)

    # In-app logo: the card only, so the app's own tile shows behind it.
    ASSET.parent.mkdir(parents=True, exist_ok=True)
    render(360, plate_on=False, background=None).save(ASSET, optimize=True)
    print(f"wrote {ASSET.relative_to(ROOT)}")

    render(ICON_SIZE, ratio=FULL_RATIO, rounded=True).convert("RGB").save(
        branding / "my_reels_icon_1024.png"
    )
    render(ICON_SIZE, plate_on=False, background=None).save(
        branding / "my_reels_mark_1024.png"
    )

    for density, size in DENSITIES.items():
        path = ROOT / "android/app/src/main/res" / f"mipmap-{density}" / "ic_launcher.png"
        render(size, ratio=FULL_RATIO).convert("RGB").save(path)
        print(f"wrote {path.relative_to(ROOT)}")

    for density, size in DENSITIES.items():
        path = (
            ROOT
            / "android/app/src/main/res"
            / f"mipmap-{density}"
            / "ic_launcher_foreground.png"
        )
        render(
            int(round(size * 108 / 48)), ratio=MASKABLE_RATIO, background=None
        ).save(path)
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
        render(side, ratio=FULL_RATIO).convert("RGB").save(ios / filename, "PNG")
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
            render(side, ratio=FULL_RATIO, rounded=True).convert("RGB").save(
                macos / filename, "PNG"
            )
        print("wrote macOS app icons")

    web = ROOT / "web" / "icons"
    render(192, ratio=FULL_RATIO).save(web / "Icon-192.png")
    render(512, ratio=FULL_RATIO).save(web / "Icon-512.png")
    render(192, ratio=MASKABLE_RATIO).save(web / "Icon-maskable-192.png")
    render(512, ratio=MASKABLE_RATIO).save(web / "Icon-maskable-512.png")
    render(64, rounded=True).save(ROOT / "web" / "favicon.png")
    print("wrote web icons")

    ico = render(256, rounded=True)
    ico.save(
        ROOT / "windows/runner/resources/app_icon.ico",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )
    print("wrote windows icon")


if __name__ == "__main__":
    main()
