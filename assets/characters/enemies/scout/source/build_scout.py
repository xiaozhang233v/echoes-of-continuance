"""Assemble the Scout hound's clips (design/gdd/enemies.md C2: fastest, a short bite tell, bites and backs off, throws a
smoke canister, shatters on any hit), its effect strips and previews, through ../../hound/source/variant_clips.py.

usage: python build_scout.py IDLE.png ROWS_DIR GODOT_DIR PREVIEW_DIR
Run with the sprite-gen venv python after rebuild_variants.sh, with the same ELIAS_BH (drawn for the Elias-120 scale).
Batch 2 of 2026-10-27: clip list, ticks and previews approved and locked by the lead on 2026-10-27.
"""
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'hound', 'source'))
import enemy_scale as ES  # noqa: E402
import variant_clips as VC  # noqa: E402
from build_clips import GLOW_UP, load, recolour, sink  # noqa: E402

STATUS = 'locked_2026-10-27'
CLIPS = {
    'idle': dict(loop=True, frames=[('idle', 32, 'hold'), ('idle_sink', 32, 'hold')], events=[]),
    'run': dict(loop=True, frames=[(f'run_{i}', 3, 'move') for i in range(1, 7)],
                events=[{'type': 'footstep', 'tick': 0, 'feet': 'hind'}, {'type': 'footstep', 'tick': 9, 'feet': 'front'}]),
    'bite_tell': dict(next='bite', frames=[('crouch', 10, 'startup'), ('crouch_flare', 4, 'startup'), ('crouch', 2, 'startup')],
                      events=[{'type': 'tell', 'tick': 0, 'ticks': 16}, {'type': 'flash_amber', 'tick': 10, 'ticks': 4}]),
    'bite': dict(next='retreat', frames=[('lunge', 3, 'active'), ('snap', 7, 'active')],
                 events=[{'type': 'hit', 'tick': 1, 'ticks': 6, 'note': 'a bite, no pin'}]),
    'retreat': dict(next='run', frames=[('hop_back', 8, 'move'), ('idle', 8, 'recovery')], events=[],
                    note='hops back away from Elias while still facing him'),
    'smoke_throw': dict(next='run', frames=[('crouch', 8, 'startup'), ('throw', 12, 'recovery')],
                        events=[{'type': 'spawn', 'tick': 8, 'projectile': 'canister', 'vfx_on_land': 'smoke'}]),
    'shatter': dict(frames=[('crack', 4, 'recovery')] + [(f'shard_{i}', 4, 'recovery') for i in range(1, 9)],
                    events=[{'type': 'death', 'tick': 0}, {'type': 'flash_white', 'tick': 0, 'ticks': 4},
                            {'type': 'despawn', 'tick': 36}],
                    note='any hit, a push included, shatters it'),
}
GROUNDED = {'idle', 'idle_sink', 'crouch', 'crouch_flare', 'snap', 'throw', 'crack'}
GREYS = [(0x28, 0x27, 0x26), (0x40, 0x3f, 0x3d), (0x5d, 0x5b, 0x55), (0x74, 0x73, 0x6c)]   # smoke: neutral, below Bone value
HAZARD = [(0x18, 0x16, 0x15), (0x30, 0x2f, 0x2e), (0xdc, 0x6a, 0x07)]


