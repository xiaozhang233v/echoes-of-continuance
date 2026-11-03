"""Assemble the Bulwark's clips (design/gdd/enemies.md C2), Godot strips, manifest and preview GIFs, the way
../../hound/source/build_clips.py does for the patrol hound.

usage: python build_bulwark.py IDLE.png ROWS_DIR HOUND_GODOT GODOT_DIR PREVIEW_DIR
IDLE.png     the Bulwark idle at the current scale (../../hound_variants/source/out_cands/bulwark_1.png)
ROWS_DIR     processed rows (out_rows/walk_N.png, turn_N, attack_N, damage_N; ../../hound/source/process_rows.py)
HOUND_GODOT  the hound's godot folder: the explosion strip is shared (same battery overload)
Run with the sprite-gen venv python, after rebuild_variants.sh, with the same ELIAS_BH.

Timing is in ticks at 60 per second. Batch 1 of 2026-10-27: clip list, ticks and previews approved and locked by the lead
on 2026-10-27. Turn (87) matches the engine's turn_delay 0.35 s + turn_time 1.1 s; tell 34, bash 14 and
recover 46 match bulwark.gd.
"""
import json
import os
import shutil
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'hound', 'source'))
import enemy_scale as ES  # noqa: E402
import variant_clips as VC  # noqa: E402
from build_clips import GLOW_UP, OVERLOAD, load, recolour, sink  # noqa: E402

# clip -> frames (drawing, ticks, phase); events use clip-relative ticks
CLIPS = {
    'idle': dict(loop=True, frames=[('idle', 32, 'hold'), ('idle_sink', 32, 'hold')], events=[]),
    'walk': dict(loop=True, frames=[(f'walk_{i}', 8, 'move') for i in range(1, 7)],
                 events=[{'type': 'footstep', 'tick': 0}, {'type': 'footstep', 'tick': 24}],
                 note='shield always toward Elias'),
    'turn': dict(next='walk', frames=[('idle', 21, 'startup'), ('turn_1', 22, 'move'), ('turn_2', 22, 'move'), ('turn_3', 22, 'move')],
                 events=[{'type': 'weak_point', 'tick': 0, 'ticks': 87, 'part': 'rear_vent'}],
                 note='flip the node to the new facing when it ends; the rear vent can be hit all through it'),
    'tell': dict(next='bash', frames=[('shield_up', 22, 'startup'), ('shield_up_flare', 6, 'startup'), ('shield_up', 6, 'startup')],
                 events=[{'type': 'tell', 'tick': 0, 'ticks': 34}, {'type': 'flash_amber', 'tick': 22, 'ticks': 6}]),
    'bash': dict(next='recover', frames=[('bash_launch', 4, 'active'), ('bash_impact', 10, 'active')],
                 events=[{'type': 'hit', 'tick': 2, 'ticks': 12, 'on_hit': 'knockback'}]),
    'recover': dict(next='walk', frames=[('settle', 20, 'recovery'), ('idle', 26, 'recovery')], events=[],
                    note='still immune from the front'),
    'block': dict(next='walk', frames=[('block', 3, 'hold'), ('idle', 7, 'hold')],
                  events=[{'type': 'deflect', 'tick': 0, 'note': 'a strike or push from the front bounces off: Elias plays deflect'}]),
    'vent_hurt': dict(next='turn', frames=[('vent_hit', 4, 'recovery'), ('vent_stagger', 8, 'recovery')],
                      events=[{'type': 'flash_white', 'tick': 0, 'ticks': 4}]),
    'death': dict(frames=[('collapse', 6, 'recovery'), ('down', 6, 'recovery')] +
                  [fr for a, b in OVERLOAD for fr in (('down', a, 'hold'), ('down_overload', b, 'hold'))],
                  events=[{'type': 'death', 'tick': 0}, {'type': 'overload', 'tick': 12, 'ticks': 180},
                          {'type': 'explode', 'tick': 192, 'vfx': 'explode', 'damage_radius_art_px': None,
                           'note': 'radius and damage belong to the combat design (bulwark.gd explosion_radius)'},
                          {'type': 'despawn', 'tick': 192}]),
    'fall': dict(loop=True, frames=[('fall', 4, 'move'), ('fall_jolt', 4, 'move')], events=[],
                 note='dropping through the floor hatch; physics decides how long'),
}
GROUNDED = {'idle', 'idle_sink', 'turn_1', 'turn_2', 'turn_3', 'shield_up', 'shield_up_flare', 'bash_impact', 'settle', 'block',
            'vent_hit', 'vent_stagger', 'collapse', 'down', 'down_overload'}
