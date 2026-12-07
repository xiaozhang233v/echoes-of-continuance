"""Every Elias action as a timed sequence (60 Hz ticks, ~20% slower than the Dead Cells measurements),
with root motion, jump arcs and VFX. Renders <action>.gif and <action>_sheet.png into out/."""
import json, sys, numpy as np
from pathlib import Path
from PIL import Image
HERE = Path(__file__).parent; sys.path.insert(0, str(HERE))
import build_all as B
from build_all import WHITE, MINT, TEAL, BONE, DUST, CYAN, CYAN_D, GROUND, BH
from pix_rows import SC, sc, sci                 # ELIAS_BH: lengths below are art px at 88 (see pix_rows.py)

RUN_V = 540                      # screen px / s  (3.1 body heights / s)
G_RISE, G_FALL = 79, 3700       # apex art px (0.9 BH), fall gravity screen px/s^2
# Speeds and heights stay in 88 units while the timelines are laid out (fall_steps counts ticks from them), and
# ACTIONS() scales every step's vx and y at the end, so another body height never changes a tick.


def S(key, t, vx=(0, 0), y=0, fx=(), label='', **kw):
    return dict(key=key, t=t, vx=vx, y=y, fx=list(fx), label=label, **kw)


def idle(n=1, t=12, armed=False):
    k = 'armed' if armed else 'idle'
    return [S(f'{k}_b{i:02d}', t, label='hold') for i in range(12)] * n


# ------------------------------------------------------------------ VFX factories
def combo_blade_point(im):
    """a4/b4/c4: the exposed blade front is the rightmost opaque column; use its middle row."""
    mask = np.asarray(im)[..., 3] > 0
    x = int(np.nonzero(mask)[1].max())
    return float(x), float(np.median(np.nonzero(mask[:, x])[0]))


def swing(where_prev='left', where_cur='right', direction='ccw', thick=11, band_prev=None, band_cur=None, sparks=True, flat=None, arc=None):
    """Crescent along the real tool path: previous drawing's tip -> this drawing's tip, around the upper body."""
    state = {}

    def f(ctx, age, layer):
        if age == 0:
            prev = ctx['hist'][-1]
            P0 = B.tip_of(prev['im'], where_prev, band_prev); P0 = (P0[0] + prev['left'] + ctx['cam'] - prev['cam'], P0[1] + prev['top'])
            P1 = B.tip_of(ctx['im'], where_cur, band_cur); P1 = (P1[0] + ctx['left'], P1[1] + ctx['top'])
            im = ctx['im']
            C = (ctx['left'] + im.width * 0.42, ctx['top'] + im.height * 0.38)
            if flat:
                C = (C[0], P1[1] - sc(flat)); P0 = (2 * C[0] - P1[0], P1[1] - sc(flat))
            a0 = np.degrees(np.arctan2(-(P0[1] - C[1]), P0[0] - C[0])); a1 = np.degrees(np.arctan2(-(P1[1] - C[1]), P1[0] - C[0]))
            if direction == 'ccw':
                while a1 <= a0: a1 += 360
            else:
                while a1 >= a0: a1 -= 360
            r0, r1 = np.hypot(P0[0] - C[0], P0[1] - C[1]), np.hypot(P1[0] - C[0], P1[1] - C[1])
            ry = 1.0
            if flat: ry = 0.28
            if arc:
                # Authored combo arcs use the same crescent renderer, in 120-px art coordinates.
                # Their endpoint is the measured blade, not the widest body/scarf pixel.
                r0, r1, a0, a1, ry = arc
                tx, ty = combo_blade_point(ctx['im'])
                P1 = (ctx['left'] + tx, ctx['top'] + ty)
                C = (P1[0] - np.cos(np.radians(a1)) * r1, P1[1] + np.sin(np.radians(a1)) * r1 * ry)
            # keep the arc above the floor
            state.update(C=C, r0=r0, r1=r1, a0=a0, a1=a1, ry=ry, P1=P1, n=0, cam=ctx['cam'])
        st = state; lvl = st['n']; st['n'] += 1
        if lvl > 2: return False
        dx = st['cam'] - ctx['cam']
        C = (st['C'][0] + dx, st['C'][1])
        B.crescent(layer, C, st['r0'], st['r1'], st['a0'], st['a1'], sc(thick), lvl, st['ry'])
        if sparks and lvl < 2:
            B.sparks(layer, (st['P1'][0] + dx, st['P1'][1]), lvl)
    f.persist = True
    return f


