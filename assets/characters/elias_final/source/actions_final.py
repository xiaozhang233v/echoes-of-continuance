"""final timelines (2026-10-08; built as v13): the v6 actions (actions.py, unchanged) made smoother without changing a
single v6 drawing:
1. every 16-drawing run block -> the 48-drawing run of inbetween_final.py: one drawing per 60 Hz tick, the same
   48-tick cycle, speed, dust (at the two contacts, drawings 0 and 24 = v6 drawings 0 and 8) and facing;
2. in-between drawings (final_tweens/, see its readme.md) at the changes of pose: the last ticks of the pose before (or the
   first ticks of the pose after, when the pose before is an active frame or a 1-tick run drawing) show the in-betweens
   instead. A pose gives up at most a third of its ticks (<= 4) and keeps >= 2: 1 spare tick -> the middle frame,
   2-3 -> the 1/3 and 2/3 frames (1 tick each), 4 -> the same (2 ticks each). Positions, heights, speeds and effects of
   those ticks stay as they were; no in-between leads into an active frame (hits stay snaps); totals are unchanged.
Run with ELIAS_SET=final."""
import json, os, sys
from pathlib import Path
HERE = Path(__file__).parent; sys.path.insert(0, str(HERE))
os.environ.setdefault('ELIAS_SET', 'final')
import build_all as B, actions as AC
from actions import S, dust_at, RUN_V
MADE = json.load(open(HERE / 'final_tweens' / 'made.json'))      # transition -> [middle, 1/3, 2/3] drawing keys


def run_cycle48(n=1, v=RUN_V, dust=True, flip=False):
    """48 drawings x 1 tick = the v6 48-tick cycle (16 v6 drawings + 32 in-betweens)."""
    out = []
    for c in range(n):
        for i in range(48):
            fx = [dust_at('front', 10, 0.6, 2)] if dust and i in (0, 24) else []
            st = S(f'run48_{i}', 1, vx=(v, v), fx=fx, label='move')
            if flip: st['flip'] = True
            out.append(st)
    return out


def swap_run(steps):
    """Every 16-drawing v6 run block -> one 48-drawing block with the same velocity, dust and facing."""
    out, i = [], 0
    while i < len(steps):
        st = steps[i]
        if st['key'] == 'run16_0' and i + 15 < len(steps) and steps[i + 15]['key'] == 'run16_15':
            out += run_cycle48(1, v=st['vx'][0], dust=bool(st['fx']), flip=st.get('flip', False)); i += 16
        else:
            out.append(st); i += 1
    return out


def norm(k):
    return 'idle' if k.startswith('idle_b') else 'armed' if k.startswith('armed_b') else k


def ticks_of(st):
    """One entry per tick: key, height, label, facing, the speed at the tick's start and end, first-tick extras."""
    out = []; v0, v1 = st.get('vx', (0, 0)); T = st['t']
    extra = {k: st[k] for k in ('fx', 'shake', 'flash') if st.get(k)}
    for k in range(T):
        out.append(dict(key=st['key'], y=st.get('y', 0), label=st.get('label', ''), flip=st.get('flip', False),
                        va=v0 + (v1 - v0) * k / T, vb=v0 + (v1 - v0) * (k + 1) / T, extra=extra if k == 0 else {}, sid=id(st)))
    return out


def merge(ticks):
    """Ticks back into steps: consecutive ticks of one original step showing one drawing become one step again."""
    steps = []
    for t in ticks:
        s = steps[-1] if steps else None
        if s and s['_sid'] == t['sid'] and s['key'] == t['key'] and not t['extra']:
            s['t'] += 1; s['vx'] = (s['vx'][0], t['vb'])
        else:
            st = dict(key=t['key'], t=1, vx=(t['va'], t['vb']), y=t['y'], fx=list(t['extra'].get('fx', [])), label=t['label'], _sid=t['sid'])
            if t['flip']: st['flip'] = True
            for k in ('shake', 'flash'):
                if t['extra'].get(k): st[k] = t['extra'][k]
            steps.append(st)
    for s in steps: s.pop('_sid')
    return steps


def insert(steps, made=MADE):
    ticks = [t for st in steps for t in ticks_of(st)]; n = len(ticks)

    def span(j, key, direction):
        out = []
        while 0 <= j < n and norm(ticks[j]['key']) == key: out.append(j); j += direction
        return out
    orig, j = {}, 0                                                   # length of the pose run each tick belongs to
    while j < n:
        sp = span(j, norm(ticks[j]['key']), 1)
        for x in sp: orig[x] = len(sp)
        j = sp[-1] + 1
    i = 0
    while i < n - 1:
        a, b = ticks[i], ticks[i + 1]; ka, kb = norm(a['key']), norm(b['key'])
        if ka == kb or (ka.startswith('run48_') and kb.startswith('run48_')) or a['key'].startswith('tw_') or b['key'].startswith('tw_'):
            i += 1; continue
        nm = f'{ka}__{kb}' + ('__flip' if a['flip'] != b['flip'] else '')
        if nm not in made or (b['label'] == 'act' and a['label'] != 'act'): i += 1; continue
        keys = made[nm]; choice = None
        for side in (('before', 'after') if a['label'] != 'act' else ('after',)):
            if side == 'after' and b['label'] == 'act': continue
            pool = list(reversed(span(i, ka, -1))) if side == 'before' else span(i + 1, kb, 1)
            budget = min(4, (orig[pool[0]] if pool else 0) // 3, len(pool) - 2)
            if budget >= 1: choice = (side, pool, budget); break
        if not choice: i += 1; continue
        side, pool, budget = choice
        seq = [keys[0]] if budget == 1 or len(keys) == 1 else [k for k in keys[1:3] for _ in range(2 if budget >= 4 else 1)]
        for t_i, k in zip(pool[-len(seq):] if side == 'before' else pool[:len(seq)], seq):
            ticks[t_i] = dict(ticks[t_i], key=k, flip=a['flip'])     # drawn in the facing of the pose before
        i += 1
    return merge(ticks)


def ACTIONS():
    A = AC.ACTIONS()
    for name, act in A.items():
        act['steps'] = insert(swap_run(act['steps']))
        act['name'] = act['name'] + ' (final)'
    A['run_loop']['name'] = 'Run loop (in place, 48 drawings) (final)'
    return A


if __name__ == '__main__':
    only = [a for a in sys.argv[1:] if not a.startswith('--')]; meta_t = {}; meta = {}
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
