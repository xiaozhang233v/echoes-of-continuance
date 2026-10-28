"""Assemble the hound clips: key poses + in-betweens + small procedural variants, timing, Godot strips,
manifest and preview GIFs.

usage: python build_clips.py KEYS_DIR TWEENS_DIR GODOT_DIR PREVIEW_DIR [ROWS_DIR FX_DIR [EXTRA_DIR]]
KEYS_DIR   colour-fixed key poses (out_fixed/enemy_hound_<pose>.png)
TWEENS_DIR processed in-betweens (out_tweens/tw_<name>.png)
ROWS_DIR   processed row frames (out_rows/run_N.png, hurt_N.png, death_N.png)
FX_DIR     processed explosion frames (out_fx/explode_N.png)
EXTRA_DIR  processed 2026-10-27 rows (out_rows_extra/prowl_N.png, pin_N.png): prowl, pin, dormant, wake,
           stagger and shocked, timing locked by the lead on 2026-10-27 (only drawn for the 120 px Elias scale)

Timing is in ticks at 60 per second, the same clock as Elias's manifest. The attack set (idle, windup,
pounce, whiff, recover) and run, hurt and death were all locked by the lead on 2026-10-15.
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

import enemy_scale as ES   # ELIAS_BH: art-px lengths below are at the 2026-10-15 scale (Elias 88) and scale with it

OUTLINE = (0x18, 0x16, 0x15)
GLOW_UP = {(0xe6, 0xaf, 0x0e): (0xf0, 0xd2, 0x7b), (0xf0, 0xd2, 0x7b): (0xfd, 0xfb, 0xf7),
           (0xdc, 0x6a, 0x07): (0xe6, 0xaf, 0x0e), (0xb0, 0x46, 0x03): (0xdc, 0x6a, 0x07)}
GLOW_DOWN = {(0xfd, 0xfb, 0xf7): (0xe6, 0xaf, 0x0e), (0xf0, 0xd2, 0x7b): (0xdc, 0x6a, 0x07),
             (0xe6, 0xaf, 0x0e): (0xb0, 0x46, 0x03), (0xdc, 0x6a, 0x07): (0x8a, 0x54, 0x18)}

# clip -> frames (drawing, ticks, phase); events use clip-relative ticks
CLIPS = {
    'idle': dict(loop=True, frames=[('idle', 32, 'hold'), ('idle_sink', 32, 'hold')], events=[]),
    'windup': dict(next='pounce', frames=[('tw_idle_windup', 4, 'startup'), ('windup', 14, 'startup'),
                                         ('windup_flare', 6, 'startup'), ('windup', 4, 'startup')],
                   events=[{'type': 'tell', 'tick': 0, 'ticks': 28},
                           {'type': 'flash_amber', 'tick': 18, 'ticks': 6}]),
    'pounce': dict(hold_last=True, frames=[('tw_launch', 3, 'active'), ('pounce', 1, 'active')],
                   events=[{'type': 'leave_ground', 'tick': 3},
                           {'type': 'hit', 'tick': 3, 'until': 'landed', 'on_hit': 'pin'}]),
    'whiff': dict(next='recover', frames=[('tw_touchdown', 4, 'recovery')] +
                  [('whiff', 6, 'recovery'), ('whiff_sputter', 6, 'recovery')] * 3,
                  events=[{'type': 'land_impact', 'tick': 0},
                          {'type': 'weak_point', 'tick': 4, 'ticks': 36, 'part': 'flank_battery'}]),
    'recover': dict(next='idle', frames=[('tw_rise1', 6, 'recovery'), ('tw_rise2', 6, 'recovery')], events=[]),
}
LOCKED = ['idle', 'windup', 'pounce', 'whiff', 'recover', 'run', 'hurt', 'death']
# overload flicker while it lies on the ground: 180 ticks (3 s), speeding up toward the blast
OVERLOAD = [(24, 6), (20, 6), (16, 6), (12, 6), (10, 6), (8, 6), (6, 6), (5, 5), (4, 4), (4, 4), (3, 3), (3, 3), (2, 2)]
assert sum(a + b for a, b in OVERLOAD) == 180
ROW_CLIPS = {
    'run': dict(loop=True, frames=[(f'run_{i}', 4, 'move') for i in range(1, 7)],
                events=[{'type': 'footstep', 'tick': 0, 'feet': 'hind'},
                        {'type': 'footstep', 'tick': 12, 'feet': 'front'}]),
    'hurt': dict(next='idle', frames=[('hurt_1', 4, 'recovery'), ('hurt_2', 8, 'recovery')],
                 events=[{'type': 'flash_white', 'tick': 0, 'ticks': 4}, {'type': 'knockback', 'tick': 0}]),
    'death': dict(frames=[('death_1', 6, 'recovery'), ('death_2', 6, 'recovery')] +
                  [fr for a, b in OVERLOAD for fr in (('death_3', a, 'hold'), ('death_overload', b, 'hold'))],
                  events=[{'type': 'death', 'tick': 0},
                          {'type': 'overload', 'tick': 12, 'ticks': 180},
                          {'type': 'explode', 'tick': 192, 'vfx': 'explode', 'damage_radius_art_px': None,
                           'note': 'radius and damage belong to the combat design and are not set yet'},
                          {'type': 'despawn', 'tick': 192}]),
}
# 2026-10-27 batch 1 (clip list, ticks and previews approved by the lead): the hound's side of the interactions
EXTRA_CLIPS = {
    'prowl': dict(loop=True, frames=[(f'prowl_{i}', 6, 'move') for i in range(1, 7)],
                  events=[{'type': 'footstep', 'tick': 0, 'feet': 'hind'}, {'type': 'footstep', 'tick': 18, 'feet': 'front'}]),
    'pin': dict(loop=True, frames=[('pin_press', 36, 'hold'), ('pin_bite', 12, 'active'), ('pin_press', 12, 'hold')],
                events=[{'type': 'pin_bite', 'tick': 36, 'note': 'the engine deals pin damage once a second; this is the bite to sync it to'}],
                elias_offset_art_px=[37, 0],
                note='plays over Elias\'s pinned clip: hound pivot 37 art px in front of his pivot (Elias facing right, hound left)'),
    'stagger': dict(next='idle', frames=[('hurt_1', 6, 'recovery'), ('hurt_2', 12, 'recovery')], events=[]),
    'dormant': dict(loop=True, frames=[('dormant', 60, 'hold')], events=[]),
    'wake': dict(next='idle', frames=[('dormant', 8, 'hold'), ('dormant_lit', 8, 'startup'), ('tw_rise1', 10, 'recovery'),
                                      ('tw_rise2', 10, 'recovery')],
                 events=[{'type': 'flash_amber', 'tick': 8, 'ticks': 8}]),
    'shocked': dict(next='recover', frames=[(f'shock_{i % 6 + 1}', 3, 'recovery') for i in range(30)],
                    events=[{'type': 'weak_point', 'tick': 0, 'ticks': 90, 'part': 'flank_battery'}]),
}
WAKE = {(0x5e, 0x3a, 0x12): (0xdc, 0x6a, 0x07), (0x8a, 0x54, 0x18): (0xe6, 0xaf, 0x0e)}   # dimmed visor steps back to lit
VERT_FROM = {'run_3': ('run_2', 'run_4')}
GROUNDED = {'idle', 'idle_sink', 'tw_idle_windup', 'windup', 'windup_flare', 'whiff', 'whiff_sputter',
            'tw_rise1', 'tw_rise2', 'hurt_2', 'death_1',
            'pin_press', 'pin_bite', 'dormant', 'dormant_lit'} | {f'shock_{i}' for i in range(1, 7)}


def load(path):
    return np.array(Image.open(path).convert('RGBA'))


def recolour(a, table, mask=None):
    out = a.copy()
    for old, new in table.items():
        hit = np.all(a[..., :3] == old, axis=-1) & (a[..., 3] > 0)
        if mask is not None:
            hit &= mask
        out[hit, :3] = new
    return out


def sink(a, rows=ES.sci(1), cut_frac=0.55):
    """Body sinks `rows` px onto the legs: everything above the belly line moves down."""
    ys = np.nonzero(a[..., 3] > 0)[0]
    top, bot = ys.min(), ys.max()
    cut = int(top + (bot - top) * cut_frac)
    out = a.copy()
    out[top:cut + rows] = 0
    out[top + rows:cut + rows] = a[top:cut]
    legs = a[cut + rows:]
    keep = out[cut + rows:]
    keep[keep[..., 3] == 0] = legs[keep[..., 3] == 0]
    return out


def left_glow_component(a):
    glow = np.zeros(a.shape[:2], bool)
    for c in list(GLOW_UP) + [(0xfd, 0xfb, 0xf7)]:
        glow |= np.all(a[..., :3] == c, axis=-1) & (a[..., 3] > 0)
    if not glow.any():
        return glow
    xs = np.nonzero(glow)[1]
    return glow & (np.arange(a.shape[1])[None, :] < xs.min() + ES.sci(8))


def shock(a, seed, jolt):
    """The whiff pose with amber-white electric arcs crawling over the body (no blue: amber is the only glow), drawn
    inside its own box. Arcs are 1 px jagged paths between two body pixels, a white-hot core with amber ends."""
    rng = np.random.default_rng(seed)
    out = a.copy()
    ys, xs = np.nonzero(a[..., 3] > 0)
    for _ in range(3):
        i, j = rng.integers(len(xs), size=2)
        (x0, y0), (x1, y1) = (xs[i], ys[i]), (xs[j], ys[j])
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for k in range(n + 1):
            x = int(round(x0 + (x1 - x0) * k / n)); y = int(round(y0 + (y1 - y0) * k / n + rng.integers(-2, 3)))
            if 0 <= y < a.shape[0] and 0 <= x < a.shape[1]:
                core = 0.2 < k / n < 0.8
                out[y, x] = (0xfd, 0xfb, 0xf7, 255) if core else (0xf0, 0xd2, 0x7b, 255)
    return out


def body_anchor(a, name):
    """x anchor: centroid of the lowest 20% of rows for grounded poses (the paws stay put),
    torso centroid (upper 55% of rows) for airborne ones."""
    m = a[..., 3] >= 128
    ys, xs = np.nonzero(m)
    top, bot = ys.min(), ys.max()
    if name in GROUNDED:
        sel = ys >= bot - (bot - top) * 0.2
    else:
        sel = ys <= top + (bot - top) * 0.55
    return float(xs[sel].mean()), int(bot)


if __name__ == '__main__':
    keys_dir, tw_dir, godot_dir, prev_dir = sys.argv[1:5]
    d = {n: load(os.path.join(keys_dir, f'enemy_hound_{n}.png')) for n in ('idle', 'windup', 'pounce', 'whiff')}
    for n in ('idle_windup', 'launch', 'touchdown', 'rise1', 'rise2'):
        d['tw_' + n] = load(os.path.join(tw_dir, f'tw_{n}.png'))
    d['idle_sink'] = sink(d['idle'])
    d['windup_flare'] = recolour(d['windup'], GLOW_UP)
    head = left_glow_component(d['whiff'])
    d['whiff_sputter'] = recolour(d['whiff'], GLOW_UP, ~head)     # battery sparks flare, visor stays dark
    clips = dict(CLIPS)
    fx = []
    if len(sys.argv) > 6:
        rows_dir, fx_dir = sys.argv[5:7]
        for n in [f'run_{i}' for i in range(1, 7)] + ['hurt_1', 'hurt_2', 'death_1', 'death_2', 'death_3']:
            d[n] = load(os.path.join(rows_dir, f'{n}.png'))
        # the overload frame is the lying pose with its glow pushed up two steps, so it cannot shift
        d['death_overload'] = recolour(recolour(d['death_3'], GLOW_UP), GLOW_UP)
        clips.update(ROW_CLIPS)
        i = 1
        while os.path.exists(os.path.join(fx_dir, f'explode_{i}.png')):
            fx.append(load(os.path.join(fx_dir, f'explode_{i}.png')))
            i += 1
    jolt = {}
    if len(sys.argv) > 7:
        extra_dir = sys.argv[7]
        for i in range(1, 7):
            d[f'prowl_{i}'] = load(os.path.join(extra_dir, f'prowl_{i}.png'))
        for i, n in enumerate(('pin_press', 'pin_bite', 'dormant'), 1):
            d[n] = load(os.path.join(extra_dir, f'pin_{i}.png'))
        d['dormant_lit'] = recolour(recolour(d['dormant'], WAKE), GLOW_UP)
        for i in range(6):                          # electrified water: the battery-exposed pose, arcs, a 1 px jolt
            d[f'shock_{i + 1}'] = shock(d['whiff_sputter' if i % 2 else 'whiff'], 27 + i, i % 2)
            jolt[f'shock_{i + 1}'] = i % 2
        clips.update(EXTRA_CLIPS)
    # crop, anchor, shared canvas
    crops, anchors = {}, {}
    for n, a in d.items():
        ys, xs = np.nonzero(a[..., 3] > 0)
        c = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        crops[n] = c
        anchors[n] = body_anchor(c, n)[0] - jolt.get(n, 0)
    left = max(anchors[n] for n in crops)
    right = max(crops[n].shape[1] - anchors[n] for n in crops)
    H = max(c.shape[0] for c in crops.values()) + 3
    px, py = 4 + int(np.ceil(left)), H - 1
    W = px + int(np.ceil(right)) + 4
    def torso_y(c):
        ys = np.nonzero(c[..., 3] >= 128)[0]
        top, bot = ys.min(), ys.max()
        return float(ys[ys <= top + (bot - top) * 0.55].mean())

    canvases, tops = {}, {}
    for n, c in crops.items():
        tops[n] = py - c.shape[0]
    # airborne cycle frames are not dropped onto the ground: their torso sits 1 px above the
    # mean torso height of the grounded frames either side of them
    for n, (a, b) in VERT_FROM.items():
        if n in crops:
            want = (tops[a] + torso_y(crops[a]) + tops[b] + torso_y(crops[b])) / 2 - ES.sci(1)
            tops[n] = int(round(want - torso_y(crops[n])))
    for n, c in crops.items():
        cv = np.zeros((H, W, 4), np.uint8)
        x0 = int(round(px - anchors[n]))
        y0 = tops[n]
        cv[y0:y0 + c.shape[0], x0:x0 + c.shape[1]] = c
        canvases[n] = cv
    os.makedirs(os.path.join(godot_dir, 'sprites'), exist_ok=True)
    os.makedirs(prev_dir, exist_ok=True)
    manifest = {
        'schema': 'echoes-enemy-sprites/2',
        'enemy': 'hound',
        'tick_rate': 60,
        'art_height_px': int(crops['idle'].shape[0]),
        'display_scale': 2,
        'texture_filter': 'nearest',
        'facing': 'left (mirror for right)',
        'frame_size': [W, H],
        'pivot': [px, py],
        'timing_status': {'locked_2026-10-15': [c for c in LOCKED if c in clips],
                          **({'locked_2026-10-27': [c for c in EXTRA_CLIPS if c in clips]} if 'prowl' in clips else {})},
        'clips': {},
        'source': 'assets/characters/enemies/hound/source (see readme_zh_cn.md)',
    }
    if ES.SC != 1:
        manifest = ES.for_world_canvas(manifest)
    colours = set()
    for clip, spec in clips.items():
        strip = np.concatenate([canvases[f] for f, _, _ in spec['frames']], axis=1)
        rel = f'sprites/enemy_hound_{clip}.png'
        Image.fromarray(strip, 'RGBA').save(os.path.join(godot_dir, rel))
        colours |= {tuple(c) for c in strip[strip[..., 3] > 0][:, :3].tolist()}
        entry = {
            'strip': rel,
            'frames': [{'drawing': f, 'ticks': t, 'phase': p} for f, t, p in spec['frames']],
            'ticks': sum(t for _, t, _ in spec['frames']),
            'loop': spec.get('loop', False),
            'events': spec['events'],
        }
        if 'next' in spec:
            entry['next'] = spec['next']
        if spec.get('hold_last'):
            entry['hold_last'] = True
        for k in ('note', 'elias_offset_art_px'):
            if k in spec:
                entry[k] = spec[k]
        manifest['clips'][clip] = entry
    manifest['palette_colours'] = len(colours)
    fx_canvases = []
    if fx:
        crops_fx = []
        for a in fx:
            ys, xs = np.nonzero(a[..., 3] > 0)
            crops_fx.append(a[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
        FW = max(c.shape[1] for c in crops_fx) + 4
        FH = max(c.shape[0] for c in crops_fx) + 3
        fpx, fpy = FW // 2, FH - 1
        for c in crops_fx:
            cv = np.zeros((FH, FW, 4), np.uint8)
            x0 = fpx - c.shape[1] // 2
            cv[fpy - c.shape[0]:fpy, x0:x0 + c.shape[1]] = c
            fx_canvases.append(cv)
        rel = 'vfx/vfx_hound_explode.png'
        os.makedirs(os.path.join(godot_dir, 'vfx'), exist_ok=True)
        Image.fromarray(np.concatenate(fx_canvases, axis=1), 'RGBA').save(os.path.join(godot_dir, rel))
        manifest['vfx'] = {'explode': {'strip': rel, 'frame_size': [FW, FH], 'pivot': [fpx, fpy],
                                       'frame_ticks': [4] * len(fx_canvases), 'loop': False,
                                       'spawn': 'at the hound pivot when the death clip fires its explode event'}}
    with open(os.path.join(godot_dir, 'manifest.json'), 'w', encoding='utf-8', newline='\n') as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False)
        f.write('\n')

    # ---- previews: each clip as a GIF, and the whole attack in a Present-ish strip at x3
    K = 3

    def frame_img(n, bg=(52, 44, 38)):
        im = Image.new('RGBA', (W, H + 4), bg + (255,))
        ImageDraw.Draw(im).line((0, py + 1, W, py + 1), fill=(138, 122, 102, 255))
        im.alpha_composite(Image.fromarray(canvases[n], 'RGBA'), (0, 0))
        return im.resize((im.width * K, im.height * K), Image.NEAREST).convert('P', palette=Image.ADAPTIVE)

    for clip, spec in clips.items():
        fr = [frame_img(f) for f, _, _ in spec['frames']]
        dur = [max(20, round(t / 60 * 1000)) for _, t, _ in spec['frames']]
        if spec.get('hold_last'):
            dur[-1] = 400
        fr[0].save(os.path.join(prev_dir, f'hound_{clip}.gif'), save_all=True, append_images=fr[1:],
                   duration=dur, loop=0, disposal=2)
    # full attack: idle -> windup -> pounce (simulated 26-tick arc, 300 art px/s) -> whiff -> recover
    seq = []
    for f, t, _ in CLIPS['idle']['frames']:
        seq.append((f, t, 0, 0))
    for f, t, _ in CLIPS['windup']['frames']:
        seq.append((f, t, 0, 0))
    seq.append(('tw_launch', 3, 0, 0))
    air, speed = 26, ES.sc(300) / 60
    for i in range(1, air + 1, 2):
        x = -speed * i
        y = -4 * ES.sc(22) * (i / air) * (1 - i / air)
        seq.append(('pounce', 2, x, y))
    land_x = -speed * air
    for f, t, _ in CLIPS['whiff']['frames'] + CLIPS['recover']['frames']:
        seq.append((f, t, land_x, 0))
    SW = W + int(speed * air) + 40
    frames, durs = [], []
    for f, t, x, y in seq:
        im = Image.new('RGBA', (SW, H + 30), (52, 44, 38, 255))
        g = H + 24
        ImageDraw.Draw(im).rectangle((0, g, SW, H + 30), fill=(47, 40, 34, 255))
        ImageDraw.Draw(im).line((0, g, SW, g), fill=(138, 122, 102, 255))
        im.alpha_composite(Image.fromarray(canvases[f], 'RGBA'), (int(SW - W - 20 + x), int(g - py + y)))
        frames.append(im.resize((im.width * K, im.height * K), Image.NEAREST).convert('P', palette=Image.ADAPTIVE))
        durs.append(max(20, round(t / 60 * 1000)))
    frames[0].save(os.path.join(prev_dir, 'hound_attack_sequence.gif'), save_all=True, append_images=frames[1:],
                   duration=durs, loop=0, disposal=2)
    # contact sheet of every drawing
    names = ['idle', 'idle_sink', 'tw_idle_windup', 'windup', 'windup_flare', 'tw_launch', 'pounce',
             'tw_touchdown', 'whiff', 'whiff_sputter', 'tw_rise1', 'tw_rise2']
    names += [n for n in [f'run_{i}' for i in range(1, 7)] + ['hurt_1', 'hurt_2', 'death_1', 'death_2',
                                                           'death_3', 'death_overload'] if n in canvases]
    if fx_canvases:
        # death clip followed by the explosion, the effect centred on the hound pivot
        dframes, ddur = [], []
        for f, t, _ in clips['death']['frames']:
            dframes.append(frame_img(f))
            ddur.append(max(20, round(t / 60 * 1000)))
        EW, EH = max(W, FW), max(H + 4, FH + 4)
        for cv in fx_canvases:
            im = Image.new('RGBA', (EW, EH), (52, 44, 38, 255))
            gy = EH - 4 + (py + 1 - (H + 4)) + 4 - 1
            ImageDraw.Draw(im).line((0, gy, EW, gy), fill=(138, 122, 102, 255))
            im.alpha_composite(Image.fromarray(cv, 'RGBA'), (max(0, px - fpx), max(0, gy - 1 - fpy)))
            dframes.append(im.crop((0, EH - (H + 4), W, EH)).resize((W * K, (H + 4) * K), Image.NEAREST)
                           .convert('P', palette=Image.ADAPTIVE) if EW == W and EH == H + 4 else
                           im.resize((W * K, (H + 4) * K), Image.NEAREST).convert('P', palette=Image.ADAPTIVE))
            ddur.append(67)
        dframes[0].save(os.path.join(prev_dir, 'hound_death_with_explosion.gif'), save_all=True,
                        append_images=dframes[1:], duration=ddur, loop=0, disposal=2)
    cols = 4
    sheet = Image.new('RGBA', (cols * (W * 4 + 8) + 8, ((len(names) + cols - 1) // cols) * (H * 4 + 8) + 8), (92, 84, 76, 255))
    for i, n in enumerate(names):
        im = Image.fromarray(canvases[n], 'RGBA').resize((W * 4, H * 4), Image.NEAREST)
        sheet.alpha_composite(im, (8 + (i % cols) * (W * 4 + 8), 8 + (i // cols) * (H * 4 + 8)))
    sheet.save(os.path.join(prev_dir, 'hound_all_drawings_x4.png'))
    print('frame', (W, H), 'pivot', (px, py), 'colours', len(colours))
    for clip, e in manifest['clips'].items():
        print(f"{clip:8s} {e['ticks']:3d} ticks  {[fr['drawing'] for fr in e['frames']]}")
