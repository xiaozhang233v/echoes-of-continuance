"""Export Elias for Godot 4 (files only: no scene, resource or script).

Every preview action in actions.py is split into the clips the game switches between (run_start, run, run_stop,
jump_takeoff, jump_rise, ...). For each clip this writes:
  sprites/char_elias_<clip>.png     character frames, one horizontal strip on one shared canvas, facing right,
                                    pivot = body centre line on the ground (flipping around it does not move him)
  vfx/vfx_elias_<clip>_back.png     effects drawn behind him / in front of him, node-relative, same frame timing;
  vfx/vfx_elias_<clip>_front.png    a strip may run longer than its clip while the effect fades ("tail" frames)
  vfx/vfx_elias_pulse_bolt.png      the pulse bolt as a projectile
  manifest.json                     ticks (60 Hz), root motion, phases, events, canvas sizes and pivots
Run from this folder after build_all.py --pixel and register.py:  python export_godot.py <out dir>
ELIAS_BH=120 (pix_rows.py) exports the same clips at 120 art px for the 1280x720 world canvas (1 art px = 1 canvas px):
same drawings and ticks, every art-px length, speed and height x 120/88. Unset, it is the 88 set (displayed x2).
"""
import json, os, sys
from pathlib import Path
import numpy as np
from PIL import Image
HERE = Path(__file__).parent; sys.path.insert(0, str(HERE))
import build_all as B, actions as AC0, pix_rows as PR
SET = B.SET                                  # ELIAS_SET=v7: 24-drawing run + cross-row in-betweens (actions_v7.py)
if SET in ('v7', 'v8', 'v9', 'v10'):
    import actions_v7 as AC
elif SET == 'final':                           # v6 look, 48-drawing run + in-betweens (actions_final.py)
    import actions_final as AC
else:
    AC = AC0
RETIME = SET == 'final' and os.environ.get('ELIAS_RETIME', 'on') != 'off'   # 2026-10-14 timing (retime_final.py)
if RETIME:
    import retime_final as RT
from build_all import WHITE, CYAN, GROUND

STAGE_W, X0 = PR.sci(2400), PR.sci(600)       # wide stage, fixed camera: effects stay in world space
TAIL_CAP = 40                                 # ticks a fading effect may outlive its clip
PHASE = {'prep': 'startup', 'act': 'active', 'rec': 'recovery', 'hold': 'hold', 'move': 'move', '': 'move'}


def muzzle():
    """The muzzle flash of muzzle_and_bolt without the bolt (the bolt is exported as a projectile)."""
    state = {}

    def f(ctx, age, layer):
        if not state:
            P = B.tip_of(ctx['im'], 'right'); state.update(P=(P[0] + ctx['left'] + ctx['cam'], P[1] + ctx['top']), t0=ctx['tick'])
        k = ctx['tick'] - state['t0']
        if k >= 4: return False
        x0, y = state['P'][0] - ctx['cam'], state['P'][1]
        AC0.muzzle_cross(layer, x0, y, k)
    f.persist = True
    return f


def bolt_frame():
    """One frame of the pulse bolt (head + dashed trail), pivot at the head centre."""
    layer = Image.new('RGBA', (PR.sci(32), PR.sci(8))); bx, y = PR.sci(26), PR.sci(3)
    AC0.bolt_at(layer, bx, y)
    return layer, (bx, y)


def simulate(action):
    """Per step: root x (art px), y (art px above ground, reference), start tick, smoothing correction (as render())."""
    import register as RG
    steps = action['steps']; xs, tors, x, out, tick = [], [], 0.0, [], 0
    for st in steps:
        im0, ax0, _ = B.sprite(st['key'])
        v0, v1 = st.get('vx', (0, 0)); x_start = x
        for k in range(st['t']): x += (v0 + (v1 - v0) * (k + 1) / st['t']) / 2 / 60
        a0 = np.asarray(im0)[..., 3] > 0; h0 = a0.shape[0]; band = a0[int(h0 * 0.15):int(h0 * 0.5)]
        xs.append(x); tors.append(x + float(np.nonzero(band)[1].mean()) - ax0)
        yv = st.get('y', 0); y = yv(st['t']) if callable(yv) else yv
        out.append(dict(x=x, dx=x - x_start, y=float(y), tick=tick)); tick += st['t']
    seg = np.array(tors) - np.array(xs); sm = seg.copy()
    if len(tors) >= 3:
        for _ in range(4): sm[1:-1] = (sm[:-2] + 2 * sm[1:-1] + sm[2:]) / 4
    for o, c in zip(out, B.keep_cycles(steps, [float(v) for v in sm - seg])): o['corr'] = c
    return out