SPARK = [(0xfd, 0xfb, 0xf7), (0xf0, 0xd2, 0x7b), (0xe6, 0xaf, 0x0e)]


def sparks_on_shield(a):
    """A strike glancing off the shield: a short fan of amber-white sparks at the front edge, inside the box."""
    out = a.copy()
    m = a[..., 3] > 0; ys, xs = np.nonzero(m)
    y0 = int(ys.min() + (ys.max() - ys.min()) * 0.4)
    x0 = int(xs[ys == y0].min()) if (ys == y0).any() else int(xs.min())
    for k, (dx, dy) in enumerate(((1, -1), (1, 0), (1, 1), (2, -1), (2, 1))):
        for t in range(ES.sci(3)):
            x, y = x0 + dx * (t + 1) // 2 + 1, y0 + dy * (t + 1)
            if 0 <= y < a.shape[0] and 0 <= x < a.shape[1]:
                out[y, x] = SPARK[min(t, 2)] + (255,)
    return out


if __name__ == '__main__':
    idle_p, rows_dir, hound_godot, godot_dir, prev_dir = sys.argv[1:6]
    d = {'idle': load(idle_p)}
    for i in range(1, 7):
        d[f'walk_{i}'] = load(os.path.join(rows_dir, f'walk_{i}.png'))
    for i in range(1, 4):
        d[f'turn_{i}'] = load(os.path.join(rows_dir, f'turn_{i}.png'))
    for i, n in enumerate(('shield_up', 'bash_launch', 'bash_impact', 'settle'), 1):
        d[n] = load(os.path.join(rows_dir, f'attack_{i}.png'))
    for i, n in enumerate(('vent_hit', 'vent_stagger', 'collapse', 'down', 'fall'), 1):
        d[n] = load(os.path.join(rows_dir, f'damage_{i}.png'))
    d['idle_sink'] = sink(d['idle'])
    d['shield_up_flare'] = recolour(d['shield_up'], GLOW_UP)
    d['down_overload'] = recolour(recolour(d['down'], GLOW_UP), GLOW_UP)
    d['block'] = sparks_on_shield(d['idle'])
    d['fall_jolt'] = d['fall']
    shift = {'block': ES.sci(2), 'fall_jolt': 1}            # pushed back by the strike / a 1 px shake while falling
    manifest, canvases, size, piv = VC.assemble(
        'bulwark', d, CLIPS, GROUNDED, godot_dir, prev_dir,
        head={'timing_status': {'locked_2026-10-27': list(CLIPS)}, 'immune_from_front': True, 'weak_point': 'rear_vent'},
        shift=shift)
    hm = json.load(open(os.path.join(hound_godot, 'manifest.json'), encoding='utf-8'))['vfx']['explode']
    shutil.copyfile(os.path.join(hound_godot, hm['strip']), os.path.join(godot_dir, 'vfx', 'vfx_bulwark_explode.png'))
    manifest['vfx'] = {'explode': dict(hm, strip='vfx/vfx_bulwark_explode.png', note='the hound\'s overload explosion, same art')}
    VC.write_manifest(godot_dir, manifest)
    VC.report(manifest)
