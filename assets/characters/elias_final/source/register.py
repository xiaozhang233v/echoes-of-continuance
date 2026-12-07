"""Body registration for locomotion drawings: torso-centred horizontally, smooth periodic bob vertically.

Feet-anchored frames make a run lurch (the foot centroid swings ~30 art px per step) and pin flight frames
to the floor. Here every drawing is placed by its torso centroid, and a run cycle's drawings are lifted
onto the smallest smooth periodic curve that never pushes a foot below the floor.
"""
import json, os, sys, numpy as np
from pathlib import Path
from PIL import Image
HERE = Path(__file__).parent; SET = os.environ.get('ELIAS_SET', 'v6'); sys.path.insert(0, str(HERE))
import pix_rows as PR                                   # ELIAS_BH: art-px offsets below scale with the body (PR.sc)
F = HERE / (('out' if SET == 'v6' else f'out_{SET}') + PR.SUFFIX) / 'frames'

def torso(key):
    a = np.asarray(Image.open(F / f'{key}.png'))[..., 3] > 0; h = a.shape[0]
    band = a[int(h * 0.15):int(h * 0.5)]; ys, xs = np.nonzero(band)
    return float(xs.mean()), float(h - (ys.mean() + int(h * 0.15)))   # x in sprite, height above the feet line

def smooth_envelope(c, iters=200):
    C = c.copy()
    for _ in range(iters):
        s = (np.roll(C, 1) + 2 * C + np.roll(C, -1)) / 4
        C = np.maximum(c, s)
    return C

def face_x(key):
    a = np.asarray(Image.open(F / f'{key}.png').convert('RGBA')).astype(int); al = a[..., 3] > 0; ys, xs = np.nonzero(al)
    top, h = ys.min(), ys.max() - ys.min(); r, g, b = a[..., 0], a[..., 1], a[..., 2]
    sk = al & (r > 150) & (r - b > 40) & (g > 90) & (r > g); sk[top + int(0.28 * h):] = False
    return float(np.nonzero(sk)[1].mean())

def rear_foot(key):
    a = np.asarray(Image.open(F / f'{key}.png'))[..., 3] > 0
    ys, xs = np.nonzero(a[-PR.sci(3):]); return float(xs.min()) + PR.sc(3.0)   # the heel of the rear (left) boot

TORSO = ('run16_', 'run_start_', 'run_stop_', 'turn_', 'jump_0', 'jump_1', 'jump_2', 'jump_3', 'double_jump_',
         'air_slash_', 'plunge_0', 'plunge_1', 'slide_', 'hurt_', 'death_', 'run24_', 'run48_', 'shot_hit_', 'shocked_')
_IDX = HERE / 'tweens_v7' / 'index.json'
if SET in ('v7', 'v8', 'v9', 'v10') and _IDX.exists():                      # cross-row in-betweens declare their own anchor
    TORSO = TORSO + tuple(f'{n}_' for n, e in json.load(open(_IDX)).items() if e['anchor'] == 'torso')

def lift_cycle(out, cyc, flights):
    """Stance drawings stay on the floor; flight drawings ride a ballistic arc of the torso between the toe-off and the next contact."""
    n = {'run16': 16, 'run24': 24, 'run48': 48}[cyc]
    keys16 = [f'{cyc}_{i}' for i in range(n)]
    c = np.array([torso(k)[1] for k in keys16]); lift = np.zeros(n)
    for a, b in flights:
        h0, h1 = c[a % n], c[b % n]; top = max(h0, h1) + PR.sc(1.0)
        for i in range(a + 1, b):
            u = (i - a) / (b - a)
            arc = (1 - u) * h0 + u * h1 + 4 * u * (1 - u) * (top - (h0 + h1) / 2)
            lift[i % n] = max(0.0, arc - c[i % n])
    for k, l in zip(keys16, lift): out[k]['lift'] = round(float(l), 1)
    if cyc == 'run24':                                  # horizontal steadying: the face drifts back and forth with the drawn
        fx = np.array([face_x(k) - out[k]['ax'] for k in keys16])   # lean; shift each drawing by 60% of its face's offset from a smooth
        t = np.arange(n) * 2 * np.pi / n                             # periodic path, so head and torso share the remaining error
        M = np.stack([np.ones(n), np.cos(t), np.sin(t), np.cos(2 * t), np.sin(2 * t)], 1)
        c, *_ = np.linalg.lstsq(M, fx, rcond=None); r = fx - M @ c
        for k, v in zip(keys16, r): out[k]['ax'] = round(out[k]['ax'] + float(np.clip(0.6 * v, -1.5, 1.5)), 1)
    if cyc == 'run24' and SET in ('v8', 'v9', 'v10'):                 # whole pixels: rounding at draw time would add its own 1-px wobble
        for k in keys16: out[k]['ax'] = float(round(out[k]['ax'])); out[k]['lift'] = float(round(out[k]['lift']))