def render_action(action):
    """Character drawing per step (pivot-relative) and every effect instance's drawing per step (stage, cropped)."""
    sim = simulate(action); D = B.ANCHORS['_D']; hist, live, chars, fx_draws = [], [], [], []
    cam = -X0
    for i, (st, s) in enumerate(zip(action['steps'], sim)):
        im, ax, lift = B.sprite(st['key']); ax -= s['corr']
        if st.get('flash'):
            w = np.asarray(im).copy(); w[w[..., 3] > 0, :3] = 255; im = Image.fromarray(w)
        left = int(round(s['x'] - cam - ax)); top = int(round(GROUND - im.height - s['y'] - lift))
        ctx = {'im': im, 'left': left, 'top': top, 'x': s['x'] - cam, 'y': s['y'] + lift, 'cam': cam, 'tick': s['tick'], 'hist': hist, 'step': st}
        chars.append(dict(im=im, left=-ax - D, top=-(im.height + lift)))          # relative to the pivot (body line, ground)
        draws = []
        for inst in list(live):
            layer = Image.new('RGBA', (STAGE_W, B.SH))
            if inst['f'](ctx, s['tick'] - inst['spawn'], layer) is False: live.remove(inst); continue
            draws.append((inst, layer))
        for f in st.get('fx', []):
            inst = dict(f=f, spawn=s['tick'], step=i, layer=getattr(f, 'layer', 'front'), id=len(fx_draws) * 100 + len(draws))
            layer = Image.new('RGBA', (STAGE_W, B.SH)); f(ctx, 0, layer); draws.append((inst, layer))
            if getattr(f, 'persist', False): live.append(inst)
        pivot = (s['x'] - cam + D, GROUND - s['y'])
        fx_draws.append([(inst, lay.crop(lay.getbbox()) if lay.getbbox() else None, lay.getbbox(), pivot) for inst, lay in draws])
        hist.append(ctx)
    return sim, chars, fx_draws


