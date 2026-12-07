"""Build wrap-safe shaft masonry from the current environment kit, at 1:1 pixels.

The crop excludes the kit's ceiling lamp, side columns and floor plinth.
Only a narrow perimeter is blended to match opposite edges. The interior
retains the original grain and asymmetric cracks without mirrored motifs.
"""
from pathlib import Path
from PIL import Image

GAME = Path(__file__).resolve().parents[1] / "game"
DEST = GAME / "assets/environment/visual_v2"
CROP = (52, 52, 184, 208)


def join_edges(image, axis, margin=16):
    source = image.copy()
    span = image.width if axis == 0 else image.height
    across = image.height if axis == 0 else image.width
    for i in range(margin):
        t = i / (margin - 1)
        mix = 0.5 * (1 - t * t * (3 - 2 * t))
        for j in range(across):
            a = (i, j) if axis == 0 else (j, i)
            b = (span - 1 - i, j) if axis == 0 else (j, span - 1 - i)
            first, last = source.getpixel(a), source.getpixel(b)
            image.putpixel(a, tuple(round(x * (1 - mix) + y * mix) for x, y in zip(first, last)))
            image.putpixel(b, tuple(round(y * (1 - mix) + x * mix) for x, y in zip(first, last)))


def build():
    for era, prefix in [("present", "pre"), ("memory", "mem")]:
        source = GAME / f"assets/environment/kit_v1/{era}/env_outerlab_{prefix}_wall_bay_plain_a.png"
        tile = Image.open(source).convert("RGBA").crop(CROP)
        join_edges(tile, 0)
        join_edges(tile, 1)
        w, h = tile.size
        assert tile.crop((0, 0, 1, h)).tobytes() == tile.crop((w - 1, 0, w, h)).tobytes()
        assert tile.crop((0, 0, w, 1)).tobytes() == tile.crop((0, h - 1, w, h)).tobytes()
        destination = DEST / f"shaft_core_{era}.png"
        tile.save(destination)
        print(destination)


if __name__ == "__main__":
    build()
