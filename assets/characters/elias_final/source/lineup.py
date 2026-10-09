"""Size lineup: every row's pixel frames on one ground line next to the idle, same zoom, with the old -> new scale."""
import json, sys
from pathlib import Path
from PIL import Image, ImageDraw
HERE = Path(__file__).parent; F = HERE / 'out' / 'frames'
meta = json.load(open(F / 'meta.json'))
old = json.load(open(HERE / 'scale_final.json')); new = {k: {'scale': v} for k, v in json.load(open(HERE / 'scale_final_v3.json')).items()}
order = ['run_start', 'run16', 'run_stop', 'turn', 'crouch', 'slide', 'jump', 'double_jump', 'heavy_land',
         'push', 'pulse', 'hurt', 'death', 'interact', 'draw_slash', 'slash2a', 'slash2b', 'thrust3', 'air_slash', 'plunge', 'stow']
Z = 3; ROW_H = 104 * Z; W = 1980
idle = Image.open(F / 'idle_0.png'); armed = Image.open(F / 'armed_0.png')
rows = []
for s in order:
    ims = [Image.open(F / f'{s}_{i}.png') for i in range(len(meta['frames'][s]))]
    ref = armed if s in ('slash2a', 'slash2b', 'thrust3', 'air_slash', 'plunge', 'stow') else idle
    rows.append((s, [ref] + ims))
sheet = Image.new('RGB', (W, ROW_H * len(rows)), (30, 40, 45)); d = ImageDraw.Draw(sheet)
for r, (s, ims) in enumerate(rows):
    y = (r + 1) * ROW_H - 14; x = 120
    o = old.get(s); n = new[s]['scale']
    d.text((6, y - 60), s, fill=(225, 225, 225))
    if o: d.text((6, y - 44), f'{o:.3f} -> {n:.3f}', fill=(150, 200, 210)); d.text((6, y - 30), f'size x{o / n:.2f}', fill=(240, 190, 120))
    top = y - idle.height * Z
    for gx in range(0, W, 6): d.point((gx, top), fill=(80, 110, 120))
    for i, im in enumerate(ims):
        big = im.resize((im.width * Z, im.height * Z), Image.NEAREST)
        if x + big.width > W: break
        sheet.paste(big, (x, y - big.height), big); x += big.width + (24 if i == 0 else 8)
    d.line([(0, y), (W, y)], fill=(80, 120, 130))
sheet.save(HERE / 'out' / 'size_lineup.png'); print(sheet.size)