def clip_spec():
    """(clip, preview action, first key, occurrence, number of steps, loop, next, notes)."""
    spec = [
        ('idle', 'idle', 'idle_b00', 0, 12, True, None, 'Idle (stowed), 12-drawing breathing loop'),
        ('idle_armed', 'armed_idle', 'armed_b00', 0, 12, True, 'stow', 'Armed idle; hold up to 90 ticks after attacking, then stow'),
        ('run_start', 'run', 'run_start_0', 0, 3, False, 'run', 'Run start'),
        ('run', 'run', 'run16_0', 1, 16, True, None, f'16-drawing run loop, {speed_note(540)}'),
        ('run_stop', 'run', 'run_stop_0', 0, 4, False, 'idle', 'Run stop'),
        ('turn', 'turn', 'turn_0', 0, 2, False, 'run', 'Turn, flip the character on completion, then play run'),
        ('crouch_enter', 'crouch', 'crouch_0', 0, 1, False, 'crouch', 'Crouch'),
        ('crouch', 'crouch', 'crouch_1', 0, 1, True, None, 'Hold crouch'),
        ('crouch_exit', 'crouch', 'crouch_0', 1, 1, False, 'idle', 'Stand up'),
        ('slide', 'slide', 'slide_0', 0, 6, False, 'idle', 'Slide (dodge), invulnerable in the active phase'),
        ('jump_takeoff', 'jump', 'jump_0', 0, 1, False, 'jump_rise', 'Takeoff'),
        ('jump_rise', 'jump', 'jump_1', 0, 1, True, None, 'Rise (duration determined by physics)'),
        ('jump_apex', 'jump', 'jump_2', 0, 1, False, 'jump_fall', 'Apex'),
        ('jump_fall', 'jump', 'jump_3', 0, 1, True, None, 'Fall (duration determined by physics)'),
        ('jump_land', 'jump', 'jump_4', 0, 1, False, 'idle', 'Landing'),
        ('double_jump', 'double_jump', 'double_jump_0', 0, 1, False, 'double_jump_rise', 'Double-jump kick (bone-white air cone)'),
        ('double_jump_rise', 'double_jump', 'double_jump_1', 0, 1, True, None, 'Double-jump rise'),
        ('double_jump_apex', 'double_jump', 'double_jump_2', 0, 1, False, 'jump_fall', 'Double-jump apex'),
        ('heavy_land', 'heavy_land', 'heavy_land_0', 0, 5, False, 'idle', 'Heavy landing (drop ≥ 3 body heights)'),
        ('attack_1', 'combo', 'draw_slash_0', 0, 6, False, 'idle_armed', 'Strike 1: draw slash'),
        ('attack_2', 'combo', 'slash2a_0', 0, 7, False, 'idle_armed', 'Strike 2: horizontal slash'),
        ('attack_3', 'combo', 'thrust3_0', 0, 6, False, 'idle_armed', 'Strike 3: thrust'),
        ('stow', 'combo', 'stow_0', 0, 5, False, 'idle', 'Stow'),
        ('air_slash', 'air_slash', 'air_slash_0', 0, 4, False, 'jump_fall', 'Air slash'),
        ('plunge_start', 'plunge', 'plunge_0', 0, 1, False, 'plunge_fall', 'Plunge startup'),
        ('plunge_fall', 'plunge', 'plunge_1', 0, 1, True, None, f'Straight plunge, {speed_note(1500)}'),
        ('plunge_land', 'plunge', 'plunge_2', 0, 4, False, 'idle', 'Plunge impact and recovery'),
        ('push', 'push', 'push_0', 0, 4, False, 'idle', 'Bracer push'),
        ('pulse', 'pulse', 'pulse_0', 0, 5, False, 'idle', 'Bracer pulse; the fire event spawns the bolt'),
        ('hurt', 'hurt', 'hurt_0', 0, 4, False, 'idle', 'Hurt (white flash on first frame)'),
        ('death', 'death', 'hurt_0', 0, 7, False, None, 'Death, hold final frame'),
        ('interact_enter', 'interact', 'interact_0', 0, 1, False, 'interact', 'Raise bracer'),
        ('interact', 'interact', 'interact_1', 0, 2, True, None, 'Terminal reading loop'),
        ('interact_exit', 'interact', 'interact_0', 1, 1, False, 'idle', 'Lower bracer'),
    ] + ([] if PR.SC == 1 else [                         # 2026-10-27 reactions, drawn for the 120 px set only
        ('pinned', 'pin', 'pinned_0', 0, 2, True, None, 'Pinned by a pouncing Hound (loop); press K to enter pin_break'),
        ('pin_break', 'pin', 'pinned_2', 0, 3, False, 'idle', 'Push the pinning enemy away with the bracer and stand up'),
        ('deflect', 'deflect', 'hurt_1', 0, 2, False, 'idle_armed', 'Recoil from striking the Bulwark shield, without damage or a white flash'),
        ('knockdown', 'knockdown', 'hurt_0', 0, 6, False, 'idle', 'Bulwark shield bash: flash white, recoil, kneel and rise, with invulnerability throughout'),
    ]) + [c for c in SHOT_CLIPS if PR.SC != 1 and (HERE / 'final_shot' / 'rows' / 'frames' / c[0]).exists()] \
       + [c for c in SHOCK_CLIPS if PR.SC != 1 and (HERE / 'final_shock' / 'rows' / 'frames' / 'shocked').exists()]
    if SET == 'final' and PR.BH == 120:
        combo = {'attack_1': ('combo_a1', 8, 'Strike 1: diagonal slash from upper right to lower left'),
                 'attack_2': ('combo_b2', 7, 'Strike 2: horizontal slash across the chest'),
                 'attack_3': ('combo_t2', 8, 'Strike 3: raise overhead and chop vertically'),
                 'deflect': ('deflect_d1', 5, 'Recoil off the Bulwark shield: five new poses, no damage or white flash')}
        spec = [(name, act, combo[name][0], 0, combo[name][1], loop, nxt, combo[name][2]) if name in combo
                else (name, act, key, occ, n, loop, nxt, note) for name, act, key, occ, n, loop, nxt, note in spec]
    return spec


SHOT_CLIPS = [                                           # 2026-10-28 shot reaction, 120 px set only (rows in final_shot/)
    ('shot_hit', 'shot', 'shot_hit_0', 0, 4, False, 'idle', 'Gun Hound shot on ground: flash white, bend back, stumble, steady. Root motion provides knockback'),
    ('shot_hit_air', 'shot_air', 'shot_hit_air_0', 0, 4, False, 'jump_fall', 'Gun Hound shot in air: flash white, lean back and realign. Physics provides knockback'),
]
SHOCK_CLIPS = [                                          # 2026-10-28 Arc paralysis, 120 px set only (row in final_shock/)
    ('shocked', 'shock', 'shocked_0', 0, 13, False, 'idle', 'Arc Hound discharge or arc-zone stun: flash white, jolt, shudder in place and release. Controls lock until cancel_from'),
]


