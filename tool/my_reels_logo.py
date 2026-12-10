#!/usr/bin/env python3
"""Draw the My Reels mark: a tilted reel card with a play mark on it.

The artwork is pure geometry, drawn at 2x and downsampled, so it stays crisp at
every size. ``make_logo_assets.py`` uses it to build every app icon.

    python3 tool/my_reels_logo.py     # write review previews
"""

from __future__ import annotations

from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "build" / "branding"

DESIGN = 1024
SS = 2
CANVAS = DESIGN * SS

SHELL = (11, 13, 16, 255)           # app dark shell #0B0D10
ACCENT = (56, 189, 248)             # #38BDF8
LIGHT = (142, 213, 255)             # #8ED5FF
CARD_EDGE = (223, 240, 253)
SKY_TOP = (120, 236, 255, 255)      # bright turquoise
SKY_BOTTOM = (26, 118, 255, 255)    # deep blue
RIDGE = (12, 62, 168, 255)
PLAY = (255, 255, 255, 245)


def p(v: float) -> float:
    return v * SS


def blank() -> Image.Image:
    return Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))


def rrect_mask(size: float, radius: float, center=None) -> Image.Image:
    mask = Image.new("L", (CANVAS, CANVAS), 0)
    half = p(size) / 2
    cx, cy = center or (DESIGN / 2, DESIGN / 2)
    ImageDraw.Draw(mask).rounded_rectangle(
        [p(cx) - half, p(cy) - half, p(cx) + half, p(cy) + half],
        radius=p(radius),
        fill=255,
    )
    return mask


def linear_fill(mask: Image.Image, top, bottom) -> Image.Image:
    ramp = Image.new("RGBA", (1, 512))
    draw = ImageDraw.Draw(ramp)
    for y in range(512):
        t = y / 511
        draw.point(
            (0, y),
            tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(4)),
        )
    ramp = ramp.resize((CANVAS, CANVAS), Image.BILINEAR)
    ramp.putalpha(mask)
    return ramp


def glow(mask: Image.Image, color, blur: float, alpha: float) -> Image.Image:
    halo = Image.new("RGBA", (CANVAS, CANVAS), tuple(color[:3]) + (0,))
    halo.putalpha(mask.filter(ImageFilter.GaussianBlur(p(blur))))
    halo.putalpha(halo.split()[-1].point(lambda v: int(v * alpha)))
    return halo


def outline(mask: Image.Image, width: float) -> Image.Image:
    eroded = mask.filter(ImageFilter.MinFilter(2 * int(p(width)) + 1))
    return ImageChops.subtract(mask, eroded)


def shadow_of(mask: Image.Image, blur: float, dx: float, dy: float, alpha: float):
    layer = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 255))
    layer.putalpha(mask.filter(ImageFilter.GaussianBlur(p(blur))))
    layer.putalpha(layer.split()[-1].point(lambda v: int(v * alpha)))
    shifted = blank()
    shifted.alpha_composite(layer, (int(p(dx)), int(p(dy))))
    return shifted


def top_gloss(mask: Image.Image, strength: float = 0.30, depth: float = 0.55) -> Image.Image:
    ramp = Image.new("L", (1, 512))
    draw = ImageDraw.Draw(ramp)
    for y in range(512):
        t = y / 511
        value = 0.0 if t > depth else (1 - t / depth)
        draw.point((0, y), int(255 * value))
    ramp = ramp.resize((CANVAS, CANVAS), Image.BILINEAR)
    band = ImageChops.multiply(ramp, mask).point(lambda v: int(v * strength))
    layer = Image.new("RGBA", (CANVAS, CANVAS), (255, 255, 255, 255))
    layer.putalpha(band)
    return layer


def rotated(layer: Image.Image, degrees: float) -> Image.Image:
    return layer.rotate(degrees, resample=Image.BICUBIC, center=(CANVAS / 2, CANVAS / 2))


def radial_glow(center, radius: float, color, alpha: float) -> Image.Image:
    halo = Image.new("RGBA", (108, 108), tuple(color[:3]) + (0,))
    draw = ImageDraw.Draw(halo)
    for step in range(54, 0, -1):
        t = step / 54
        r = 54 * (1 - t)
        draw.ellipse(
            [54 - r, 54 - r, 54 + r, 54 + r],
            fill=tuple(color[:3]) + (int(255 * alpha * t * t),),
        )
    big = halo.resize((int(p(radius * 2)), int(p(radius * 2))), Image.LANCZOS)
    layer = blank()
    layer.alpha_composite(
        big, (int(p(center[0]) - big.width / 2), int(p(center[1]) - big.height / 2))
    )
    return layer


def play_mark(width: float, height: float, color, center) -> Image.Image:
    layer = blank()
    cx, cy = p(center[0]), p(center[1])
    w, h = p(width), p(height)
    ImageDraw.Draw(layer).polygon(
        [(cx - w / 2, cy - h / 2), (cx - w / 2, cy + h / 2), (cx + w / 2, cy)],
        fill=color,
    )
    return layer


