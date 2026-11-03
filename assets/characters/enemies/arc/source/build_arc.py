"""Assemble the Arc hound's clips (design/gdd/enemies.md C2: coils brighten as the tell, then it discharges a ring that
hurts and paralyses; no weak point; its death leaves a 5 s arc field), its effect strips and previews, through
../../hound/source/variant_clips.py. Electricity is white and amber only, never blue.

usage: python build_arc.py IDLE.png ROWS_DIR GODOT_DIR PREVIEW_DIR
Run with the sprite-gen venv python after rebuild_variants.sh, with the same ELIAS_BH (drawn for the Elias-120 scale).
Batch 2 of 2026-10-27: clip list, ticks and previews approved and locked by the lead on 2026-10-27.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'hound', 'source'))
import enemy_scale as ES  # noqa: E402
import variant_clips as VC  # noqa: E402
from build_clips import GLOW_UP, load, recolour, sink  # noqa: E402

STATUS = 'locked_2026-10-27'
RING = ES.sci(56)                                    # discharge radius, art px (the hit's reach)
CLIPS = {
    'idle': dict(loop=True, frames=[('idle', 32, 'hold'), ('idle_sink', 32, 'hold')], events=[]),
    'run': dict(loop=True, frames=[(f'run_{i}', 4, 'move') for i in range(1, 7)],
                events=[{'type': 'footstep', 'tick': 0, 'feet': 'hind'}, {'type': 'footstep', 'tick': 12, 'feet': 'front'}]),
    'charge': dict(next='discharge', frames=[('charge', 10, 'startup'), ('charge_up1', 10, 'startup'), ('charge_up2', 10, 'startup')],
                   events=[{'type': 'tell', 'tick': 0, 'ticks': 30}, {'type': 'flash_amber', 'tick': 20, 'ticks': 10}]),
    'discharge': dict(next='recover', frames=[('discharge', 18, 'active')],
                      events=[{'type': 'vfx', 'tick': 0, 'vfx': 'discharge_ring'},
                              {'type': 'hit', 'tick': 2, 'ticks': 10, 'shape': 'circle', 'radius_art_px': RING, 'on_hit': 'paralyse'}]),
    'recover': dict(next='idle', frames=[('charge', 12, 'recovery')], events=[]),
    'hurt': dict(next='idle', frames=[('hurt_1', 4, 'recovery'), ('hurt_2', 8, 'recovery')],
                 events=[{'type': 'flash_white', 'tick': 0, 'ticks': 4}, {'type': 'knockback', 'tick': 0}]),
    'death': dict(frames=[('collapse', 6, 'recovery'), ('down', 66, 'hold')],
                  events=[{'type': 'death', 'tick': 0},
                          {'type': 'vfx', 'tick': 12, 'vfx': 'arc_field', 'lifetime_ticks': 300,
                           'note': '5 s field on the floor: hurts and paralyses Elias and other enemies; i-frames apply'},
                          {'type': 'despawn', 'tick': 72}]),
}
GROUNDED = {'idle', 'idle_sink', 'charge', 'charge_up1', 'charge_up2', 'discharge', 'hurt_1', 'hurt_2', 'collapse', 'down'}
ARC = [(0xfd, 0xfb, 0xf7), (0xf0, 0xd2, 0x7b), (0xe6, 0xaf, 0x0e), (0xdc, 0x6a, 0x07)]   # white-hot to amber


def bolt(img, x0, y0, x1, y1, rng, jag, core=True):
    """A jagged 1 px bolt between two points: white-hot middle, amber ends."""
    n = int(max(abs(x1 - x0), abs(y1 - y0), 1))
    for k in range(n + 1):
        u = k / n
        x = int(round(x0 + (x1 - x0) * u + (rng.integers(-jag, jag + 1) if 0 < k < n else 0)))
        y = int(round(y0 + (y1 - y0) * u + (rng.integers(-jag, jag + 1) if 0 < k < n else 0)))
        if 0 <= y < img.shape[0] and 0 <= x < img.shape[1]:
            img[y, x] = (ARC[0] if core and 0.25 < u < 0.75 else ARC[1 if core else 2]) + (255,)


def ring_frames(seed=3):
    """The discharge: a jagged ring of arcs racing out to the hit radius and breaking up (6 frames, 3 ticks each)."""
    R = RING + 3; W, H = 2 * R + 3, int(2 * R * 0.62) + 3; c = (W // 2, H // 2); rng = np.random.default_rng(seed); out = []
    for f in range(6):
        im = np.zeros((H, W, 4), np.uint8); r = RING * (0.3 + 0.7 * f / 5)
        pts = []
        for t in np.linspace(0, 2 * np.pi, 22, endpoint=False):
            rr = r + rng.uniform(-2, 2) * ES.SC
            pts.append((c[0] + np.cos(t) * rr, c[1] + np.sin(t) * rr * 0.6))
        for j in range(len(pts)):
            if f >= 4 and j % (6 - f + 1) == 0: continue                     # breaking up at the end
            (xa, ya), (xb, yb) = pts[j], pts[(j + 1) % len(pts)]
            bolt(im, xa, ya, xb, yb, rng, 1, core=f < 4)
        out.append(im)
    return out, c


def field_frames(seed=9):
    """The 5 s arc field: small arcs hopping along the floor between sparking contacts (4 frames, 4 ticks each, looping)."""
    W, H = ES.sci(80), ES.sci(18); rng = np.random.default_rng(seed); out = []
    for f in range(4):
        im = np.zeros((H, W, 4), np.uint8)
        xs = sorted(rng.uniform(2, W - 3, 5))
        for xa, xb in zip(xs, xs[1:]):
            bolt(im, xa, H - 2, (xa + xb) / 2, H - 2 - rng.uniform(4, H - 4), rng, 1)
            bolt(im, (xa + xb) / 2, H - 2 - rng.uniform(4, H - 4), xb, H - 2, rng, 1, core=False)
        for x in xs: im[H - 1, int(x)] = ARC[2] + (255,)
        out.append(im)
    return out, (W // 2, H - 1)


if __name__ == '__main__':
    idle_p, rows_dir, godot_dir, prev_dir = sys.argv[1:5]
    d = {'idle': load(idle_p)}
    for i in range(1, 7):
        d[f'run_{i}'] = load(os.path.join(rows_dir, f'run_{i}.png'))
    for i, n in enumerate(('charge', 'discharge', 'hurt_1', 'hurt_2', 'collapse', 'down'), 1):
        d[n] = load(os.path.join(rows_dir, f'actions_{i}.png'))
    d['idle_sink'] = sink(d['idle'])
    d['charge_up1'] = recolour(d['charge'], GLOW_UP)
    d['charge_up2'] = recolour(d['charge_up1'], GLOW_UP)
    manifest, canvases, size, piv = VC.assemble(
        'arc', d, CLIPS, GROUNDED, godot_dir, prev_dir,
        head={'timing_status': {STATUS: list(CLIPS)}, 'weak_point': None, 'note': 'no weak point; finish it from range'})
    ring, rpiv = ring_frames(); field, fpiv = field_frames()
    body_mid = int(round(np.nonzero(canvases['discharge'][..., 3].any(1))[0].mean())) - piv[1]
    manifest['vfx'] = {
        'discharge_ring': VC.write_vfx(godot_dir, 'arc', 'discharge_ring', ring, rpiv, [3] * 6, loop=False,
                                       offset_from_pivot=[0, body_mid], note=f'ring centre on the body; reaches {RING} art px'),
        'arc_field': VC.write_vfx(godot_dir, 'arc', 'arc_field', field, fpiv, [4] * 4, loop=True,
                                  note='lies on the floor at the pivot; loops for lifetime_ticks of the death clip\'s event'),
    }
    VC.write_manifest(godot_dir, manifest)
    VC.report(manifest)