V7_SPANS = {  # clip -> (action, first key, its occurrence, last key); in-betweens fall inside the span that owns them
    'run_start': ('run', 'x_idle_run_0', 0, 'x_rs_2r_0'), 'run': ('run', 'run24_0', 1, 'run24_23'),
    'run_stop': ('run', 'x_stop_in_0', 0, 'run_stop_3'), 'turn': ('turn', 'x_turn_in_0', 0, 'x_turn_out_0'),
    'slide': ('slide', 'x_slide_in_0', 0, 'x_slide_out_0'), 'jump_apex': ('jump', 'x_jump_12_0', 0, 'x_jump_23_0'),
    'jump_land': ('jump', 'jump_4', 0, 'x_land_out_0'), 'double_jump': ('double_jump', 'double_jump_0', 0, 'x_dj_01_0'),
    'double_jump_apex': ('double_jump', 'x_dj_12_0', 0, 'double_jump_2'), 'heavy_land': ('heavy_land', 'heavy_land_0', 0, 'x_heavy_out_0'),
    'attack_1': ('combo', 'draw_slash_0', 0, 'draw_slash_5'), 'attack_2': ('combo', 'slash2a_0', 0, 'slash2b_2'),
    'attack_3': ('combo', 'thrust3_0', 0, 'x_th_5a_0'), 'stow': ('combo', 'stow_0', 0, 'stow_4'),
    'plunge_land': ('plunge', 'plunge_2', 0, 'x_plunge_out_0'), 'push': ('push', 'x_push_in_0', 0, 'x_push_out_0'),
    'pulse': ('pulse', 'pulse_0', 0, 'pulse_4'), 'hurt': ('hurt', 'hurt_0', 0, 'x_hurt_out_0'), 'death': ('death', 'hurt_0', 0, 'death_5')}
V7_NEXT = {'plunge_land': 'idle_armed'}


def v7_spec(acts):
    """The v6 clip list with each span re-measured on the v7 timelines (more drawings, same clips)."""
    out = []
    for name, act, key, occ, n, loop, nxt, note in clip_spec():
        if name in V7_SPANS:
            act, key, occ, last = V7_SPANS[name]; steps = acts[act]['steps']; i0 = find(steps, key, occ)
            n = next(i for i in range(i0, len(steps)) if steps[i]['key'] == last) - i0 + 1
        if name == 'run': note = '24-drawing run loop (2 ticks each), 540 px/s'
        out.append((name, act, key, occ, n, loop, V7_NEXT.get(name, nxt), note))
    return out


def final_spec(acts):
    """The v6 clip list re-measured on the final timelines. Totals and tick positions are the v6 ones, so every v6
    drawing keeps its clip. Each run of in-between drawings goes to one clip: the non-looping clip it leads into, else
    the non-looping clip it leads out of; a looping clip keeps only the in-betweens that close its own loop."""
    v6 = AC0.ACTIONS(); spec = clip_spec(); res = {}
    pose = lambda k: k[3:].rsplit('_', 1)[0].split('__') if k.startswith('tw_') else None   # tw_<A>__<B>_<k> -> [A, B]
    acts_used = {}
    for c in spec: acts_used.setdefault(c[1], []).append(c)
    for act, clips in acts_used.items():
        s6 = v6[act]['steps']; st = acts[act]['steps']; tick = [0]
        for x in st: tick.append(tick[-1] + x['t'])
        spans = []
        for name, _, key, occ, n, loop, nxt, note in clips:
            i0 = find(s6, key, occ); t0 = sum(x['t'] for x in s6[:i0]); t1 = t0 + sum(x['t'] for x in s6[i0:i0 + n])
            spans.append(dict(name=name, t0=t0, t1=t1, loop=loop, first=AC.norm(key), last=AC.norm(s6[i0 + n - 1]['key'])))
        by_name = {sp['name']: sp for sp in spans}; owner = {}
        for j, x in enumerate(st):                        # v6 drawings keep the clip of their tick
            if not x['key'].startswith('tw_'):
                sp = next((sp for sp in spans if sp['t0'] <= tick[j] < sp['t1']), None)
                if sp: owner[j] = sp['name']
        for sp in spans:                                  # a clip whose only step became in-betweens: the rest of that pose
            if sp['name'] not in owner.values():
                j = next(j for j, x in enumerate(st) if tick[j] >= sp['t0'] and not x['key'].startswith('tw_') and AC.norm(x['key']) == sp['first'])
                owner[j] = sp['name']
        clip_of = lambda j: by_name.get(owner.get(j)) if 0 <= j < len(st) else None
        j = 0
        while j < len(st):
            if not st[j]['key'].startswith('tw_'): j += 1; continue
            k = j
            while k < len(st) and st[k]['key'].startswith('tw_'): k += 1          # in-betweens j .. k-1
            a, b = pose(st[j]['key'])
            P = clip_of(j - 1); N = clip_of(k)
            if P and N and P is N: who = P                    # inside one clip
            elif N and not N['loop'] and b == N['first']: who = N
            elif P and not P['loop']: who = P
            elif P and P['loop'] and a == P['last'] and b == P['first']: who = P
            elif N and not N['loop']: who = N
            else: who = None
            for x in range(j, k):
                if who: owner[x] = who['name']
            j = k
        for sp in spans:
            idx = sorted(x for x, o in owner.items() if o == sp['name'])
            assert idx == list(range(idx[0], idx[-1] + 1)), (act, sp['name'], idx)
            res[sp['name']] = (idx[0], len(idx))
    out = []
    for name, act, key, occ, n, loop, nxt, note in spec:
        j0, n2 = res[name]; st = acts[act]['steps']; k0 = st[j0]['key']; occ2 = sum(1 for x in st[:j0] if x['key'] == k0)
        if name == 'run': note = f'48-drawing run loop (1 tick each), {speed_note(540)}'
        out.append((name, act, k0, occ2, n2, loop, nxt, note))
    return out


