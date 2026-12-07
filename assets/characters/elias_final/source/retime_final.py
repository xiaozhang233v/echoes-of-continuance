"""2026-10-14 retime of the final set (design/quick-specs/elias-motion-feel-tweak-2026-10-14.md).

Same clips, same frames, same drawings: only the ticks each frame is shown, the root motion of the attacks and the
stop, and two new per-clip fields change:
  cancel_from  first tick at which move / jump / dodge may interrupt the clip (None: cannot be interrupted)
  chain_from   attacks only: tick at which a buffered next attack starts (input buffered from chain_input_from)
It also adds the spec's other pieces: the scarf-flutter
frames of jump_rise / jump_fall and the new jump_fall_long clip (drawings from final_air/, see final_air/air.py).
export_godot.py applies it to the final set; ELIAS_RETIME=off reproduces the 2026-10-08 export.
ELIAS_BH (pix_rows.py): VX speeds are art px at 88 and scale with the body; ticks never do.
The final 120 px combo follows CODEX_TASK_combo-integration-2026-11-04.md."""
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


if PR.BH == 120:
    TICKS.update(attack_1=[4, 2, 3, 4, 3, 3, 7, 5], attack_2=[3, 2, 2, 2, 3, 7, 5], attack_3=[3, 3, 6, 4, 2, 6, 8, 9])
    # Constant speeds integrate to 12 / 10 / 14 px at 120 px, including discrete tick sampling.
    VX.update(attack_1={1: (288 / PR.SC, 288 / PR.SC), 2: (288 / PR.SC, 288 / PR.SC)},
              attack_2={1: (300 / PR.SC, 300 / PR.SC), 2: (300 / PR.SC, 300 / PR.SC)},
              attack_3={3: (280 / PR.SC, 280 / PR.SC), 4: (280 / PR.SC, 280 / PR.SC)})
    CANCEL.update(attack_1=16, attack_2=12, attack_3=30)
    CHAIN.update(attack_1=26, attack_2=19)
    # CODEX_TASK_deflect-fix-2026-11-04.md: immediate recoil, easing across d1/d2/d3.
    TICKS['deflect'] = [3, 5, 5, 6, 7]
    VX['deflect'] = {0: (-180 / PR.SC, -180 / PR.SC), 1: (-120 / PR.SC, -120 / PR.SC),
                     2: (-72 / PR.SC, -72 / PR.SC)}
    CANCEL['deflect'] = 16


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
        if PR.BH == 120:
            hit = next(e for e in clip['events'] if e['type'] == 'hit')
            hit['ticks'] = 6 if name == 'attack_3' else 4  # attack_2 spans b4 and b5.
    if name in TICKS or name in VX:
        clip['retime'] = 'CODEX_TASK_combo-integration-2026-11-04.md' if PR.BH == 120 and name.startswith('attack_') else SPEC
        if PR.BH == 120 and name == 'deflect':
            # Tick 0 is the impact pose; the reaction timer advances before movement, leaving two d1 ticks.
            meta[0]['dx'] = round(dx_of(*meta[0]['vx'], meta[0]['ticks'] - 1), 2)
            clip['retime'] = 'CODEX_TASK_deflect-integration-2026-11-04.md'


AIR = Path(__file__).parent / 'final_air'
AIR_PX = AIR / 'px' if PR.SC == 1 else Path(__file__).parent / f'out_final{PR.SUFFIX}' / 'air'   # made by final_air/air.py
AIR_REPORT = AIR / 'report.json' if PR.SC == 1 else AIR_PX / 'report.json'
AIR_LOOPS = {'jump_rise': ('jump_1b', 3), 'jump_fall': ('jump_3b', 3)}    # clip -> (flutter drawing, ticks each)
FALL_LONG = ('fall_long_0', 'fall_long_1')
FALL_LONG_AFTER = 1.5                            # body heights fallen from the apex before jump_fall_long