def thrust_streak(length=70, thick=6):
    state = {}

    def f(ctx, age, layer):
        if age == 0:
            P = B.tip_of(ctx['im'], 'right'); state.update(P=(P[0] + ctx['left'], P[1] + ctx['top']), n=0, cam=ctx['cam'])
        lvl = state['n']; state['n'] += 1
        if lvl > 2: return False
        x, y = state['P']; x += state['cam'] - ctx['cam']
        L = sc(length) * (1, .7, .45)[lvl]; T = sc(thick) * (1, .6, .4)[lvl]
        for i in range(int(L)):
            u = i / L; h = max(1, int(round(T * (1 - u) ** 0.8)))
            for j in range(-h // 2, h - h // 2):
                if lvl == 2 and (i + j) % 3: continue
                c = WHITE if abs(j) < h / 2 - 1 else MINT
                B.put(layer, x - sc(4) - i, y + j, c)
        if lvl < 2: B.sparks(layer, (x + sc(2), y), lvl)
    f.persist = True; f.layer = 'back'
    return f


def dust_at(where='feet', life=14, spread=1.0, n=3, dx=0):
    """Ground puffs, spawned in world space at the feet (or at the front/back foot)."""
    state = {}

    def f(ctx, age, layer):
        if not state:
            im = ctx['im']; a = np.asarray(im)[..., 3] > 0; ys, xs = np.nonzero(a[-sci(3):])
            fx_ = combo_blade_point(im)[0] if where == 'blade' else {'feet': xs.mean(), 'front': xs.max(), 'back': xs.min()}[where]
            state.update(x=fx_ + ctx['left'] + ctx['cam'] + sc(dx), t0=ctx['tick'])
        k = ctx['tick'] - state['t0']
        if k >= life: return False
        B.puff(layer, state['x'] - ctx['cam'], GROUND - 1, k, life, spread, n)
    f.persist = True; f.layer = 'back'
    return f


def trail(life=18):
    """Slide dust: a puff left behind the front heel on every drawing it is attached to."""
    def f(ctx, age, layer):
        if not hasattr(f, 'pts'): f.pts = []
        im = ctx['im']; a = np.asarray(im)[..., 3] > 0; ys, xs = np.nonzero(a[-sci(3):])
        if age == 0: f.pts.append((xs.max() + ctx['left'] + ctx['cam'] - sc(6), ctx['tick']))
        alive = False
        for x, t0 in f.pts:
            k = ctx['tick'] - t0
            if k < life:
                alive = True; B.puff(layer, x - ctx['cam'], GROUND - 1, k, life, 0.5, 2)
                for i in range(sci(10)):
                    if k < life * 0.5: B.put(layer, x - ctx['cam'] + i, GROUND - 1, BONE if i % 3 else WHITE)
        return None if alive else False
    f.persist = True; f.layer = 'back'
    return f


def cone():
    """Double-jump air cone: bone-white, never cyan; flares down from the boots and fades."""
    state = {}

    def f(ctx, age, layer):
        if not state:
            im = ctx['im']; a = np.asarray(im)[..., 3] > 0; ys, xs = np.nonzero(a)
            state.update(x=xs.mean() + ctx['left'] + ctx['cam'], y=ys.max() + ctx['top'] + 1, t0=ctx['tick'])
        k = ctx['tick'] - state['t0']
        if k > 18: return False
        x = state['x'] - ctx['cam']; y = state['y'] + sc(k * 0.8)
        depth = sc(8 + k * 1.2); half = sc(4 + k * 1.4)
        c = BONE if k < 11 else DUST
        for i in range(int(depth)):                       # two flanks of the cone
            u = i / depth
            B.put(layer, x - sc(2) - u * half, y + i * 0.9, c); B.put(layer, x + sc(2) + u * half, y + i * 0.9, c)
        B.ring(layer, x, y + depth * 0.9, half + sc(2), sc(2 + k * 0.25), c)
        if k < 12: B.ring(layer, x, y + depth * 0.9, (half + sc(2)) * 0.55, sc(1 + k * 0.15), MINT)
        if k < 6:
            for j in range(-2, 3): B.put(layer, x + sc(j * 2), y + sc(2 + abs(j)), WHITE)
    f.persist = True; f.layer = 'back'
    return f


def impact(column=True, ring_w=60, debris=True):
    state = {}

    def f(ctx, age, layer):
        if not state:
            im = ctx['im']; a = np.asarray(im)[..., 3] > 0; ys, xs = np.nonzero(a[-sci(4):])
            state.update(x=xs.max() + ctx['left'] + ctx['cam'] - sc(3), t0=ctx['tick'])
        k = ctx['tick'] - state['t0']
        if k > 22: return False
        x = state['x'] - ctx['cam']
        B.ring(layer, x, GROUND - 1, sc(6 + k * ring_w / 22), sc(1.5 + k * 0.18), BONE if k < 12 else DUST); B.ring(layer, x, GROUND - 1, sc(4 + k * ring_w / 34), sc(1 + k * 0.1), MINT) if k < 10 else None
        if column and k < 12:
            w = sci(3 + k // 2); h = sci(min(84, 24 + k * 10))
            for yy in range(GROUND - h, GROUND):
                for xx in range(-w - 1, w + 2):
                    c = WHITE if abs(xx) < w - 1 else (MINT if abs(xx) <= w else TEAL)
                    if k > 7 and (xx + yy) % 2: continue
                    B.put(layer, x + xx, yy, c)
        if debris:
            for i in range(9):
                vx = (i % 2 * 2 - 1) * (0.7 + (i * .37) % 1.3); vy = 2.4 + (i * .53) % 2
                px, py = x + sc(vx * k * 1.3), GROUND - sc(vy * k * 1.3 - .23 * (k * 1.3) ** 2)
                if py < GROUND:
                    c = (107, 74, 54, 255) if i % 3 else (142, 154, 160, 255)
                    for d in range(sci(2)): B.put(layer, px + d, py, c)
    f.persist = True; f.layer = 'back'
    return f


def fall_streak():
    def f(ctx, age, layer):
        im = ctx['im']; x = ctx['left'] + im.width / 2
        for i in range(sci(22)):
            for j in (-1, 0, 1):
                if i > sc(14) and j: continue
                B.put(layer, x + sc(j * 2), ctx['top'] - sc(2) - i, WHITE if j == 0 else MINT)
    f.layer = 'back'
    return f


def shove():
    state = {}

    def f(ctx, age, layer):
        if not state:
            P = B.tip_of(ctx['im'], 'right'); state.update(P=(P[0] + ctx['left'] + ctx['cam'], P[1] + ctx['top']), t0=ctx['tick'])
        k = ctx['tick'] - state['t0']
        if k > 12: return False
        x, y = state['P'][0] - ctx['cam'] + sc(2), state['P'][1]
        for j, r in enumerate((sc(7 + k * 2.0), sc(4 + k * 1.5), sc(1 + k * 1.0))):
            if j and k > 9 - 2 * j: continue
            for a in np.linspace(-1.05, 1.05, sci(30)):
                for t in range(sci(2)):
                    B.put(layer, x + np.cos(a) * (r - t), y + np.sin(a) * (r - t) * 1.4, (BONE, MINT, WHITE)[j])
    f.persist = True
    return f


def charge(t_len=6):
    state = {}

    def f(ctx, age, layer):
        if not state:
            P = B.tip_of(ctx['im'], 'right'); state.update(P=(P[0] + ctx['left'], P[1] + ctx['top']), t0=ctx['tick'])
        k = ctx['tick'] - state['t0']
        if k > t_len: return False
        x, y = state['P']; r = sc(12 * (1 - k / t_len) + 2)
        for i in range(6):
            a = i / 6 * 2 * np.pi + k * 0.5
            B.put(layer, x + np.cos(a) * r, y + np.sin(a) * r, CYAN)
        B.put(layer, x, y, WHITE)
    f.persist = True
    return f


def muzzle_and_bolt():
    state = {}

    def f(ctx, age, layer):
        if not state:
            P = B.tip_of(ctx['im'], 'right'); state.update(P=(P[0] + ctx['left'] + ctx['cam'], P[1] + ctx['top']), t0=ctx['tick'])
        k = ctx['tick'] - state['t0']
        if k > 30: return False
        x0, y = state['P'][0] - ctx['cam'], state['P'][1]
        if k < 4:                                         # muzzle flash: cross, white core, cyan rim
            muzzle_cross(layer, x0, y, k)
        bx = x0 + sc(6) + sc(k * 10)                      # bolt: 10 art px per tick (1200 px/s on screen)
        bolt_at(layer, bx, y)
    f.persist = True
    return f


def muzzle_cross(layer, x0, y, k):
    """Muzzle flash k ticks old (0-3): a shrinking cross, white core, cyan rim."""
    L = sci(4)
    for i in range(-L + k, L + 1 - k):
        B.put(layer, x0 + sc(3) + i, y, WHITE); B.put(layer, x0 + sc(3), y + i, CYAN if abs(i) > 1 else WHITE)


def bolt_at(layer, bx, y):
    """The pulse bolt with its head centre at (bx, y): dashed cyan trail, cyan head, white core."""
    for i in range(1, sci(8) + 1): B.put(layer, bx - sc(4) - sc(i * 2), y + (i % 2), CYAN_D)
    rx, ry = sci(4), sci(2)
    for dx in range(-rx, rx + 1):
        for dy in range(-ry, ry + 1):
            if abs(dy) == ry and abs(dx) > sci(2): continue
            B.put(layer, bx + dx, y + dy, WHITE if (abs(dx) < sci(3) and abs(dy) < 1) else CYAN)


# ------------------------------------------------------------------ actions
def rise_steps(key, total, h0, h1, step=2, **kw):
    out = []
    for i in range(0, total, step):
        u = min(1, (i + step) / total); y = h0 + (h1 - h0) * (1 - (1 - u) ** 2)
        out.append(S(key, step, y=y, **kw))
    return out


def fall_steps(key, h0, step=2, g=G_FALL, **kw):
    out, t = [], 0
    while True:
        t += step; y = h0 - 0.5 * g / 2 * (t / 60) ** 2           # art px (screen / 2)
        if y <= 0: break
        out.append(S(key, step, y=y, **kw))
    return out


def run_cycle(key='run16', n=2, v=RUN_V, t=3, dust=True):
    """16 drawings x 3 ticks = 48-tick cycle (8 sprite-gen frames + 8 sprite-gen in-betweens)."""
    out = []
    for c in range(n):
        for i in range(16):
            fx = [dust_at('front', 10, 0.6, 2)] if dust and i in (0, 8) else []
            out.append(S(f'{key}_{i}', t, vx=(v, v), fx=fx, label='move'))
    return out


def ACTIONS():
    A = {}
    A['idle'] = dict(name='Idle (weapon stowed)', steps=idle(2), loop=True)
    A['armed_idle'] = dict(name='Armed idle', steps=idle(2, armed=True), loop=True)
    for rk, nm in (('run16', 'Run'),):
        A['run'] = dict(name=f'{nm}: start → loop → stop', follow=True, steps=(
            idle(1, 4)[:4]
            + [S('run_start_0', 4, (0, 180), label='prep'), S('run_start_1', 4, (180, 380), label='prep'),
               S('run_start_2', 4, (380, RUN_V), label='prep')]
            + run_cycle(rk, 3)
            + [S('run_stop_0', 4, (RUN_V, 300), fx=[dust_at('front', 14, 1.2)], label='rec'), S('run_stop_1', 4, (300, 90), label='rec'),
               S('run_stop_2', 5, (90, 0), label='rec'), S('run_stop_3', 6, label='rec')]
            + idle(1, 6)[:6]))
        A['run_loop'] = dict(name=f'{nm} loop (in place, 16 drawings)', steps=run_cycle(rk, 1, v=0, dust=False), loop=True)
    A['turn'] = dict(name='Turn', follow=True, steps=(
        run_cycle('run16', 1) + [S('turn_0', 5, (RUN_V, 120), fx=[dust_at('front', 14, 1.0)], label='prep'),
                               S('turn_1', 5, (120, -200), label='prep')]
        + [dict(s, flip=True, vx=(-RUN_V, -RUN_V)) for s in run_cycle('run16', 1, dust=False)]))
    A['crouch'] = dict(name='Crouch', guides=[(0.67, '')], steps=(
        idle(1, 4)[:4] + [S('crouch_0', 3, label='prep'), S('crouch_1', 40, label='hold'), S('crouch_0', 3, label='rec')] + idle(1, 4)[:4]))
    A['slide'] = dict(name='Slide (dodge)', follow=True, guides=[(0.6, '')], steps=(
        run_cycle('run16', 1)
        + [S('slide_0', 5, (RUN_V, 820), label='prep'), S('slide_1', 10, (820, 760), fx=[trail()], label='act'),
           S('slide_2', 8, (760, 480), fx=[trail()], label='act'), S('slide_2', 8, (480, 160), fx=[trail()], label='rec'),
           S('slide_3', 7, (160, 40), label='rec'), S('slide_4', 8, (40, 0), label='rec')] + idle(1, 4)[:5]))
    jump_up = [S('jump_0', 3, y=4, fx=[dust_at('feet', 12, 0.8)], label='prep')] + rise_steps('jump_1', 18, 4, G_RISE, label='move')
    A['jump'] = dict(name='Jump', guides=[(0.9, '')], steps=(
        idle(1, 4)[:3] + jump_up + [S('jump_2', 8, y=G_RISE - 2, label='hold')]
        + fall_steps('jump_3', G_RISE - 2, label='move') + [S('jump_4', 6, fx=[dust_at('feet', 12, 0.8)], label='rec')] + idle(1, 4)[:4]))
    dj_top = G_RISE + 53
    A['double_jump'] = dict(name='Double jump', guides=[(0.9, ''), (1.5, '')], steps=(
        idle(1, 4)[:3] + jump_up
        + [S('double_jump_0', 5, y=G_RISE + 14, fx=[cone()], label='act')]
        + rise_steps('double_jump_1', 8, G_RISE + 14, dj_top, label='move')
        + [S('double_jump_2', 6, y=dj_top - 2, label='hold')]
        + fall_steps('double_jump_3', dj_top - 2, label='move') + [S('jump_4', 6, fx=[dust_at('feet', 12, 0.8)], label='rec')] + idle(1, 4)[:4]))
    A['heavy_land'] = dict(name='Heavy landing', steps=(
        fall_steps('jump_3', 180, label='move')
        + [S('heavy_land_0', 2, fx=[impact(column=False, ring_w=52, debris=False), dust_at('feet', 20, 1.8, 3)], shake=1, label='act'),
           S('heavy_land_0', 2, shake=-1, label='act'), S('heavy_land_0', 12, label='hold'),
           S('heavy_land_1', 8, label='rec'), S('heavy_land_2', 8, label='rec')] + idle(1, 4)[:5]))
    A['combo'] = dict(name='Three-hit combo: draw slash → horizontal slash → thrust → armed idle → stow', steps=(
        idle(1, 4)[:4]
        + [S('draw_slash_0', 5, label='prep'), S('draw_slash_1', 4, label='prep'), S('draw_slash_2', 3, (0, 120), label='prep'),
           S('draw_slash_3', 5, (120, 40), fx=[swing('left', 'right', 'ccw', 12), dust_at('back', 12, 0.8)], label='act'),
           S('draw_slash_4', 6, label='rec'), S('draw_slash_5', 5, label='rec'),
           S('slash2a_0', 4, label='prep'), S('slash2a_1', 6, label='prep'), S('slash2a_2', 3, (0, 100), label='prep'),
           S('slash2a_3', 6, (100, 20), fx=[swing('left', 'right', 'ccw', 9, flat=6)], label='act'),
           S('slash2b_0', 5, label='rec'), S('slash2b_1', 6, label='rec'), S('slash2b_2', 4, label='rec'),
           S('thrust3_0', 10, label='prep'), S('thrust3_1', 3, (0, 260), label='prep'),
           S('thrust3_2', 6, (260, 60), fx=[thrust_streak(78, 6), dust_at('back', 14, 1.0)], shake=1, label='act'),
           S('thrust3_3', 10, label='rec'), S('thrust3_4', 7, label='rec'), S('thrust3_5', 10, label='rec')]
        + [S(f'armed_b{i:02d}', 10, label='hold') for i in range(6)]
        + [S('stow_0', 4, label='rec'), S('stow_1', 5, label='rec'), S('stow_2', 5, label='rec'), S('stow_3', 4, label='rec'),
           S('stow_4', 4, label='rec')] + idle(1, 4)[:6]))
    if B.SET == 'final' and BH == 120:
        # CODEX_TASK_combo-integration-2026-11-04.md: approved drawings and holds.
        # The c6 tails belong to unchained clips; the game chains before they start.
        # vx is applied by retime_final, so movement lands only on drawing changes.
        old_combo = A['combo']['steps']
        stow_at = next(i for i, st in enumerate(old_combo) if st['key'] == 'stow_0')
        A['combo'] = dict(name='Three-hit combo: diagonal slash → horizontal slash → overhead chop → armed idle → stow', steps=(
            idle(1, 4)[:4]
            + [S('combo_a1', 4, label='prep'), S('combo_a2', 2, label='prep'), S('combo_a3', 3, label='prep'),
               S('combo_a4', 4, fx=[swing(thick=8, arc=(40, 40, 45, -135, 1))], label='act'),
               S('combo_a5', 3, label='rec'), S('combo_a6', 3, label='rec'), S('combo_h1a', 7, label='hold'), S('combo_c6', 5, label='rec'),
               S('combo_b2', 3, label='prep'), S('combo_b3', 2, label='prep'),
               S('combo_b4', 2, fx=[swing(thick=7, arc=(80, 80, 180, 0, .18))], label='act'),
               S('combo_b5', 2, label='act'), S('combo_b6', 3, label='rec'), S('combo_h2a', 7, label='hold'), S('combo_c6', 5, label='rec'),
               S('combo_t2', 3, label='prep'), S('combo_t3', 3, label='prep'), S('combo_t4', 6, label='prep'),
               S('combo_c2', 4, label='prep'), S('combo_c3', 2, label='prep'),
               S('combo_c4', 6, fx=[swing(thick=10, arc=(35, 35, 90, -90, 1.8)), dust_at('blade', 18, 1.3, 3)], shake=1, label='act'),
               S('combo_c5', 8, label='rec'), S('combo_c6', 9, label='rec')]
            + [S(f'armed_b{i:02d}', 10, label='hold') for i in range(6)] + old_combo[stow_at:]))
    A['air_slash'] = dict(name='Air slash', guides=[(0.9, '')], steps=(
        idle(1, 4)[:3] + jump_up
        + [S('air_slash_0', 4, y=G_RISE, label='prep'),
           S('air_slash_1', 7, y=G_RISE, fx=[swing('left', 'right', 'ccw', 9, flat=4)], label='act'),
           S('air_slash_2', 6, y=G_RISE - 2, label='rec'), S('air_slash_3', 5, y=G_RISE - 5, label='rec')]
        + fall_steps('jump_3', G_RISE - 5, label='move') + [S('jump_4', 6, fx=[dust_at('feet', 12, 0.8)], label='rec')] + idle(1, 4)[:4]))
    A['plunge'] = dict(name='Plunge', guides=[(0.9, '')], steps=(
        idle(1, 4)[:3] + jump_up
        + [S('plunge_0', 8, y=G_RISE + 6, label='prep')]
        + [S('plunge_1', 2, y=max(0, G_RISE + 6 - 25 * (i + 1)), fx=[fall_streak()], label='act') for i in range(4) if G_RISE + 6 - 25 * (i + 1) > 0]
        + [S('plunge_2', 2, fx=[impact(), dust_at('feet', 18, 1.8, 3)], shake=1, label='act'), S('plunge_2', 2, shake=-1, label='act'),
           S('plunge_2', 10, label='hold'), S('plunge_3', 12, label='rec')] + idle(1, 4)[:6]))
    A['push'] = dict(name='Push (bracer)', steps=(
        idle(1, 4)[:4] + [S('push_0', 5, label='prep'), S('push_1', 4, (0, 220), fx=[shove()], label='act'),
                          S('push_2', 8, (220, 0), label='rec'), S('push_3', 8, label='rec')] + idle(1, 4)[:6]))
    A['pulse'] = dict(name='Pulse (bracer)', steps=(
        idle(1, 4)[:4] + [S('pulse_0', 4, label='prep'), S('pulse_1', 6, fx=[charge(6)], label='prep'),
                          S('pulse_2', 3, fx=[muzzle_and_bolt()], label='act'), S('pulse_3', 8, label='rec'),
                          S('pulse_4', 8, label='rec')] + idle(1, 4)[:6]))
    A['hurt'] = dict(name='Hurt', steps=(
        idle(1, 4)[:4] + [S('hurt_0', 2, flash=True, label='act'), S('hurt_0', 2, (0, -320), label='act'),
                          S('hurt_1', 8, (-320, 0), label='rec'), S('hurt_2', 6, label='rec')] + idle(1, 4)[:6]))
    A['death'] = dict(name='Death', steps=(
        idle(1, 4)[:3] + [S('hurt_0', 2, flash=True, label='act'), S('death_0', 9, (0, -160), label='act'),
                          S('death_1', 13, (-160, 0), label='rec'), S('death_2', 15, (0, 40), label='rec'), S('death_3', 12, (40, 60), label='rec'),
                          S('death_4', 16, (60, 0), fx=[dust_at('feet', 22, 1.4, 3)], label='rec'), S('death_5', 70, label='hold')]))
    A['interact'] = dict(name='Interact (terminal)', steps=(
        idle(1, 4)[:4] + [S('interact_0', 6, label='prep'), S('interact_1', 20, label='hold'), S('interact_2', 20, label='hold'),
                          S('interact_1', 20, label='hold'), S('interact_0', 6, label='rec')] + idle(1, 4)[:4]))
    # 2026-10-27 reactions to enemies (design/gdd/enemies.md rule 9, C2 Bulwark): pinned by a hound and the push-off
    # (pinned_* = the final_pin/ row); a strike bouncing off the Bulwark's shield and its bash knocking him down reuse v6 drawings.
    A['pin'] = dict(name='Pinned → push free', steps=(
        idle(1, 4)[:3] + [S('pinned_0', 12, label='hold'), S('pinned_1', 12, label='hold')] * 2
        + [S('pinned_2', 6, fx=[shove()], label='act'), S('heavy_land_1', 7, label='rec'), S('heavy_land_2', 7, label='rec')]
        + idle(1, 4)[:4]))
    A['deflect'] = dict(name='Recoil off shield', steps=(
        [S(f'armed_b{i:02d}', 4, label='hold') for i in range(3)]
        + [S('hurt_1', 6, (-180, -60), label='rec'), S('hurt_2', 10, (-60, 0), label='rec')]
        + [S(f'armed_b{i:02d}', 6, label='hold') for i in range(3, 6)]))
    if B.SET == 'final' and BH == 120:
        A['deflect']['steps'][3:5] = [
            S('deflect_' + key, ticks, label='rec')
            for key, ticks in zip(('d1', 'd2', 'd3', 'd4', 'd5'), (3, 5, 5, 6, 7))]
    A['knockdown'] = dict(name='Shield knockdown', steps=(
        idle(1, 4)[:3] + [S('hurt_0', 2, (0, -240), flash=True, label='act'), S('death_0', 8, (-300, -60), label='act'),
                          S('death_1', 8, (-60, 0), label='rec'), S('death_2', 14, label='rec'), S('heavy_land_1', 8, label='rec'),
                          S('heavy_land_2', 8, label='rec')] + idle(1, 4)[:4]))
    # 2026-10-28 shot reaction (design/quick-specs/elias-shot-reaction-2026-10-28.md; final_shot/ rows, 120 px set only).
    # Ground: 300 -> 200 -> 0 canvas px/s over ticks 0-14 (vx here in the 88 unit: canvas px/s at 120 = sc(vx) / 2).
    rows = HERE / 'final_shot' / 'rows' / 'frames'
    if SC != 1 and (rows / 'shot_hit').exists():
        A['shot'] = dict(name='Shot (ground)', steps=(
            idle(1, 4)[:3] + [S('shot_hit_0', 2, (-440, -400), flash=True, label='act'), S('shot_hit_0', 4, (-400, -293), label='act'),
                              S('shot_hit_1', 8, (-293, 0), label='rec'), S('shot_hit_2', 8, label='rec')] + idle(1, 4)[:4]))
    if SC != 1 and (rows / 'shot_hit_air').exists():   # in the game the air knockback is physics; vx/y here are the preview
        A['shot_air'] = dict(name='Shot (air)', guides=[(0.9, '')], steps=(
            idle(1, 4)[:3] + jump_up
            + [S('shot_hit_air_0', 2, (-381, -360), y=G_RISE, flash=True, label='act'), S('shot_hit_air_0', 4, (-360, -300), y=G_RISE + 3, label='act'),
               S('shot_hit_air_1', 8, (-300, -200), y=G_RISE + 4, label='rec'), S('shot_hit_air_2', 6, (-200, -150), y=G_RISE + 2, label='rec')]
            + fall_steps('jump_3', G_RISE + 2, label='move') + [S('jump_4', 6, fx=[dust_at('feet', 12, 0.8)], label='rec')] + idle(1, 4)[:4]))
    # 2026-10-28 Arc paralysis (design/quick-specs/hound-interaction-pass-2026-10-28.md G1; final_shock/ row, 120 px set only):
    # the jolt goes back ~20 px (-300 -> -100 canvas px/s over ticks 0-5), the two tremble drawings swap every 3 ticks
    # for 30 ticks, then the hurt's last drawing for 6. 42 ticks; cancel_from 36 (the 0.6 s paralysis) in retime_final.py.
    shock = HERE / 'final_shock' / 'rows' / 'frames' / 'shocked'
    if SC != 1 and shock.exists():
        A['shock'] = dict(name='Electric stun', steps=(
            idle(1, 4)[:3] + [S('shocked_0', 2, (-440, -342), flash=True, label='act'), S('shocked_0', 4, (-342, -147), label='act')]
            + [S(f'shocked_{1 + i % 2}', 3, label='hold') for i in range(10)] + [S('hurt_2', 6, label='rec')] + idle(1, 4)[:4]))
    if SC != 1:                                        # another body height: speeds and heights in art px scale with it
        for act in A.values():                           # (new step dicts: one dict can sit in several actions)
            act['steps'] = [dict(st, vx=tuple(sc(v) for v in st['vx']), y=sc(st['y'])) for st in act['steps']]
    return A


if __name__ == '__main__':
    only = [a for a in sys.argv[1:] if not a.startswith('--')]; meta_t = {}
    meta = {}
    for name, act in ACTIONS().items():
        if only and name not in only: continue
        frames, durs, labels = B.render(act)
        B.save_gif(name, frames, durs); B.save_sheet(name, frames)
        if '--ticks' in sys.argv and act.get('follow'):        # per-tick preview: smooth camera, as in the game
            tf, td, tl = B.render_ticks(act); B.save_grid(name, tf)
            meta_t[name] = dict(durs=td, labels=tl, cols=16, frames=len(tf))
        meta[name] = dict(name=act['name'], durs=durs, labels=labels, ticks=int(sum(durs)), loop=act.get('loop', False))
        print(f'{name:14s} {len(frames):3d} drawings {sum(durs):4d} ticks')
    old = json.load(open(B.OUT / 'actions.json', encoding='utf-8')) if (B.OUT / 'actions.json').exists() else {}
    old.update(meta); json.dump(old, open(B.OUT / 'actions.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
    if meta_t: json.dump(meta_t, open(B.OUT / 'actions_ticks.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