def speed_note(v):
    """A speed in a clip note: v px/s at 88; at another height the scaled vx and its canvas px/s."""
    return f'{v} px/s' if PR.SC == 1 else f'vx {round(PR.sc(v), 2)} ({round(PR.sc(v) / 2, 1)} canvas px/s)'


def find(steps, key, occ):
    hits = [i for i, s in enumerate(steps) if s['key'] == key]
    return hits[occ]


def strip(frames, size):
    sheet = Image.new('RGBA', (size[0] * len(frames), size[1]))
    for i, f in enumerate(frames): sheet.paste(f, (i * size[0], 0))
    return sheet


def for_world_canvas(m):
    """Manifest fields of a set exported at another body height (ELIAS_BH) for the 1280x720 world canvas."""
    r = lambda v: round(PR.sc(v), 2)
    m['display_scale'] = 1
    m['units']['vx'] = (f'art px/s x 2: the unit of the 88 set (screen px/s at display_scale 2), scaled by {B.BH}/88; '
                        'on the world canvas canvas px/s = vx / 2, and a frame moves vx / 120 art px per tick')
    m['units']['physics_reference'] = 'speeds and gravity in the vx unit (2 x art px/s, 2 x art px/s^2); *_art_px in art px'
    m['physics_reference'].update(run_speed=r(AC0.RUN_V), jump_apex_art_px=r(AC0.G_RISE), double_jump_extra_art_px=r(53),
                                  fall_gravity_screen_px_s2=r(AC0.G_FALL), plunge_fall_speed=r(1500), pulse_bolt_speed=r(1200))
    out = {}
    for k, v in m.items():
        out[k] = v
        if k == 'display_scale':
            out['world_canvas'] = dict(size=[1280, 720], art_px_per_canvas_px=1, note='node scale 1; the lead\'s 2026-10-26 look-dev pass')
            out['scaled_from'] = dict(art_height_px=88, factor=round(PR.SC, 4),
                                      note='the 88 set re-sampled from the same high-res drawings: same drawings, clips and ticks; '
                                           'every art-px length, height and speed x factor. ELIAS_BH unset rebuilds the 88 set.')
    return out


def export_fixed_moves(out, manifest, names):
    """Selected local export of approved pixels; no resampling or registration."""
    import re, shutil
    move = HERE / 'final_move'
    raw = (out / 'manifest.json').read_bytes().decode('utf-8')
    original = json.loads(raw)
    vfx = json.loads((move / 'fix15/vfx/manifest.json').read_text(encoding='utf-8'))['clips']
    # Cache exact approved files only; ignored out_final_bh120 is replayable.
    (B.OUT / 'frames').mkdir(parents=True, exist_ok=True)
    for name in names:
        clip = manifest['clips'][name]
        if name in ('idle_armed', 'stow'):
            print(name + ': existing strip and metadata retained')
            continue
        if name == 'run':
            # The 48 corrected canvases have the existing run registration and timeline.
            frames = [Image.open(move / 'fix22/frames' / (frame['drawing'] + '.png')).convert('RGBA')
                      for frame in clip['frames']]
        elif name in RT.MOVE_TIMING:
            RT.apply_move(name, clip)
            frames = []
            approved = RT.MOVE_TIMING[name]
            for frame, source_frame, filename in zip(clip['frames'], approved['frames'], approved['frame_files']):
                key = frame['drawing']
                baked = 'frame_file' in source_frame
                shutil.copyfile(filename, B.OUT / 'frames' / (filename.name if baked else key + '.png'))
                source = Image.open(filename).convert('RGBA')
                canvas = Image.new('RGBA', tuple(clip['frame_size']))
                shift = 0 if baked else (frame.get('baked_shift_y_px', -RT.MOVE_UP.get(key.removeprefix('move_'), 0))
                                        if key.startswith('move_') else 0)
                canvas.paste(source, (0, shift))
                frames.append(canvas)
        else:
            # Existing velocity-driven hold clips are outside this integration.
            print(name + ': existing strip and metadata retained')
            continue
        if name in vfx:
            clip['vfx'] = vfx[name]
            for layer in ('front', 'back'):
                if layer in clip['vfx']:
                    dest = clip['vfx'][layer]
                    shutil.copyfile(move / 'fix15/vfx' / Path(dest).name, out / dest)
        strip(frames, clip['frame_size']).save(out / clip['sheet'], optimize=True)
        print(f"{name:17s} {len(frames):2d} frames {clip['ticks']:4d} ticks")
    if 'double_jump' in names:
        cloud = json.loads((move / 'fix8/vfx/manifest.json').read_text(encoding='utf-8'))
        dest = 'vfx/' + cloud['file']
        shutil.copyfile(move / 'fix8/vfx' / cloud['file'], out / dest)
        manifest['vfx']['double_jump_cloud'] = dict(strip=dest, frame_size=cloud['frame_size'],
            pivot=cloud['pivot'], frame_ticks=cloud['frame_ticks'], loop=False)
    # Replace changed values only, including preserving the existing CRCRLF bytes.
    decoder, patches = json.JSONDecoder(), []
    newline = re.search(r'\r*\n', raw).group()
    for name in names:
        match = re.search(r'^  "' + name + r'": ', raw, re.M)
        start = match.end()
        _, length = decoder.raw_decode(raw[start:])
        block = raw[start:start + length]
        for key, value in manifest['clips'][name].items():
            if original['clips'][name].get(key) == value:
                continue
            field = re.search(r'^   "' + key + r'": ', block, re.M)
            assert field, (name, key)
            _, size = decoder.raw_decode(block[field.end():])
            replacement = json.dumps(value, ensure_ascii=False, indent=1).replace('\n', newline + '   ')
            patches.append((start + field.end(), size, replacement))
    if 'double_jump' in names and original['vfx'].get('double_jump_cloud') != manifest['vfx']['double_jump_cloud']:
        match = re.search(r'^ "vfx": ', raw, re.M)
        start = match.end()
        _, length = decoder.raw_decode(raw[start:])
        assert 'double_jump_cloud' not in original['vfx'], 'Existing cloud metadata differs'
        insert = len(raw[:start + length - 1].rstrip())
        value = json.dumps(manifest['vfx']['double_jump_cloud'], indent=1).replace('\n', newline + '  ')
        patches.append((insert, 0, ',' + newline + '  "double_jump_cloud": ' + value))
    for start, length, replacement in sorted(patches, reverse=True):
        raw = raw[:start] + replacement + raw[start + length:]
    (out / 'manifest.json').write_bytes(raw.encode('utf-8'))