# Approved 120-px move drawings are already registered on a 200x175 canvas.
# The selected exporter keeps the approved timelines and independent effects.
MOVE_CLIPS = {
    'run_start': [('rs1', 3), ('rs2', 3), ('rs3', 3)],
    'run_stop': [('st1', 3), ('st2', 2), ('st3', 3)],
    'jump_takeoff': [('j1', 2), ('jt', 1), ('L1', 2)],
    'jump_rise': [('jr1', 3), ('L2', 5), ('jr2', 1)],
    'jump_apex': [('L3', 9)],
    'jump_fall': [('ja1', 1)] * 6 + [('ja1', 8)],
    'jump_fall_long': [('ja1', 6)],
    'jump_land': [('j6', 2), ('jl', 2), ('jl2', 2)],
    'double_jump': [('R1', 2), ('R2', 2), ('R3', 2), ('R4', 2), ('R5', 2), ('R6', 2), ('R7', 3), ('R8', 3)],
    'double_jump_rise': [('D5', 6)],
    'double_jump_apex': [('D5', 6)],
}
MOVE_SOURCE = Path(__file__).parent / 'final_move'
MOVE_TIMING = json.loads((MOVE_SOURCE / 'fix15/timing.json').read_text(
    encoding='utf-8'))['new_clips']
for approved in MOVE_TIMING.values():
    approved['frame_files'] = [MOVE_SOURCE / 'fix15' / filename for filename in approved['frame_files']]
MOVE_MIDS = json.loads((MOVE_SOURCE / 'fix17/timing.json').read_text(encoding='utf-8'))
MOVE_FILES = {('deflect_' if key.startswith('dm') else 'move_') + key:
              MOVE_SOURCE / 'fix17/frames' / (key + '.png')
              for key in ('jr1', 'jr2', 'jl2', 'dm1b', 'dm2b', 'rsA', 'rsB', 'stA', 'stB')}
MOVE_FILES.update({'move_' + key: MOVE_SOURCE / 'pixel' / (key + '.png')
                   for key in ('rs1', 'rs2', 'rs3', 'st1', 'st2', 'st3')})
MOVE_FILES.update({'move_L2': MOVE_SOURCE / 'fix8/frames/L2.png'})
for name in ('jump_rise', 'jump_land', 'deflect', 'run_start', 'run_stop'):
    approved = dict(MOVE_MIDS['old_clips' if name == 'run_start' else 'new_clips'][name])
    if name == 'run_stop':
        retained = {frame['drawing']: frame for frame in approved['frames']}
        approved['frames'] = [dict(retained['move_' + key], ticks=t) for key, t in MOVE_CLIPS[name]]
    approved['frame_files'] = [MOVE_FILES.get(frame['drawing'], MOVE_SOURCE / 'fix15/frames' /
                              (frame['drawing'] + '.png')) for frame in approved['frames']]
    MOVE_TIMING[name] = approved
for name in ('jump_fall', 'jump_fall_long'):
    approved = json.loads((MOVE_SOURCE / 'fix18/timing.json').read_text(encoding='utf-8'))['new_clips'][name]
    approved['frame_files'] = [MOVE_SOURCE / 'fix18' / frame['frame_file'] for frame in approved['frames']]
    MOVE_TIMING[name] = approved
MOVE_UP = {key: round(pose['lift_px']) for key, pose in json.loads(
    (MOVE_SOURCE / 'fix15/pose-origin.json').read_text(encoding='utf-8'))['frames'].items()}
MOVE_UP.update({key: round(mid['lift_px']) for key, mid in MOVE_MIDS['mids'].items()})
MOVE_UP['ja1'] = round(json.loads((MOVE_SOURCE / 'fix18/pose-origin.json').read_text(
    encoding='utf-8'))['frames']['ja1']['lift_px'])



