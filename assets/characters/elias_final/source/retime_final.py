"""2026-10-14 retime of the final set (design/quick-specs/elias-motion-feel-tweak-2026-10-14.md).

Same clips, same frames, same drawings: only the ticks each frame is shown, the root motion of the attacks and the
stop, and two new per-clip fields change:
  cancel_from  first tick at which move / jump / dodge may interrupt the clip (None: cannot be interrupted)
  chain_from   attacks only: tick at which a buffered next attack starts (input buffered from chain_input_from)
It also adds the spec's other pieces: a glint on the thrust's blade edge (front effect layer), the scarf-flutter
frames of jump_rise / jump_fall and the new jump_fall_long clip (drawings from final_air/, see final_air/air.py).
export_godot.py applies it to the final set; ELIAS_RETIME=off reproduces the 2026-10-08 export.
ELIAS_BH (pix_rows.py): the VX speeds and the glint's lengths are art px at 88 and scale with the body; ticks never do."""
import json
from pathlib import Path
import numpy as np
from PIL import Image
import pix_rows as PR

SPEC = 'design/quick-specs/elias-motion-feel-tweak-2026-10-14.md'

TICKS = {                                       # clip -> new ticks per frame (old values in the spec's appendix)
    'run_start':    [1, 1, 2, 1, 2, 1, 2, 1],
    'run_stop':     [1, 2, 1, 2, 1, 2, 1, 2, 1, 1],
    'turn':         [1, 2, 1, 4],
    'attack_1':     [1, 1, 2, 1, 2, 1, 1, 4, 1, 1, 3, 4],
    'attack_2':     [1, 2, 1, 2, 1, 4, 1, 2, 1, 3, 1, 1, 4],
    'attack_3':     [5, 1, 1, 2, 5, 1, 1, 4, 1, 1, 3, 1, 1, 5, 1, 1],
    'push':         [1, 1, 4, 4, 1, 1, 3, 1, 1, 4, 1, 1],
    'pulse':        [1, 1, 2, 1, 4, 3, 1, 1, 3, 1, 1, 4, 1, 1],
    'slide':        [1, 3, 7, 5, 3, 1, 1, 4, 1, 1, 4, 1, 1],
    'hurt':         [2, 2, 1, 1, 2, 1, 1, 2, 1, 1],
    'heavy_land':   [2, 2, 3, 1, 1, 5, 1, 1, 5, 1, 1],
    'jump_takeoff': [1, 1, 1, 1],
}

# clip -> {frame: (vx at start, vx at end)} in screen px/s; other frames keep theirs. The attack steps happen on the
# frames where the drawing changes (the rear heel is the anchor, so speed on a held pose would slide the feet);
# the active frame keeps only a short decay.
VX = {
    'attack_1': {5: (240, 480), 6: (480, 240), 7: (120, 0)},              # 8 art px forward
    'attack_2': {3: (0, 240), 4: (240, 240), 5: (120, 0)},                # 6 art px
    'attack_3': {1: (120, 240), 2: (240, 360), 3: (360, 480), 4: (120, 0)},  # ~14 art px lunge
    'run_stop': {0: (540, 420), 1: (420, 180), 2: (180, 120), 3: (120, 0),   # stopped by tick 6, <= 12 art px
                 4: (0, 0), 5: (0, 0), 6: (0, 0)},
}

CANCEL = {'run_start': 0, 'run_stop': 6, 'turn': None, 'attack_1': 15, 'attack_2': 14, 'attack_3': 20, 'push': 19,
          'pulse': 14, 'slide': 19, 'hurt': 11, 'heavy_land': 16,
          'death': None, 'plunge_start': None, 'plunge_fall': None,
          'pinned': None, 'pin_break': 13, 'deflect': 10, 'knockdown': 40,   # 2026-10-27 reactions (pinned: only K breaks it)
          'shot_hit': 16, 'shot_hit_air': 14,           # 2026-10-28 shot reaction (design/quick-specs/elias-shot-reaction-2026-10-28.md)
          'shocked': 36}                                # 2026-10-28 Arc paralysis, 0.6 s (design/quick-specs/hound-interaction-pass-2026-10-28.md G1)
CHAIN = {'attack_1': 15, 'attack_2': 14}
CHAIN_INPUT_FROM = 6                            # ticks after an attack starts before the next press is buffered
HEAVY_LAND_DROP = 3                             # body heights fallen from the apex that make a landing heavy


GLINT = {'attack_3': {4: 'full', 5: 'full', 6: 'edge', 7: 'faint'}}   # frame -> glint strength (thrust3_2 .. thrust3_3)
WHITE, PALE, CYAN = (255, 255, 255, 255), (214, 236, 240, 255), (120, 236, 255, 255)