def shards(idle, n_frames=8, pad=(ES.sci(40), ES.sci(30)), seed=11):
    """The body broken into pieces flying apart (first the whole body, which the engine flashes white through the event):
    Voronoi cells of the idle, each thrown up and
    out from the middle, falling under gravity, landing and then winking out. Returns (crack, frames, (anchor x, ground row))."""
    ys, xs = np.nonzero(idle[..., 3] > 0); a = idle[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    h, w = a.shape[:2]; px, pt = pad
    W, H = w + 2 * px, h + pt + 2
    ax = VC.body_anchor(a, True) + px; ground = pt + h - 1
    crack = np.zeros((H, W, 4), np.uint8); crack[pt:pt + h, px:px + w] = a
    rng = np.random.default_rng(seed); k = 12
    seeds = np.stack([rng.uniform(0, h, k), rng.uniform(0, w, k)], 1)
    yy, xx = np.mgrid[:h, :w]; cell = np.argmin(((yy[..., None] - seeds[:, 0]) ** 2 + (xx[..., None] - seeds[:, 1]) ** 2), -1)
    cy, cx = h * 0.6, w * 0.5
    vel = [((seeds[i, 1] - cx) * 0.12 + rng.uniform(-1, 1), -rng.uniform(1.5, 3.5) - (h - seeds[i, 0]) * 0.03) for i in range(k)]
    gone = {i: 5 + int(rng.integers(0, 4)) for i in range(k)}            # frame at which a piece winks out
    sizes = [int(((cell == i) & (a[..., 3] > 0)).sum()) for i in range(k)]
    for i in np.argsort(sizes)[-3:]: gone[int(i)] = n_frames + 1           # the three biggest pieces stay on the floor
    frames = []
    for f in range(1, n_frames + 1):
        out = np.zeros((H, W, 4), np.uint8)
        for i in range(k):
            if f >= gone[i]: continue
            m = (cell == i) & (a[..., 3] > 0)
            if not m.any(): continue
            py_, px_ = np.nonzero(m)
            dx = vel[i][0] * f * ES.sc(1.0); dy = (vel[i][1] * f + 0.45 * f * f) * ES.sc(1.0)
            dy = min(dy, h - 1 - py_.max())                                 # rests on the floor
            ty, tx = py_ + pt + int(round(dy)), px_ + px + int(round(dx))
            ok = (ty >= 0) & (ty < H) & (tx >= 0) & (tx < W)
            out[ty[ok], tx[ok]] = a[py_[ok], px_[ok]]
        frames.append(out)
    return crack, frames, (ax, ground)


def smoke_frames(seed=5):
    """A wall of smoke: a density field of soft blobs and coarse noise, cut into three grey levels (an irregular cloud, not
    circles). It swells (4 frames), churns (2, looping while it lasts) and thins out (4)."""
    W, H = ES.sci(64), ES.sci(104); rng = np.random.default_rng(seed)
    blobs = [(rng.uniform(0.3, 0.7) * W, H - rng.uniform(0.08, 0.9) * H, rng.uniform(0.16, 0.3) * W) for _ in range(12)]
    cell = ES.sci(6)
    noise = [np.asarray(Image.fromarray((rng.random((H // cell + 2, W // cell + 2)) * 255).astype(np.uint8))
                        .resize((W, H), Image.BICUBIC), np.float64) / 255 for _ in range(3)]   # smooth, not blocky
    yy, xx = np.mgrid[:H, :W]; out = []

    def density(scale, n):
        dens = np.zeros((H, W))
        for x, y, r in blobs:
            y2 = H - 1 - (H - 1 - y) * scale
            dens += np.exp(-((xx - x) ** 2 + (yy - y2) ** 2) / (2 * (r * (0.6 + 0.4 * scale)) ** 2))
        return dens * (0.7 + 0.6 * n)
    full = density(1.0, noise[0]).max()
    for f, (scale, cut) in enumerate([(0.4, 0.3), (0.65, 0.26), (0.85, 0.24), (1.0, 0.22), (1.0, 0.22), (1.0, 0.22),
                                      (1.0, 0.3), (1.0, 0.4), (1.0, 0.5), (1.0, 0.62)]):
        dens = density(scale, noise[f % 3 if 4 <= f <= 5 else 0]) / full
        im = np.zeros((H, W, 4), np.uint8)
        for c, t in zip(GREYS[1:], (cut, cut + 0.25, cut + 0.5)):
            im[dens > t] = c + (255,)
        rim = (dens > cut * 0.8) & (dens <= cut) & ((xx + yy) % 2 == 0)        # a dithered, ragged edge
        im[rim] = GREYS[0] + (255,)
        out.append(im)
    return out, (W // 2, H - 1)


def canister_frames():
    """The thrown canister, tumbling: a small hazard-striped cylinder, two frames."""
    w, h = ES.sci(9), ES.sci(6); out = []
    for f in range(2):
        im = np.zeros((h + 2, w + 2, 4), np.uint8)
        im[1:h + 1, 1:w + 1] = HAZARD[1] + (255,)
        for x in range(1, w + 1):
            if (x + f * 2) % 4 < 2: im[1:h + 1, x] = HAZARD[2] + (255,)
        im[0, 1:w + 1] = im[h + 1, 1:w + 1] = HAZARD[0] + (255,); im[1:h + 1, 0] = im[1:h + 1, w + 1] = HAZARD[0] + (255,)
        out.append(im)                                                        # stripes shifted: it reads as spinning
    return out, (w // 2 + 1, h // 2 + 1)


if __name__ == '__main__':
    idle_p, rows_dir, godot_dir, prev_dir = sys.argv[1:5]
    d = {'idle': load(idle_p)}
    for i in range(1, 7):
        d[f'run_{i}'] = load(os.path.join(rows_dir, f'run_{i}.png'))
    for i, n in enumerate(('crouch', 'lunge', 'snap', 'hop_back', 'throw'), 1):
        d[n] = load(os.path.join(rows_dir, f'actions_{i}.png'))
    d['idle_sink'] = sink(d['idle'])
    d['crouch_flare'] = recolour(d['crouch'], GLOW_UP)
    crack, pieces, fix = shards(d['idle'])
    d['crack'] = crack; fixed = {'crack': fix}
    for i, p in enumerate(pieces, 1):
        d[f'shard_{i}'] = p; fixed[f'shard_{i}'] = fix
    manifest, canvases, size, piv = VC.assemble(
        'scout', d, CLIPS, GROUNDED, godot_dir, prev_dir,
        head={'timing_status': {STATUS: list(CLIPS)}, 'fragile': 'any hit or push shatters it'},
        place={'hop_back': (0, -ES.sci(8))}, fixed=fixed)
    smoke, spiv = smoke_frames(); can, cpiv = canister_frames()
    manifest['vfx'] = {
        'smoke': VC.write_vfx(godot_dir, 'scout', 'smoke', smoke, spiv, [6, 6, 6, 6, 12, 12, 6, 6, 6, 6], loop=False,
                              loop_frames=[4, 5], note='a wall that blocks sight: frames 4-5 loop while it lasts (the engine sets '
                                                       'how long), then 6-9 thin it out; amber tells still show through'),
    }
    manifest['projectiles'] = {'canister': VC.write_vfx(godot_dir, 'scout', 'canister', can, cpiv, [4, 4], loop=True,
                                                        note='thrown in an arc; on landing spawn the smoke vfx at its point')}
    VC.write_manifest(godot_dir, manifest)
    VC.report(manifest)
