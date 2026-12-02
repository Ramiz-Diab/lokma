"""Generates a temporary Lokma app icon (a steaming bowl) until a real logo exists.
Usage: python scripts/make_icon.py  -> app/assets/icon/icon.png + icon_foreground.png
"""
from pathlib import Path

from PIL import Image, ImageDraw

TERRACOTTA = (200, 85, 61, 255)
CREAM = (255, 248, 240, 255)
SAFFRON = (242, 166, 90, 255)
S = 1024
out = Path(__file__).resolve().parent.parent / "app" / "assets" / "icon"
out.mkdir(parents=True, exist_ok=True)


def draw_bowl(d: ImageDraw.ImageDraw, scale: float, cx: float, cy: float) -> None:
    w = 560 * scale
    h = 300 * scale
    top = cy - 20 * scale
    # Bowl body: lower half of an ellipse.
    d.pieslice([cx - w / 2, top - h, cx + w / 2, top + h], 0, 180, fill=CREAM)
    # Rim.
    d.rounded_rectangle([cx - w / 2 - 20 * scale, top - 26 * scale, cx + w / 2 + 20 * scale, top + 10 * scale],
                        radius=18 * scale, fill=CREAM)
    # Food mound (saffron rice).
    d.pieslice([cx - w / 2 + 50 * scale, top - 150 * scale, cx + w / 2 - 50 * scale, top + 110 * scale],
               180, 360, fill=SAFFRON)
    # Steam: three smooth sine curves drawn as overlapping round dots (no jagged joints).
    import math
    r = 13 * scale
    for dx in (-130, 0, 130):
        x0 = cx + dx * scale
        for i in range(0, 241):
            t = i / 240
            y = top - 190 * scale - t * 210 * scale
            x = x0 + 26 * scale * math.sin(t * 2 * math.pi * 1.25)
            d.ellipse([x - r, y - r, x + r, y + r], fill=CREAM)


# Full icon (iOS / legacy Android): terracotta rounded background.
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rectangle([0, 0, S, S], fill=TERRACOTTA)  # full bleed: the OS applies its own mask
draw_bowl(d, 1.0, S / 2, S * 0.62)
img.convert("RGB").save(out / "icon.png")  # iOS icons must not have alpha

# Adaptive-icon foreground (Android): transparent, content inside the safe zone.
fg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
draw_bowl(ImageDraw.Draw(fg), 0.62, S / 2, S * 0.58)
fg.save(out / "icon_foreground.png")
print("wrote", out)