def starts(ticks):
    out, t = [], 0
    for x in ticks: out.append(t); t += x
    return out


def dx_of(v0, v1, t):
    """Art px moved during a frame, integrated per tick exactly as export_godot.simulate does."""
    return sum((v0 + (v1 - v0) * (k + 1) / t) / 2 / 60 for k in range(t))


def apply(name, clip):
    """Retime one exported clip dict in place (frames, events, vfx timing, root motion, cancel fields)."""
    meta = clip['frames']
    if name in TICKS:
        new = TICKS[name]; old = [f['ticks'] for f in meta]
        assert len(new) == len(old), (name, len(new), len(old))
        s_old, s_new = starts(old), starts(new)
        for e in clip['events']:
            j = s_old.index(e['tick'])              # every event starts on a frame
            if 'ticks' in e:
                assert e['ticks'] == old[j], (name, e)
                e['ticks'] = new[j]
            e['tick'] = s_new[j]
        for f, t in zip(meta, new): f['ticks'] = t
        clip['ticks'] = sum(new)
        v = clip.get('vfx')
        if v:
            n = len(meta)
            assert v['frame_ticks'][:n] == old, (name, 'vfx timing')
            v['frame_ticks'] = new + v['frame_ticks'][n:]
            v['ticks'] = int(sum(v['frame_ticks']))
    for j, vx in VX.get(name, {}).items():
        meta[j]['vx'] = [float(vx[0]), float(vx[1])] if PR.SC == 1 else [round(PR.sc(v), 2) for v in vx]
    if name in TICKS or name in VX:
        for f in meta: f['dx'] = round(dx_of(f['vx'][0], f['vx'][1], f['ticks']), 2)
    if name in CANCEL:
        clip['cancel_from'] = CANCEL[name]
    else:
        rec = [s for s, f in zip(starts([f['ticks'] for f in meta]), meta) if f['phase'] == 'recovery']
        clip['cancel_from'] = rec[0] if rec else 0
    if name in CHAIN:
        clip['chain_from'] = CHAIN[name]
    if name.startswith('attack_'):
        clip['chain_input_from'] = CHAIN_INPUT_FROM
    if name in TICKS or name in VX:
        clip['retime'] = SPEC


AIR = Path(__file__).parent / 'final_air'
AIR_PX = AIR / 'px' if PR.SC == 1 else Path(__file__).parent / f'out_final{PR.SUFFIX}' / 'air'   # made by final_air/air.py
AIR_REPORT = AIR / 'report.json' if PR.SC == 1 else AIR_PX / 'report.json'
AIR_LOOPS = {'jump_rise': ('jump_1b', 3), 'jump_fall': ('jump_3b', 3)}    # clip -> (flutter drawing, ticks each)
FALL_LONG = ('fall_long_0', 'fall_long_1')
FALL_LONG_AFTER = 1.5                            # body heights fallen from the apex before jump_fall_long


def air_drawing(key):
    return Image.open(AIR_PX / f'{key}.png').convert('RGBA')


def add_air_frames(name, frames, meta):
    """jump_rise / jump_fall: the v6 drawing, then its scarf-flutter variant (final_air/air.py), 3 ticks each.
    The variant sits where the v6 drawing sits: final_air/report.json gives the v6 drawing's offset inside it."""
    if name not in AIR_LOOPS: return
    key, t = AIR_LOOPS[name]
    assert len(frames) == 1, name
    x0, y0, *_ = frames[0].getbbox()
    off = json.load(open(AIR_REPORT))[key]['offset']
    canvas = Image.new('RGBA', frames[0].size); canvas.alpha_composite(air_drawing(key), (x0 - off[0], y0 - off[1]))
    frames.append(canvas)
    meta[0]['ticks'] = t
    meta.append(dict(meta[0], drawing=key))


def torso_x(im):
    a = np.asarray(im)[..., 3] > 0; h = a.shape[0]
    return float(np.nonzero(a[int(h * .15):int(h * .5)])[1].mean())


