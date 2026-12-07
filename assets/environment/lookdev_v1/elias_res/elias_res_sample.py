"""Re-pixelate a few Elias drawings from their high-res sources at a larger body height (sample only;
writes nothing into the repo). Same maths as build_all.py: frame px -> art px by 1 / (scale * K),
with K scaled by 88 / BH so the body comes out BH art px tall instead of 88."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SRC = Path(r'C:/Users/<user>/Desktop/echoes-of-continuance-main/assets/characters/elias_final/source')
OUT = Path(__file__).parent
sys.path.insert(0, str(SRC))
import pix_rows as PR  # noqa: E402

K88 = 1306 / 86
FINAL = json.load(open(SRC / 'scale_final_v3.json'))


def frames_of(run, state, idx):
    d = SRC / run / ('derived/run48' if state == 'run48' else f'frames/{state}')
    return [np.asarray(Image.open(d / f'frame-{i}.png').convert('RGBA')) for i in idx]


SAMPLES = {
    'idle': ([np.asarray(Image.open(SRC.parent / 'design' / 'identity' / 'S1_idle_cut.png').convert('RGBA'))], 0.99),
    'run': (frames_of('final_run', 'run48', [0, 12, 24]), FINAL['run']),
    'draw_slash': (frames_of('v4_draw', 'draw_slash', [2]), FINAL.get('draw_slash', 1.0)),
    'thrust3': (frames_of('run_attacks', 'thrust3', [2]), FINAL.get('thrust3', 1.0)),
}

for BH, ncol in ((88, 29), (120, 32), (132, 34)):
    K = K88 * 88 / BH
    downs = {s: [PR.down(f, 1 / (sc * K)) for f in fr] for s, (fr, sc) in SAMPLES.items()}
    stack = np.concatenate([np.clip(d[1], 0, 255)[d[0] > .5] for v in downs.values() for d in v])[None].astype(np.uint8)
    pal = Image.fromarray(stack).quantize(colors=ncol, method=Image.Quantize.MEDIANCUT)
    (OUT / f'bh{BH}').mkdir(exist_ok=True)
    for s, v in downs.items():
        for i, d in enumerate(v):
            p = PR.pixel(*d, pal)
            ys, xs = np.nonzero(p[..., 3])
            crop = p[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
            Image.fromarray(crop).save(OUT / f'bh{BH}' / f'{s}_{i}.png')
    idle = Image.open(OUT / f'bh{BH}' / 'idle_0.png')
    print(f'BH {BH}: idle {idle.size}, colours {ncol}')
