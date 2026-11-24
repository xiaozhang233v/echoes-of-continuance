"""Assemble the Gun hound's clips (design/gdd/enemies.md C2: ranged only, keeps its distance, plants as its tell, fires
a visible volley, and its reload gap is the weak window), its shell sprite and previews, through
../../hound/source/variant_clips.py.

usage: python build_gun.py IDLE.png ROWS_DIR GODOT_DIR PREVIEW_DIR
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
CLIPS = {
    'idle': dict(loop=True, frames=[('idle', 32, 'hold'), ('idle_sink', 32, 'hold')], events=[]),
    'walk': dict(loop=True, frames=[(f'walk_{i}', 6, 'move') for i in range(1, 7)],
                 events=[{'type': 'footstep', 'tick': 0}, {'type': 'footstep', 'tick': 18}]),
    'walk_back': dict(loop=True, frames=[(f'walk_{i}', 6, 'move') for i in range(6, 0, -1)],
                      events=[{'type': 'footstep', 'tick': 0}, {'type': 'footstep', 'tick': 18}],
                      note='backing off to firing range while still facing Elias (the walk played in reverse)'),
    'plant': dict(next='volley', frames=[('plant', 8, 'startup'), ('plant_flare', 6, 'startup'), ('plant', 10, 'startup')],
                  events=[{'type': 'tell', 'tick': 0, 'ticks': 24}, {'type': 'flash_amber', 'tick': 8, 'ticks': 6}]),
    'volley': dict(next='reload', frames=[fr for _ in range(3) for fr in (('recoil', 3, 'active'), ('plant', 5, 'active'))],
                   events=[]),                                   # fire events added with the muzzle point below
    'reload': dict(next='idle', frames=[('reload_1', 12, 'recovery'), ('reload_2', 14, 'recovery'), ('reload_3', 14, 'recovery')],
                   events=[{'type': 'weak_point', 'tick': 4, 'ticks': 36, 'part': 'reload_gap',
                            'note': 'no hurt, no knockback inside it: the 3-hit combo lands in full, like the patrol hound\'s whiff'}]),
    'hurt': dict(next='idle', frames=[('hurt_1', 4, 'recovery'), ('hurt_2', 8, 'recovery')],
                 events=[{'type': 'flash_white', 'tick': 0, 'ticks': 4}, {'type': 'knockback', 'tick': 0}]),
    'death': dict(frames=[('collapse', 6, 'recovery'), ('down', 54, 'hold')],
                  events=[{'type': 'death', 'tick': 0}, {'type': 'despawn', 'tick': 60}]),
}
GROUNDED = {'idle', 'idle_sink', 'plant', 'plant_flare', 'recoil', 'reload_1', 'reload_2', 'reload_3', 'hurt_1', 'hurt_2',
            'collapse', 'down'}
SHELL = [(0x18, 0x16, 0x15), (0x30, 0x2f, 0x2e), (0x4b, 0x4a, 0x47), (0xdc, 0x6a, 0x07), (0xf0, 0xd2, 0x7b)]


def shell_frames():
    """A solid slug flying left: dark body with a hot amber tail that flickers (2 frames)."""
    L, T = ES.sci(7), ES.sci(4); w, h = L + T + 2, ES.sci(3) + 2; out = []
    for f in range(2):
        im = np.zeros((h, w, 4), np.uint8)
        im[1:h - 1, 1:L + 1] = SHELL[2] + (255,); im[1, 2:L] = SHELL[1] + (255,)
        im[0, 1:L + 1] = im[h - 1, 1:L + 1] = SHELL[0] + (255,); im[1:h - 1, 0] = SHELL[0] + (255,)
        for x in range(L + 1, L + 1 + T - f):
            im[h // 2, x] = (SHELL[4] if x < L + 3 else SHELL[3]) + (255,)
        out.append(im)
    return out, (0, h // 2)


def muzzle(canvas, pivot):
    """The barrel's mouth on the planted pose: the front-most pixel of the turret band, relative to the pivot."""
    a = canvas[..., 3] > 0; rows = np.nonzero(a.any(1))[0]; top, bot = rows.min(), rows.max()
    band = a[top:top + int((bot - top) * 0.35) + 1]; ys, xs = np.nonzero(band)
    j = np.argmin(xs)
    return [int(xs[j]) - pivot[0], int(ys[j] + top) - pivot[1]]


if __name__ == '__main__':
    idle_p, rows_dir, godot_dir, prev_dir = sys.argv[1:5]
    d = {'idle': load(idle_p)}
    for i in range(1, 7):
        d[f'walk_{i}'] = load(os.path.join(rows_dir, f'walk_{i}.png'))
    for i, n in enumerate(('plant', 'recoil', 'reload_1', 'reload_2', 'reload_3'), 1):
        d[n] = load(os.path.join(rows_dir, f'attack_{i}.png'))
    for i, n in enumerate(('hurt_1', 'hurt_2', 'collapse', 'down'), 1):
        d[n] = load(os.path.join(rows_dir, f'damage_{i}.png'))
    d['idle_sink'] = sink(d['idle'])
    d['plant_flare'] = recolour(d['plant'], GLOW_UP)
    manifest, canvases, size, piv = VC.assemble(
        'gun', d, CLIPS, GROUNDED, godot_dir, prev_dir,
        head={'timing_status': {STATUS: list(CLIPS)}, 'ranged_only': True, 'weak_point': 'reload_gap'})
    point = muzzle(canvases['plant'], piv)
    manifest['clips']['volley']['events'] = [{'type': 'fire', 'tick': t, 'projectile': 'shell', 'point': point} for t in (0, 8, 16)]
    shell, spiv = shell_frames()
    manifest['projectiles'] = {'shell': VC.write_vfx(godot_dir, 'gun', 'shell', shell, spiv, [3, 3], loop=True,
                                                     note='flies straight; walls stop it, i-frames pass through; speed and damage belong to the combat design')}
    VC.write_manifest(godot_dir, manifest)
    VC.report(manifest)