def add_fall_long(out, manifest, size, strip):
    """New clip jump_fall_long: the long-fall pose and its flutter, 3 ticks each, looping. Placed like jump_fall's drawing:
    torso on the same column, feet on the canvas bottom (the pose is taller than the others; it may dip below the
    ground line by the canvas's spare rows, which only matters in the air)."""
    ref = manifest['clips']['jump_fall']
    j3 = Image.open(out / ref['sheet']).convert('RGBA').crop((0, 0, size[0], size[1]))
    bx0, _, _, _ = j3.getbbox(); tx = bx0 + torso_x(j3.crop(j3.getbbox()))
    d0 = air_drawing(FALL_LONG[0]); x = int(round(tx - torso_x(d0)))
    assert d0.height <= size[1], 'fall_long_0 taller than the character canvas'
    off = json.load(open(AIR_REPORT))[FALL_LONG[1]]['offset']
    frames = []
    for key, pos in ((FALL_LONG[0], (x, size[1] - d0.height)), (FALL_LONG[1], (x - off[0], size[1] - d0.height - off[1]))):
        c = Image.new('RGBA', size); c.alpha_composite(air_drawing(key), pos); frames.append(c)
    sheet = 'sprites/char_elias_jump_fall_long.png'; strip(frames, size).save(out / sheet, optimize=True)
    f0 = ref['frames'][0]
    clip = dict(sheet=sheet, frame_size=list(size), ticks=6, loop=True, next=None,
                note='长距离下落（离开顶点后下落超过 1.5 个身高）', hold_last=False, events=[],
                frames=[dict(ticks=3, phase='move', vx=[0.0, 0.0], dx=0.0, y_ref=f0['y_ref'], drawing=k) for k in FALL_LONG])
    apply('jump_fall_long', clip); clip['retime'] = SPEC
    manifest['clips']['jump_fall_long'] = clip
    manifest['physics_reference']['fall_long_after_body_heights'] = FALL_LONG_AFTER


def edge_glint(char, tip, strength):
    """Pixels (x, y, colour) in character-canvas coordinates that light the leading edge of the Arc Cutter's crescent:
    the pixel just inside the right outline on the rows around the hit point, plus a star at the top of the edge."""
    import numpy as np
    a = np.asarray(char)[..., 3] > 0; tx, ty = int(round(tip[0])), int(round(tip[1])); out = []
    L = PR.sci(10)
    rows = [y for y in range(ty - L, ty + L + 1) if 0 <= y < a.shape[0] and a[y].any()]
    edge = {y: int(np.nonzero(a[y])[0].max()) for y in rows}
    edge = {y: x for y, x in edge.items() if x >= tx - PR.sci(5)}     # only the crescent's front, not the arm
    if not edge: return out
    col = PALE if strength == 'faint' else WHITE
    for y, x in edge.items():
        out.append((x - 1, y, col))
        if strength == 'full' and a[y, x - 2]: out.append((x - 2, y, PALE))
    if strength in ('full', 'edge'):
        top = min(edge); sx, sy = edge[top] + 1, top - 1                # star just above-right of the edge top
        rays = PR.sci(3 if strength == 'full' else 2)
        out.append((sx, sy, WHITE))
        for k in range(1, rays + 1):
            c = WHITE if k == 1 else CYAN
            out += [(sx + k, sy, c), (sx - k, sy, c), (sx, sy - k, c), (sx, sy + k, c)]
    return out


def add_glints(out, name, clip, frames, pivot):
    """Write the glint into the clip's front effect strip (created when the clip had none), growing the effect canvas
    if a glint pixel falls outside it. frames: the clip's character canvases; pivot: their shared pivot."""
    from PIL import Image
    if name not in GLINT or not clip.get('vfx'): return
    v = clip['vfx']; VW, VH = v['frame_size']; px, py = v['pivot']; n = len(v['frame_ticks'])
    hit = next(e for e in clip['events'] if e['type'] == 'hit')
    tip = (pivot[0] + hit['point'][0], pivot[1] + hit['point'][1])
    marks = {j: [(x - pivot[0] + px, y - pivot[1] + py, c) for x, y, c in edge_glint(frames[j], tip, s)]
             for j, s in GLINT[name].items()}
    allp = [(x, y) for m in marks.values() for x, y, _ in m]
    gx0 = max(0, -min(x for x, _ in allp)); gy0 = max(0, -min(y for _, y in allp))
    gx1 = max(0, max(x for x, _ in allp) + 1 - VW); gy1 = max(0, max(y for _, y in allp) + 1 - VH)
    NW, NH = VW + gx0 + gx1, VH + gy0 + gy1
    for which in ('back', 'front'):
        path = out / v[which] if v.get(which) else None
        old = Image.open(path).convert('RGBA') if path else None
        strip = Image.new('RGBA', (NW * n, NH))
        for j in range(n):
            if old is not None: strip.alpha_composite(old.crop((j * VW, 0, j * VW + VW, VH)), (j * NW + gx0, gy0))
            if which == 'front':
                for x, y, c in marks.get(j, []): strip.putpixel((j * NW + x + gx0, y + gy0), c)
        if old is None and which == 'back': continue
        rel = v.get(which) or f'vfx/vfx_elias_{name}_front.png'
        strip.save(out / rel, optimize=True); v[which] = rel
    v['frame_size'] = [NW, NH]; v['pivot'] = [px + gx0, py + gy0]
