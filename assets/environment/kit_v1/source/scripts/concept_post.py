"""Fit Memory concept frames onto the Present capture and build review boards.

usage: python scripts/concept_post.py NAME [NAME ...]     (run from kit_v1/source)
       python scripts/concept_post.py --board OUT.png NAME [NAME ...]

NAME is a concept/raw/<NAME>.png whose first `_` field after `mem_` is the room
(mem_r2_a -> r2). For each one:
  1. find the scale and offset that line its edges up with the Present capture
     (concept/refs/<room>_present.png), and report the residual;
  2. resample it to the 1280x720 canvas, so one art px = one canvas px like Elias;
  3. cut it to a limited palette with no dithering (pixel art, no soft gradients);
  4. paste the real Elias idle sprite where he stands in the capture, and show
     the frame at the engine's x1.5;
  5. write concept/out/<NAME>.png (1920x1080), <NAME>_canvas.png (1280x720) and
     <NAME>_strips.png, alternating 160 px strips of Present and concept.
--board writes one review board with a row per NAME: Present | concept | strips.
--grid OUT.png r2,r6,r8 a,b,c writes rooms x (Present + looks) side by side.
--style-board OUT.png writes the 3x look reference the Memory twins are generated against.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

REFS = Path('concept/refs')
RAW = Path('concept/raw')
OUT = Path('concept/out')
ELIAS_BOX = (690, 660, 912, 912)   # display-space box that holds Elias in every capture
ELIAS_SHEET = Path('../../../../game/assets/characters/elias/sprites/char_elias_idle.png')
ELIAS_FRAME = (228, 135)
COLOURS = 72
FONT = 'C:/Windows/Fonts/msyh.ttc'


def luma(img):
    a = np.asarray(img.convert('RGB')).astype(np.float32)
    return 0.2126 * a[..., 0] + 0.7152 * a[..., 1] + 0.0722 * a[..., 2]


def edges(img, size):
    """Normalised gradient magnitude of img resized to size, for alignment."""
    small = img.convert('RGB').resize(size, Image.Resampling.BOX)
    y = luma(small)
    g = np.hypot(np.diff(y, axis=1)[:-1], np.diff(y, axis=0)[:, :-1])
    g = (g - g.mean()) / (g.std() + 1e-6)
    return g


def align(concept, present):
    """Return (sx, sy, dx, dy, score): concept scaled by sx, sy then shifted dx, dy
    (display px) best matches present's edges. Coarse search at quarter size."""
    q = 4
    W, H = present.size
    ref = edges(present, (W // q, H // q))
    best = None
    for sx in np.arange(0.96, 1.041, 0.01):
        for sy in np.arange(0.96, 1.041, 0.01):
            w, h = round(W * sx / q), round(H * sy / q)
            g = edges(concept, (w, h))
            for dy in range(-10, 11):
                for dx in range(-10, 11):
                    # overlap of the shifted concept edges with the reference grid
                    x0, y0 = max(0, dx), max(0, dy)
                    x1 = min(ref.shape[1], dx + g.shape[1])
                    y1 = min(ref.shape[0], dy + g.shape[0])
                    if x1 - x0 < ref.shape[1] * 0.8 or y1 - y0 < ref.shape[0] * 0.8:
                        continue
                    a = ref[y0:y1, x0:x1]
                    b = g[y0 - dy:y1 - dy, x0 - dx:x1 - dx]
                    s = float((a * b).mean())
                    if best is None or s > best[4]:
                        best = (sx, sy, dx * q, dy * q, s)
    return best


def place(concept, present, fit):
    """Concept resampled onto the present frame's grid using fit."""
    sx, sy, dx, dy, _ = fit
    W, H = present.size
    scaled = concept.convert('RGB').resize((round(W * sx), round(H * sy)), Image.Resampling.LANCZOS)
    out = present.convert('RGB').copy()   # uncovered border keeps the Present void
    out.paste(scaled, (dx, dy))
    return out


def elias_sprite(room):
    """(frame RGBA, x, y): the idle frame and canvas position that best match the
    Elias in the Present capture, so the real sprite can be put back on top.
    The match fits a gain per colour channel, so a layer tint does not mislead it."""
    sheet = Image.open(ELIAS_SHEET).convert('RGBA')
    cap = np.asarray(Image.open(REFS / f'{room}_present_canvas.png').convert('RGB')).astype(np.float32)
    x0, y0, x1, y1 = (v // 3 * 2 for v in ELIAS_BOX)   # display box -> canvas
    best = None
    for i in range(sheet.width // ELIAS_FRAME[0]):
        frame = sheet.crop((i * ELIAS_FRAME[0], 0, (i + 1) * ELIAS_FRAME[0], ELIAS_FRAME[1]))
        f = np.asarray(frame).astype(np.float32)
        m = f[..., 3] > 128
        ys, xs = np.nonzero(m)
        bx, by = xs.min(), ys.min()
        t, m = f[by:ys.max() + 1, bx:xs.max() + 1, :3], m[by:ys.max() + 1, bx:xs.max() + 1]
        th, tw = m.shape
        tm = t[m]
        for y in range(y0, y1 - th + 1):
            for x in range(x0, x1 - tw + 1):
                c = cap[y:y + th, x:x + tw][m]
                # per-channel gain first: the engine tints each layer (CanvasModulate)
                k = (c * tm).sum(axis=0) / ((tm * tm).sum(axis=0) + 1e-6)
                s = float(((c - tm * k) ** 2).mean())
                if best is None or s < best[0]:
                    best = (s, frame, x - bx, y - by)
    return best[1], best[2], best[3]


def pixelate(display):
    """Display (1920x1080) -> canvas (1280x720) with a limited palette."""
    canvas = display.resize((1280, 720), Image.Resampling.BOX)
    return canvas.quantize(COLOURS, method=Image.Quantize.MEDIANCUT,
                           dither=Image.Dither.NONE).convert('RGB')


def strips(a, b, width=160):
    out = a.copy()
    for x in range(width, a.width, 2 * width):
        out.paste(b.crop((x, 0, x + width, b.height)), (x, 0))
    d = ImageDraw.Draw(out)
    for x in range(width, a.width, width):
        d.line([(x, 0), (x, a.height)], fill=(230, 60, 60), width=1)
    return out


def process(name):
    room = name.split('_')[1]
    present = Image.open(REFS / f'{room}_present.png').convert('RGB')
    concept = Image.open(RAW / f'{name}.png').convert('RGB')
    fit = align(concept, present)
    placed = place(concept, present, fit)
    canvas = pixelate(placed)
    frame, ex, ey = elias_sprite(room)
    canvas.paste(frame, (ex, ey), frame)
    display = canvas.resize((1920, 1080), Image.Resampling.NEAREST)
    OUT.mkdir(parents=True, exist_ok=True)
    canvas.save(OUT / f'{name}_canvas.png')
    display.save(OUT / f'{name}.png')
    strips(present, display).save(OUT / f'{name}_strips.png')
    print(f'{name}: raw {concept.size} fit sx={fit[0]:.2f} sy={fit[1]:.2f} '
          f'dx={fit[2]} dy={fit[3]} edge-corr={fit[4]:.3f}')
    return present, display


def board(out, names, labels=None):
    """One row per concept: Present | concept | strips, each at half size."""
    pw, ph, gap, head = 960, 540, 12, 44
    font = ImageFont.truetype(FONT, 26)
    rows = []
    for name in names:
        room = name.split('_')[1]
        present = Image.open(REFS / f'{room}_present.png').convert('RGB')
        concept = Image.open(OUT / f'{name}.png').convert('RGB')
        rows.append((name, present, concept, strips(present, concept)))
    W = 3 * pw + 4 * gap
    H = len(rows) * (ph + head + gap) + gap
    img = Image.new('RGB', (W, H), (16, 16, 18))
    d = ImageDraw.Draw(img)
    for i, (name, present, concept, strip) in enumerate(rows):
        y = gap + i * (ph + head + gap)
        label = (labels or {}).get(name, name)
        titles = ('Present (engine capture)', f'Memory concept {label}', 'Alignment check: alternating Present / concept strips')
        for j, (t, im) in enumerate(zip(titles, (present, concept, strip))):
            x = gap + j * (pw + gap)
            d.text((x, y + 4), t, font=font, fill=(225, 225, 225))
            img.paste(im.resize((pw, ph), Image.Resampling.BOX), (x, y + head))
    img.save(out)
    print('board', out, img.size)


LOOKS = {
    'a': 'A Steel-blue realism',
    'b': 'B working laboratory (neutral gray and off-white)',
    'c': 'C Before closing (warm white indoors, cool light outside)',
}
ROOM_NAMES = {'r2': 'R2 Research Corridor', 'r6': 'R6 Maintenance Passage', 'r8': 'R8 Observation Deck'}
CROP = (0, 100, 1920, 1020)   # drop the empty void above the ceiling and below the floor


def grid(out, rooms, looks):
    """Rows are rooms, columns are the Present capture then each look, half size."""
    pw, ph, gap, head = 960, (CROP[3] - CROP[1]) // 2, 12, 44
    font = ImageFont.truetype(FONT, 26)
    cols = 1 + len(looks)
    img = Image.new('RGB', (cols * pw + (cols + 1) * gap, len(rooms) * (ph + head + gap) + gap), (16, 16, 18))
    d = ImageDraw.Draw(img)
    for i, room in enumerate(rooms):
        y = gap + i * (ph + head + gap)
        panels = [(f'{ROOM_NAMES[room]} · Present (engine capture)', REFS / f'{room}_present.png')]
        panels += [(f'{ROOM_NAMES[room]} · Memory {LOOKS[k]}', OUT / f'mem_{room}_{k}.png') for k in looks]
        for j, (title, path) in enumerate(panels):
            x = gap + j * (pw + gap)
            d.text((x, y + 4), title, font=font, fill=(225, 225, 225))
            im = Image.open(path).convert('RGB').crop(CROP)
            img.paste(im.resize((pw, ph), Image.Resampling.BOX), (x, y + head))
    img.save(out)
    print('grid', out, img.size)


# Crops of the approved concept frames (lead picked look B 2026-10-27) that the Memory twins are
# generated against: canvas boxes of concept/out/<name>_canvas.png, shown 3x on grey like the twin boards.
STYLE_CROPS = [('mem_r2_b', (300, 110, 760, 640)), ('mem_r6_b', (300, 140, 700, 640))]


def style_board(out, gap=60, pad=30):
    """Write the look reference for twin generation; an existing board is a frozen input and is kept."""
    if Path(out).exists():
        print(f'{out}: exists, kept')
        return
    ims = [Image.open(OUT / f'{n}_canvas.png').convert('RGB').crop(box) for n, box in STYLE_CROPS]
    ims = [im.resize((im.width * 3, im.height * 3), Image.Resampling.NEAREST) for im in ims]
    img = Image.new('RGB', (2 * pad + sum(i.width for i in ims) + gap * (len(ims) - 1),
                            2 * pad + max(i.height for i in ims)), (128, 128, 128))
    x = pad
    for im in ims:
        img.paste(im, (x, img.height - pad - im.height))
        x += im.width + gap
    img.save(out)
    print('style board', out, img.size)


def main(argv):
    if argv and argv[0] == '--style-board':
        style_board(argv[1])
        return
    if argv and argv[0] == '--board':
        out, names = argv[1], argv[2:]
        board(out, names, {f'mem_{r}_{k}': v for r in ROOM_NAMES for k, v in LOOKS.items()})
        return
    if argv and argv[0] == '--grid':
        out, rooms, looks = argv[1], argv[2].split(','), argv[3].split(',')
        grid(out, rooms, looks)
        return
    for name in argv:
        process(name)


if __name__ == '__main__':
    main(sys.argv[1:])
