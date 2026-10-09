"""Eye calibration sheet: a run row's keys pixelated at candidate scales, standing next to the idle and the current run."""
import sys, numpy as np
from pathlib import Path
from PIL import Image, ImageDraw
HERE = Path(__file__).parent; sys.path.insert(0, str(HERE))
import pix_rows as PR
K = 1306 / 86
pal = Image.open(HERE / 'out/frames/idle_0.png').convert('RGB').quantize(colors=29)
run = Path(sys.argv[1]); cands = [float(x) for x in sys.argv[2].split(',')]; keys = [int(x) for x in sys.argv[3].split(',')]
idle = Image.open(HERE / 'out/frames/idle_0.png'); old = Image.open(HERE / 'out/frames/run16_0.png')
Z = 4; rows = []
for s in cands:
    ims = [idle, old]
    for k in keys:
        fr = np.asarray(Image.open(run / f'frame-{k}.png').convert('RGBA'))
        p = PR.pixel(*PR.down(fr, 1 / (s * K)), pal); im = Image.fromarray(p); ims.append(im.crop(im.getbbox()))
    rows.append((s, ims))
W = 1800; RH = 100 * Z
sheet = Image.new('RGB', (W, RH * len(rows)), (30, 40, 45)); d = ImageDraw.Draw(sheet)
for r, (s, ims) in enumerate(rows):
    y = (r + 1) * RH - 10; x = 90
    d.text((6, y - 40), f'{s:.3f}', fill=(230, 230, 230))
    top = y - idle.height * Z
    for gx in range(0, W, 6): d.point((gx, top), fill=(90, 130, 140))
    for i, im in enumerate(ims):
        big = im.resize((im.width * Z, im.height * Z), Image.NEAREST); sheet.paste(big, (x, y - big.height), big); x += big.width + (20 if i < 2 else 6)
    d.line([(0, y), (W, y)], fill=(80, 120, 130))
sheet.save(HERE / 'out' / 'cal_run_v6.png'); print(sheet.size)
