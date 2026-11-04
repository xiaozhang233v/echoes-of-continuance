"""final run (v13, lead, 2026-10-08): the v6 run, unchanged in look, with recursive in-betweens -> 48 drawings, one per 60 Hz
tick of the 48-tick cycle (the most the game can show at this run speed).
Level 1: a middle frame between every two neighbouring v6 drawings (16 -> 32). Level 2: each middle frame becomes a key,
and one more frame is made between it and the drawing on either side (thirds, 32 -> 48).
In-betweens come from sprite-gen's RIFE (optical flow, no redrawing) on the high-res drawings, pre-aligned on the
torso so RIFE sees the limbs move, then shifted back. Where RIFE cannot follow (the legs trade places, intervals 1->2
and 9->10) the frames drawn by gen_mid_final.py and scaled by fixscale_final.py are used (final_run/mids/mid_<i>.png,
third_<i>.png). The 16 v6 drawings are copied unchanged: frame 3i of run48 is v6 drawing i.
Writes final_run/derived/run48/frame-<n>.png (1000x800, same canvas as v6). Pixelation and placement: build_all.py and
register.py with ELIAS_SET=final.
Usage: SPRITE_GEN_RIFE=<rife-ncnn-vulkan.exe> python inbetween_final.py"""
import sys, numpy as np
from pathlib import Path
from PIL import Image
from sprite_gen_paths import SPRITE_GEN_ROOT
HERE = Path(__file__).parent; sys.path.insert(0, str(SPRITE_GEN_ROOT))
from sprite_gen.video.rife import Rife
SRC = HERE / 'v6_run' / 'derived' / 'run16'; MIDS = HERE / 'final_run' / 'mids'; OUT = HERE / 'final_run' / 'derived' / 'run48'
N = 16


def torso_x(a):
    al = a[..., 3] > 127; ys, xs = np.nonzero(al); top, h = ys.min(), ys.max() - ys.min()
    return float(np.nonzero(al[top + int(.15 * h):top + int(.5 * h)])[1].mean())


def shift(a, dx):
    b = np.zeros_like(a)
    if dx > 0: b[:, dx:] = a[:, :a.shape[1] - dx]
    elif dx < 0: b[:, :dx] = a[:, -dx:]
    else: b = a.copy()
    return b


def drawn(kind):
    return {int(p.stem.split('_')[1]): np.asarray(Image.open(p).convert('RGBA')) for p in MIDS.glob(f'{kind}_*.png')
            if len(p.stem.split('_')) == 2 and p.stem.split('_')[1].isdigit()}


if __name__ == '__main__':
    orig = [np.asarray(Image.open(SRC / f'frame-{i}.png').convert('RGBA')) for i in range(N)]
    dxs = [int(round(a.shape[1] / 2 - torso_x(a))) for a in orig]; keys = [shift(a, dx) for a, dx in zip(orig, dxs)]
    R = Rife(); I = lambda a, b, t: np.asarray(R(Image.fromarray(a), Image.fromarray(b), t).convert('RGBA'))
    back = lambda img, i, t: shift(img, -int(round(dxs[i] * (1 - t) + dxs[(i + 1) % N] * t)))
    mids, thirds = drawn('mid'), drawn('third'); OUT.mkdir(parents=True, exist_ok=True); seq = []
    for i in range(N):
        j = (i + 1) % N
        m = mids[i] if i in mids else I(keys[i], keys[j], 0.5)
        t1 = I(keys[i], m, 2 / 3)                                     # 1/3 of the interval: from the key and the new key
        t2 = thirds[i] if i in thirds else I(m, keys[j], 1 / 3)       # 2/3: from the new key and the next key
        seq += [orig[i], back(t1, i, 1 / 3), back(t2, i, 2 / 3)]
    for n, a in enumerate(seq): Image.fromarray(a).save(OUT / f'frame-{n}.png')
    print('run48:', len(seq), 'drawings; drawn middles', sorted(mids), 'drawn thirds', sorted(thirds), 'RIFE frames', R.made)