def main(out, only=None):
    out = Path(out); (out / 'sprites').mkdir(parents=True, exist_ok=True); (out / 'vfx').mkdir(exist_ok=True)
    # A selected export retains the existing manifest and every unselected strip byte-for-byte.
    previous = json.loads((out / 'manifest.json').read_text(encoding='utf-8')) if only else None
    if only and RETIME and PR.BH == 120:
        fixed = set(RT.MOVE_CLIPS) | {'run', 'attack_1', 'attack_2', 'attack_3', 'deflect', 'idle_armed', 'stow'}
        selected = [name for name in only if name in fixed]
        if selected:
            export_fixed_moves(out, previous, selected)
            only = [name for name in only if name not in fixed]
            if not only: return
            previous = json.loads((out / 'manifest.json').read_text(encoding='utf-8'))
    B.SW = STAGE_W                                         # crescent() sizes its masks from the stage width
    B.sprite('idle_b00')                                   # loads anchors
    acts = AC.ACTIONS()
    for st in acts['pulse']['steps']:                      # the bolt leaves as a projectile; keep only the muzzle flash
        if st['key'] == 'pulse_2': st['fx'] = [muzzle()]
    rendered = {}
    clips = []
    spec = v7_spec(acts) if SET in ('v7', 'v8', 'v9', 'v10') else final_spec(acts) if SET == 'final' else clip_spec()
    if only:
        assert set(only) <= {s[0] for s in spec}, ('unknown clips', only)
        spec = [s for s in spec if s[0] in only]
    for name, act, key, occ, n, loop, nxt, note in spec:
        if act not in rendered: rendered[act] = render_action(acts[act])
        sim, chars, fxd = rendered[act]; steps = acts[act]['steps']; i0 = find(steps, key, occ); idx = list(range(i0, i0 + n))
        if SET == 'final' and PR.BH == 120 and name in ('idle_armed', 'stow'):
            # These source drawings are shared by other clips: replace the held weapon only here.
            local_chars = list(chars)
            for i in idx:
                c = chars[i]; im, ox, oy = B.combo_held_weapon(c['im'], steps[i]['key'])
                local_chars[i] = dict(c, im=im, left=c['left'] + ox, top=c['top'] + oy)
            local_act = f'{act}:{name}'
            rendered[local_act] = (sim, local_chars, fxd)
            acts[local_act] = acts[act]
            act = local_act
        clips.append((name, act, idx, loop, nxt, note))
    # ---- one character canvas for every clip, symmetric about the pivot
    boxes = [(c['left'], c['top'], c['left'] + c['im'].width, c['top']) for _, a, idx, *_ in clips for c in (rendered[a][1][i] for i in idx)]
    half = int(np.ceil(max(max(-b[0], b[2]) for b in boxes))) + 2
    up = int(np.ceil(max(-b[1] for b in boxes))) + 2; down = 2
    if RETIME and not only:                                # jump_fall_long is unchanged by selected exports
        up = max(up, RT.air_drawing(RT.FALL_LONG[0]).height - down)
    CW, CH = 2 * half, up + down; PIV = (half, up)
    manifest = dict(
        character='elias', exported=__import__('datetime').date.today().isoformat(), set=SET, source='assets/characters/elias_final/source (sprite-gen rows -> build_all.py -> export_godot.py)',
        art_height_px=B.BH, display_scale=2, texture_filter='nearest', tick_rate=60, facing='right',
        units={'ticks': '1/60 s', 'vx': 'screen px/s at display_scale 2 (art px/s x 2)', 'dx': 'art px moved during the frame',
               'y_ref': 'art px above the ground in the preview (jumps are physics-driven in game)', 'points': 'art px from the pivot, +x forward, +y down'},
        character_canvas=dict(size=[CW, CH], pivot=list(PIV), note='pivot = body centre line on the ground; flip around it to face left'),
        physics_reference=dict(run_speed=AC0.RUN_V, jump_apex_art_px=AC0.G_RISE, double_jump_extra_art_px=53, fall_gravity_screen_px_s2=AC0.G_FALL,
                               plunge_fall_speed=1500, pulse_bolt_speed=1200, armed_idle_max_ticks=90),
        clips={}, projectiles={})
    if PR.SC != 1:
        manifest = for_world_canvas(manifest)
    if previous is not None:
        manifest = previous
    report = []
    for name, act, idx, loop, nxt, note in clips:
        sim, chars, fxd = rendered[act]; steps = acts[act]['steps']
        frames, meta = [], []
        t0 = sim[idx[0]]['tick']
        for i in idx:
            c = chars[i]; canvas = Image.new('RGBA', (CW, CH))
            canvas.alpha_composite(c['im'], (int(round(PIV[0] + c['left'])), int(round(PIV[1] + c['top']))))
            frames.append(canvas)
            st = steps[i]; s = sim[i]
            vx = list(st.get('vx', (0, 0))) if PR.SC == 1 else [round(v, 2) for v in st.get('vx', (0, 0))]
            meta.append(dict(ticks=st['t'], phase=PHASE.get(st.get('label', ''), 'move'), vx=vx,
                             dx=round(s['dx'], 2), y_ref=round(s['y'], 1), drawing=st['key']))
        if RETIME: RT.add_air_frames(name, frames, meta)
        sheet = f'sprites/char_elias_{name}.png'; strip(frames, (CW, CH)).save(out / sheet, optimize=True)
        events = []
        for j, i in enumerate(idx):
            st = steps[i]; tick = sim[i]['tick'] - t0; c = chars[i]
            names = [getattr(f, '__qualname__', '') for f in st.get('fx', [])]
            if st.get('label') == 'act' and any(n.startswith(('swing', 'thrust_streak', 'shove')) for n in names):
                tx, ty = AC0.combo_blade_point(c['im']) if st['key'] in ('combo_a4', 'combo_b4', 'combo_c4') else B.tip_of(c['im'], 'right')
                events.append(dict(type='hit', tick=tick, ticks=st['t'], point=[round(c['left'] + tx, 1), round(c['top'] + ty, 1)]))
            if any(n.startswith('impact') for n in names):
                events.append(dict(type='hit' if act == 'plunge' else 'land_impact', tick=tick, ticks=st['t'], point=[0, 0]))
            if any(n.startswith('muzzle') for n in names):
                tx, ty = B.tip_of(c['im'], 'right')
                events.append(dict(type='fire', tick=tick, projectile='pulse_bolt', point=[round(c['left'] + tx + PR.sc(6), 1), round(c['top'] + ty, 1)]))
            if st.get('shake'): events.append(dict(type='camera_shake', tick=tick, amount=st['shake']))
            if st.get('flash'): events.append(dict(type='flash_white', tick=tick, ticks=st['t']))
            if name == 'slide' and st.get('label') == 'act': events.append(dict(type='iframes', tick=tick, ticks=st['t']))
            if name == 'run' and st['key'] in ('run16_0', 'run16_8', 'run24_0', 'run24_12', 'run48_0', 'run48_24'): events.append(dict(type='footstep', tick=tick))
        if name == 'knockdown':                                # untouchable while thrown and getting up
            events.append(dict(type='iframes', tick=0, ticks=int(sum(steps[i]['t'] for i in idx))))
        clip = dict(sheet=sheet, frame_size=[CW, CH], frames=meta, ticks=int(sum(m['ticks'] for m in meta)), loop=loop, next=nxt, note=note,
                    hold_last=(name == 'death'), events=events)
        if previous is not None and list(PIV) != previous['character_canvas']['pivot']:
            clip['pivot'] = list(PIV)
        # ---- effects spawned inside this clip, node-relative, until they fade (capped)
        inside = set(idx)
        vsteps = list(idx) if loop else []
        if not loop:
            j = idx[0]
            while j < len(steps) and (j <= idx[-1] or any(inst['step'] in inside for inst, *_ in fxd[j])):
                if j > idx[-1] and sim[j]['tick'] - t0 - clip['ticks'] > TAIL_CAP: break
                vsteps.append(j); j += 1
        has_fx = any(inst['step'] in inside for j in vsteps for inst, *_ in fxd[j])
        if has_fx:
            layers = {'back': [], 'front': []}; ext = []
            for j in vsteps:
                for which in ('back', 'front'):
                    parts = [(im, bb, piv) for inst, im, bb, piv in fxd[j] if inst['step'] in inside and inst['layer'] == which and im is not None]
                    layers[which].append(parts)
                    for im, bb, piv in parts: ext.append((bb[0] - piv[0], bb[1] - piv[1], bb[2] - piv[0], bb[3] - piv[1]))
            vx0 = int(np.floor(min(e[0] for e in ext))) - 1; vy0 = int(np.floor(min(e[1] for e in ext))) - 1
            vx1 = int(np.ceil(max(e[2] for e in ext))) + 1; vy1 = int(np.ceil(max(e[3] for e in ext))) + 1
            VW, VH = vx1 - vx0, vy1 - vy0; VP = (-vx0, -vy0)
            vticks = [steps[j]['t'] for j in vsteps]
            clip['vfx'] = dict(frame_size=[VW, VH], pivot=list(VP), frame_ticks=vticks, ticks=int(sum(vticks)),
                               tail_frames=len([j for j in vsteps if j not in inside]))
            for which, per in layers.items():
                if not any(per): continue
                fr = []
                for parts in per:
                    canvas = Image.new('RGBA', (VW, VH))
                    for im, bb, piv in parts:
                        canvas.alpha_composite(im, (int(round(bb[0] - piv[0] + VP[0])), int(round(bb[1] - piv[1] + VP[1]))))
                    fr.append(canvas)
                path = f'vfx/vfx_elias_{name}_{which}.png'; strip(fr, (VW, VH)).save(out / path, optimize=True)
                clip['vfx'][which] = path
        if RETIME:
            RT.apply(name, clip)
        manifest['clips'][name] = clip
        report.append(f"{name:17s} {len(meta):2d} frames {clip['ticks']:4d} ticks  vfx {clip.get('vfx', {}).get('frame_size', '-')}")
    if RETIME and not only:
        RT.add_fall_long(out, manifest, (CW, CH), strip)
        report.append(f"{'jump_fall_long':17s}  2 frames    6 ticks  vfx -")
        manifest['retime'] = RT.SPEC
        manifest['physics_reference']['heavy_land_drop_body_heights'] = RT.HEAVY_LAND_DROP
        manifest['units']['cancel_from'] = 'first tick at which move/jump/dodge may interrupt the clip; null: it cannot be'
        manifest['units']['chain_from'] = 'attacks: tick at which a buffered next attack starts; input buffered from chain_input_from'
    if not only:
        bolt, piv = bolt_frame(); bolt.save(out / 'vfx' / 'vfx_elias_pulse_bolt.png')
        manifest['projectiles']['pulse_bolt'] = dict(sheet='vfx/vfx_elias_pulse_bolt.png', frame_size=list(bolt.size), pivot=list(piv),
                                                 speed=1200 if PR.SC == 1 else round(PR.sc(1200), 2), lifetime_ticks=30,
                                                 note='screen px/s; spawned by the pulse clip fire event' if PR.SC == 1 else
                                                 'same unit as vx (canvas px/s = speed / 2); spawned by the pulse clip fire event')
    if not only and any(c[0] == 'shot_hit' for c in clips):  # 2026-10-28: the burst where a Gun shell hits (shot_fx.py)
        import shot_fx as SFX
        SFX.strip(SFX.hot_frames()).save(out / 'vfx' / 'vfx_elias_shot_impact.png', optimize=True)
        SFX.strip(SFX.smoke_frames()).save(out / 'vfx' / 'vfx_elias_shot_impact_smoke.png', optimize=True)
        manifest['vfx'] = SFX.entries()
    (out / 'manifest.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=1), encoding='utf-8')
    print('character canvas', (CW, CH), 'pivot', PIV); print('\n'.join(report))


if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('out', nargs='?', default=HERE / 'export')
    parser.add_argument('--clips', nargs='+', help='replace only these clips in an existing export')
    args = parser.parse_args()
    main(args.out, args.clips)
