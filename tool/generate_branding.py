"""Regenerate Mushaf concept B raster assets for older launchers and web PWA.

Requires Pillow. Native Android and Flutter main logos use the matching vector
resources committed in source control; this script does not overwrite them.
"""
from pathlib import Path
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[1]
size = 1024
scale = size / 108


def pt(x, y):
    return round(x * scale), round(y * scale)


def cubic(a, b, c, d, steps=28):
    return [
        (
            (1 - t) ** 3 * a[0] + 3 * (1 - t) ** 2 * t * b[0]
            + 3 * (1 - t) * t ** 2 * c[0] + t ** 3 * d[0],
            (1 - t) ** 3 * a[1] + 3 * (1 - t) ** 2 * t * b[1]
            + 3 * (1 - t) * t ** 2 * c[1] + t ** 3 * d[1],
        )
        for t in (i / steps for i in range(1, steps + 1))
    ]


def polygon(segments, color):
    points = []
    for kind, coords in segments:
        if kind == "M":
            points = [coords]
        elif kind == "L":
            points.append(coords)
        else:
            points.extend(cubic(points[-1], *coords))
    draw.polygon([pt(x, y) for x, y in points], fill=color)


background = Image.new("RGBA", (size, size), (0, 0, 0, 0))
background_pixels = background.load()
for y in range(size):
    t = y / size
    for x in range(size):
        # Gentle emerald variation, inspired by the approved concept B board.
        u = (x / size + t) * .5
        background_pixels[x, y] = (
            int(9 * (1 - u)),
            int(120 * (1 - u) + 60 * u),
            int(92 * (1 - u) + 45 * u),
            255,
        )
mask = Image.new("L", (size, size))
ImageDraw.Draw(mask).rounded_rectangle(
    (0, 0, size - 1, size - 1), radius=round(24 * scale), fill=255
)
background.putalpha(mask)
draw = ImageDraw.Draw(background)

polygon([
    ("M", (28, 40)),
    ("C", ((37, 35), (43, 38), (54, 53))),
    ("C", ((65, 38), (71, 35), (80, 40))),
    *[("L", x) for x in [
        (76, 44), (76, 65), (70, 65), (70, 48), (54, 67),
        (38, 48), (38, 65), (32, 65), (32, 44),
    ]],
], "#F8F0DE")

polygon([("M", (54, 19))] + [("L", p) for p in [
    (56.5, 26.5), (64, 29), (56.5, 31.5), (54, 39),
    (51.5, 31.5), (44, 29), (51.5, 26.5),
]], "#F2C65D")

polygon([
    ("M", (26, 68)),
    ("C", ((37, 63), (46, 67), (54, 75))),
    ("C", ((62, 67), (71, 63), (82, 68))),
    ("L", (85, 74)),
    ("C", ((72, 70), (64, 74), (54, 82))),
    ("C", ((44, 74), (36, 70), (23, 74))),
], "#D9A52E")

polygon([
    ("M", (29, 66)),
    ("C", ((41, 64), (48, 69), (54, 75))),
    ("C", ((60, 69), (67, 64), (79, 66))),
    ("L", (82, 69)),
    ("C", ((69, 67), (62, 72), (54, 78))),
    ("C", ((46, 72), (39, 67), (26, 69))),
], "#F6D778")
draw.line([pt(x, y) for x, y in [
    (24, 78), (38, 74), (54, 85), (70, 74), (84, 78),
]], fill="#E7B647", width=round(2.2 * scale), joint="curve")

(root / "assets/branding").mkdir(parents=True, exist_ok=True)
background.save(root / "assets/branding/logo.png")
for density, pixel_size in [
    ("mdpi", 48), ("hdpi", 72), ("xhdpi", 96),
    ("xxhdpi", 144), ("xxxhdpi", 192),
]:
    background.resize((pixel_size, pixel_size), Image.Resampling.LANCZOS).save(
        root / f"android/app/src/main/res/mipmap-{density}/ic_launcher.png"
    )
for icon in (root / "web/icons").glob("*.png"):
    pixel_size = 192 if "192" in icon.name else 512
    background.resize((pixel_size, pixel_size), Image.Resampling.LANCZOS).save(icon)
background.resize((32, 32), Image.Resampling.LANCZOS).save(
    root / "web/favicon.png"
)
print("Mushaf concept B raster assets generated.")