def tween_anchors(doff):
    """final_tweens/scripts/moves13_build.anchor(): an in-between is placed like the drawing it leaves (transitions.json
    'a'), by the torso shifted by doff (the idle's torso-heel offset, 8.3 at 88) or by the rear heel. At 88 this gives
    final_tweens/anchors.json exactly."""
    tr = json.load(open(HERE / 'final_tweens' / 'transitions.json')); out = {}
    for nm, keys in json.load(open(HERE / 'final_tweens' / 'made.json')).items():
        for k in keys:
            al = np.asarray(Image.open(F / f'{k}.png'))[..., 3] > 0; h = al.shape[0]
            if tr[nm]['a'].startswith(TORSO):
                ax = float(np.nonzero(al[int(h * .15):int(h * .5)])[1].mean()) - doff
            else:
                ax = float(np.nonzero(al[-PR.sci(3):])[1].min()) + PR.sc(3.0)
            out[k] = {'ax': round(ax, 1), 'lift': 0.0}
    return out


if __name__ == '__main__':
    if '--move-only' in sys.argv:
        # final_move/pixel is already sole-aligned at y=158. Its fixed canvas
        # and pivot are consumed directly by export_godot.py --clips.
        print('move frames: keeping approved canvas alignment; no anchors recalculated')
        sys.exit(0)
    if '--combo-only' in sys.argv or '--deflect-only' in sys.argv:
        prefix = 'deflect_' if '--deflect-only' in sys.argv else 'combo_'
        out = json.load(open(F / 'anchors.json'))
        out.update({p.stem: {'ax': round(rear_foot(p.stem), 1), 'lift': 0.0}
                    for p in F.glob(prefix + '*.png')})
        json.dump(out, open(F / 'anchors.json', 'w'), indent=1)
        print(prefix + ' rear-heel anchors:', sum(k.startswith(prefix) for k in out))
        sys.exit(0)
    meta = json.load(open(F / 'meta.json'))['frames']
    keys = [f'{s}_{i}' for s, fr in meta.items() for i in range(len(fr))]
    keys += [p.stem for p in F.glob('idle_b*.png')] + [p.stem for p in F.glob('armed_b*.png')]
    keys += [p.stem for p in F.glob('combo_*.png')]  # grounded, using rear_foot like the original attacks
    keys += [p.stem for p in F.glob('deflect_*.png')]
    # grounded drawings stand on the rear heel; airborne / travelling ones are placed by the torso, shifted so the
    # torso sits where the idle's torso sits over its rear heel (no jump when one kind hands over to the other)
    D = torso('idle_0')[0] - rear_foot('idle_0')
    out = {}
    for k in keys:
        if k.startswith('pinned_'):                      # lying on his back: the body's centre, like a torso
            a = np.asarray(Image.open(F / f'{k}.png'))[..., 3] > 0
            out[k] = {'ax': round(float(np.nonzero(a)[1].mean()) - D, 1), 'lift': 0.0}
        elif k.startswith(TORSO):
            out[k] = {'ax': round(torso(k)[0] - D, 1), 'lift': 0.0}
        else:
            out[k] = {'ax': round(rear_foot(k), 1), 'lift': 0.0}
    for cyc, flights in (('run16', ((4, 8), (12, 16))), ('run24', ((6, 12), (18, 24))), ('run48', ((12, 24), (36, 48)))):
        if f'{cyc}_0' not in out: continue
        lift_cycle(out, cyc, flights)
    out['_D'] = round(float(D), 2)
    if SET == 'final' and PR.SC == 1:                    # in-between drawings carry their own anchors
        out.update(json.load(open(HERE / 'final_tweens' / 'anchors.json')))
    elif SET == 'final':                                 # ... at another height they are measured again on the drawings
        out.update(tween_anchors(round(float(D), 1)))    # build_all made, by the rule that made final_tweens/anchors.json
    json.dump(out, open(F / 'anchors.json', 'w'), indent=1)
    print('anchors', len(out), 'idle torso-heel offset', round(D, 1), 'run lift', [out[f'run16_{i}']['lift'] for i in range(16)] if 'run16_0' in out else '',
          'run24 lift', [out[f'run24_{i}']['lift'] for i in range(24)] if 'run24_0' in out else '')