def apply_move(name, clip):
    """Replace the approved move timeline without retiming its independent VFX.

    Preview drawings/ticks replace their gameplay counterparts; preview-only
    fields never enter the manifest. Deflect displacement is averaged per frame.
    Unlisted clip fields remain intact.
    The retained run conversion conserves reference displacement. Gameplay
    trajectories still use player.gd.
    """
    if name in MOVE_TIMING:
        approved = MOVE_TIMING[name]
        original_frames = clip['frames']
        clip['frames'] = [dict(frame) for frame in approved['frames']]
        if name == 'run_start':
            clip['retime'] = 'CODEX_TASK_run-start-retime-2026-11-22.md'
        if name in ('jump_rise', 'jump_land', 'deflect', 'run_stop', 'jump_fall', 'jump_fall_long'):
            previous = MOVE_MIDS['old_clips'].get(name, {'frames': original_frames})
            for frame in clip['frames']:
                frame.pop('frame_file', None)
                frame['phase'] = previous['frames'][0]['phase']
                frame['y_ref'] = previous['frames'][0]['y_ref']
                if name != 'deflect':
                    frame.pop('dx_per_tick', None)
            if name == 'run_stop':
                clip['retime'] = 'CODEX_TASK_run-stop-retime-2026-11-22.md'
                # Repartition the retained reference travel, padding the extra stop tick with rest.
                travel = [f['dx'] / f['ticks'] for f in previous['frames'] for _ in range(f['ticks'])]
                cursor = 0
                for frame in clip['frames']:
                    frame['dx'] = sum(travel[cursor:cursor + frame['ticks']])
                    frame['vx'] = [round(frame['dx'] * 120 / frame['ticks'], 2)] * 2
                    cursor += frame['ticks']
            if name in ('jump_rise', 'jump_fall_long'):
                clip['loop'], clip['hold_last'] = approved['loop'], approved['hold_last']
        if name == 'deflect':
            for frame in clip['frames']:
                # fix17 already stores the per-frame average in art px/s * 2.
                frame.pop('dx_per_tick')
                frame.pop('vx_per_tick', None)
        clip['ticks'] = approved['ticks']
        if name in ('attack_1', 'attack_2'):
            clip['chain_from'] = approved['chain_from']
        return
    old = clip['frames']
    if old[0]['drawing'].startswith('move_'):
        if name in ('run_start', 'run_stop'):
            return
        refs = [min(i, len(old) - 1) for i in range(len(MOVE_CLIPS[name]))]
        clip['frames'] = [dict(old[i], ticks=t, drawing='move_' + key)
                          for i, (key, t) in zip(refs, MOVE_CLIPS[name])]
    if not old[0]['drawing'].startswith('move_'):
        refs = {
            'jump_takeoff': [0, 2], 'jump_rise': [0], 'jump_apex': [2],
            'jump_fall': [0, 0], 'jump_fall_long': [0], 'jump_land': [2],
            'double_jump': [0, 1, 1, 1, 1], 'double_jump_rise': [0], 'double_jump_apex': [2],
            'run_start': [2, 4, 6], 'run_stop': [0, 2, 4],
        }
        frames = [dict(old[i], ticks=t, drawing='move_' + key)
                  for i, (key, t) in zip(refs[name], MOVE_CLIPS[name])]
        if name in ('run_start', 'run_stop'):
            bounds = [0, 4, 6, len(old)] if name == 'run_start' else [0, 2, 4, len(old)]
            for frame, a, b in zip(frames, bounds, bounds[1:]):
                frame['dx'] = round(sum(f['dx'] for f in old[a:b]), 2)
                frame['vx'] = [round(frame['dx'] * 120 / frame['ticks'], 2)] * 2
        clip['frames'] = frames
    clip['ticks'] = sum(t for _, t in MOVE_CLIPS[name])
    clip['cancel_from'] = 4 if name == 'jump_land' else 0
    clip['frame_size'] = [200, 175]
    clip['pivot'] = [100, 158]
    clip['loop'] = name in ('jump_rise', 'jump_apex', 'jump_fall_long', 'double_jump_rise', 'double_jump_apex')
    clip['next'] = {'run_start': 'run', 'run_stop': 'idle', 'jump_takeoff': 'jump_rise', 'jump_land': 'idle',
                    'double_jump': 'double_jump_rise'}.get(name)
    clip['hold_last'] = name == 'jump_fall'
    clip['retime'] = 'CODEX_TASK_move-integration2-2026-11-05.md'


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
                note='Long fall (drop more than 1.5 body heights after the apex)', hold_last=False, events=[],
                frames=[dict(ticks=3, phase='move', vx=[0.0, 0.0], dx=0.0, y_ref=f0['y_ref'], drawing=k) for k in FALL_LONG])
    apply('jump_fall_long', clip); clip['retime'] = SPEC
    manifest['clips']['jump_fall_long'] = clip
    manifest['physics_reference']['fall_long_after_body_heights'] = FALL_LONG_AFTER