def photo_card() -> Image.Image:
    """The tilted reel card: pale frame, sky, sun, two ridges, play mark."""
    size, radius, center = 610.0, 50.0, (505.0, 512.0)
    frame = rrect_mask(size, radius, center)
    inner = rrect_mask(size - 34, radius - 17, center)

    art = linear_fill(inner, SKY_TOP, SKY_BOTTOM)
    scene = blank()
    draw = ImageDraw.Draw(scene)
    x, y = p(center[0]), p(center[1])
    sun_r = p(size * 0.085)
    draw.ellipse(
        [x + p(size * 0.13) - sun_r, y - p(size * 0.27) - sun_r,
         x + p(size * 0.13) + sun_r, y - p(size * 0.27) + sun_r],
        fill=(255, 255, 255, 205),
    )
    half = p(size) / 2
    draw.polygon(
        [
            (x - half, y + half),
            (x - half, y + p(size * 0.12)),
            (x - p(size * 0.08), y - p(size * 0.22)),
            (x + p(size * 0.26), y + half),
        ],
        fill=RIDGE,
    )
    draw.polygon(
        [
            (x - p(size * 0.12), y + half),
            (x + p(size * 0.12), y - p(size * 0.04)),
            (x + half, y + half),
        ],
        fill=tuple(min(255, c + 30) for c in RIDGE[:3]) + (255,),
    )
    scene.putalpha(ImageChops.multiply(scene.split()[-1], inner))
    art.alpha_composite(scene)

    card = blank()
    card.alpha_composite(shadow_of(frame, 24, 0, 14, 0.55))
    card.alpha_composite(linear_fill(frame, CARD_EDGE + (255,), (176, 208, 234, 255)))
    card.alpha_composite(art)
    card.alpha_composite(top_gloss(inner, 0.24, 0.45))

    hole = play_mark(232, 260, PLAY, (556, 534)).split()[-1]
    play_layer = Image.new("RGBA", (CANVAS, CANVAS), PLAY[:3] + (255,))
    play_layer.putalpha(hole)
    card.alpha_composite(glow(hole, (0, 0, 0), 12, 0.30))
    card.alpha_composite(play_layer)
    return rotated(card, -7)


def plate() -> Image.Image:
    """The dark tile with the neon rim that the card sits on."""
    layer = blank()
    base = rrect_mask(DESIGN, 224)
    layer.alpha_composite(linear_fill(base, (12, 18, 28, 255), (5, 7, 10, 255)))
    layer.alpha_composite(glow(base, ACCENT, 44, 0.38))
    line_mask = outline(rrect_mask(DESIGN - 52, 198), 9)
    layer.alpha_composite(glow(line_mask, ACCENT, 24, 0.75))
    line = Image.new("RGBA", (CANVAS, CANVAS), ACCENT + (255,))
    line.putalpha(line_mask)
    layer.alpha_composite(line)
    layer.alpha_composite(top_gloss(rrect_mask(DESIGN - 8, 222), 0.08, 0.28))
    return layer


@lru_cache(maxsize=None)
def _art(with_plate: bool) -> Image.Image:
    layer = blank()
    if with_plate:
        layer.alpha_composite(plate())
    layer.alpha_composite(radial_glow((505, 512), 470, ACCENT, 0.20))
    layer.alpha_composite(photo_card())
    return layer


def render(
    size: int,
    *,
    plate_on: bool = True,
    ratio: float = 1.0,
    background: tuple[int, int, int, int] | None = SHELL,
    rounded: bool = False,
) -> Image.Image:
    """Finish the mark for one target: optional dark plate, optional round corners."""
    art = _art(plate_on)
    target = int(round(size * ratio))
    scaled = art.copy()
    scaled.thumbnail((target, target), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.alpha_composite(
        scaled, ((size - scaled.width) // 2, (size - scaled.height) // 2)
    )
    if background is not None:
        plate_bg = Image.new("RGBA", (size, size), background)
        plate_bg.alpha_composite(canvas)
        canvas = plate_bg
    if rounded:
        mask = Image.new("L", (size, size), 0)
        ImageDraw.Draw(mask).rounded_rectangle(
            (0, 0, size - 1, size - 1), radius=int(size * 0.22), fill=255
        )
        canvas.putalpha(mask)
        plate_bg = Image.new("RGBA", (size, size), background or SHELL)
        plate_bg.alpha_composite(canvas)
        canvas = plate_bg
    return canvas


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    render(1024, rounded=True).convert("RGB").save(OUT / "logo_icon_1024.png")
    render(512, plate_on=False, background=None).save(OUT / "logo_mark_512.png")
    print("wrote build/branding/logo_icon_1024.png and logo_mark_512.png")


if __name__ == "__main__":
    main()
