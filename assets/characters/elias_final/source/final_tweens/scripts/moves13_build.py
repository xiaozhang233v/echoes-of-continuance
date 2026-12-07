"""Other moves, phase 2: in-between drawings per transition (mv/decisions.json: middle frame from RIFE, a v7 codex tween
or a new codex drawing; thirds from RIFE between the middle frame and the drawing either side, or none), pixelated the
v6 way at A's scale, anchored like register.py (torso for torso-anchored rows, else the rear heel), and put into the
v13 timelines tick by tick: the last ticks of the pose before (the first ticks of the pose after, when the pose before is
an active frame) show the in-betweens instead; positions, heights, speeds and effects of those ticks stay as they were.
Then every action is rendered next to v6 at game speed (60 fps MP4).
Usage: python moves13_build.py [frames|timelines|video] ..."""
import os, sys, io, json, shutil, contextlib, subprocess, numpy as np
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import moves13 as M
B, PR, AV = M.B, M.PR, M.AV
SRC = M.SRC; D = M.D; MV = M.MV; OUTM = D / 'out13m'; FR = OUTM / 'frames'
V7 = SRC / 'tweens_v7'; FF = M.SPRITE_GEN_ROOT / '.tools' / 'bin' / ('ffmpeg.exe' if os.name == 'nt' else 'ffmpeg')
with contextlib.redirect_stdout(io.StringIO()):
    import register as RG
DOFF = 8.3


def tw_keys(nm, thirds):
    return [f'tw13_{nm}_1', f'tw13_{nm}_2'] if thirds else [f'tw13_{nm}_m']


def anchor(px, a_key):
    al = px[..., 3] > 0; h = al.shape[0]
    if a_key.startswith(RG.TORSO) or a_key.startswith('run48_'):
        band = al[int(h * .15):int(h * .5)]; return float(np.nonzero(band)[1].mean()) - DOFF
    ys, xs = np.nonzero(al[-3:]); return float(xs.min()) + 3.0


def build_frames(dec):
    from sprite_gen.video.rife import Rife
    R = Rife(); idx = json.load(open(MV / 'index.json'))
    if FR.exists(): shutil.rmtree(FR)
    shutil.copytree(SRC / 'out_v13' / 'frames', FR); A = json.load(open(FR / 'anchors.json')); made = {}
    v7 = json.load(open(V7 / 'index.json'))
    for nm, d in dec.items():
        tr = idx[nm]; a, b, s = M.pair(tr)
        if d['mid'] == 'rife': m = np.asarray(Image.open(MV / f'{nm}_m.png').convert('RGBA'))
        elif d['mid'].startswith('v7:'):
            n7 = d['mid'][3:]; m = M.place(np.asarray(Image.open(V7 / f'{n7}.png').convert('RGBA')), v7[n7]['scale'], s)
        else: m = np.asarray(Image.open(MV / f'{nm}_codex.png').convert('RGBA'))
        frames = {f'tw13_{nm}_m': m}
        if d['thirds']:
            for k, (x, y, t) in ((f'tw13_{nm}_1', (a, m, 2 / 3)), (f'tw13_{nm}_2', (m, b, 1 / 3))):
                done = MV / f'{k}.png'                                # resumable: a frame made earlier is reused
                frames[k] = np.asarray(Image.open(done).convert('RGBA')) if done.exists() else M.rife_crop(R, x, y, t)
        for k, hr in frames.items():
            Image.fromarray(hr).save(MV / f'{k}.png'); px = M.pixel(hr, s); Image.fromarray(px).save(FR / f'{k}.png')
            A[k] = {'ax': round(anchor(px, tr['a']), 1), 'lift': 0.0}
        made[nm] = list(frames)
    json.dump(A, open(FR / 'anchors.json', 'w'), indent=1); json.dump(made, open(MV / 'made.json', 'w'), indent=1)
    print('in-between drawings made:', sum(len(v) for v in made.values()), 'for', len(made), 'transitions')


def ticks_of(st):
    """One entry per tick: (key, y, label, flip, va, vb, first-tick extras, original step id)."""
    out = []; v0, v1 = st.get('vx', (0, 0)); T = st['t']
    extra = {k: st[k] for k in ('fx', 'shake', 'flash') if st.get(k)}
    for k in range(T):
        out.append(dict(key=st['key'], y=st.get('y', 0), label=st.get('label', ''), flip=st.get('flip', False),
                        va=v0 + (v1 - v0) * k / T, vb=v0 + (v1 - v0) * (k + 1) / T, extra=extra if k == 0 else {}, sid=id(st)))
    return out


def merge(ticks):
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


def insert(steps, made):
    """made[name] = [middle, 1/3, 2/3] keys (or [middle]). A pose gives up at most a third of its own ticks (<= 4) and
    always keeps 2; 1 spare tick -> the middle frame, 2-3 -> the thirds (1 tick each), 4 -> the thirds (2 ticks each).
    The pose before gives the ticks; when it cannot (an active frame, or a 1-tick run drawing), the pose after does."""
    ticks = [t for st in steps for t in ticks_of(st)]; n = len(ticks); used = []
    def span(j, key, direction):
        out = []
        while 0 <= j < n and M.norm(ticks[j]['key']) == key: out.append(j); j += direction
        return out
    orig = {}                                                          # original length of the pose run each tick belongs to
    j = 0
    while j < n:
        sp = span(j, M.norm(ticks[j]['key']), 1)
        for x in sp: orig[x] = len(sp)
        j = sp[-1] + 1
    i = 0
    while i < n - 1:
        a, b = ticks[i], ticks[i + 1]; ka, kb = M.norm(a['key']), M.norm(b['key'])
        if ka == kb or (ka.startswith('run48_') and kb.startswith('run48_')) or a['key'].startswith('tw13_') or b['key'].startswith('tw13_'):
            i += 1; continue
        nm = f'{ka}__{kb}' + ('__flip' if a['flip'] != b['flip'] else '')
        if nm not in made or (b['label'] == 'act' and a['label'] != 'act'): i += 1; continue
        keys = made[nm]; choice = None
        for side in (('before', 'after') if a['label'] != 'act' else ('after',)):
            if side == 'after' and b['label'] == 'act': continue
            pool = list(reversed(span(i, ka, -1))) if side == 'before' else span(i + 1, kb, 1)
            o = orig[pool[0]] if pool else 0
            budget = min(4, o // 3, len(pool) - 2)
            if budget >= 1: choice = (side, pool, budget); break
        if not choice: i += 1; continue
        side, pool, budget = choice
        if budget == 1 or len(keys) == 1: seq = [keys[0]]
        else: seq = [k for k in keys[1:3] for _ in range(2 if budget >= 4 else 1)]
        tgt = pool[-len(seq):] if side == 'before' else pool[:len(seq)]
        for t_i, k in zip(tgt, seq):
            ticks[t_i] = dict(ticks[t_i], key=k, flip=a['flip'])     # drawn in A's facing
        used.append(nm); i += 1
    return merge(ticks), used


def timelines():
    made = json.load(open(MV / 'made.json')); A = AV.ACTIONS(); out = {}
    for name, act in A.items():
        act['steps'], used = insert(act['steps'], made); out[name] = (act, used)
    return out


def render_ticks(act):
    frames, durs, _ = B.render(act); seq = []
    for f, d in zip(frames, durs): seq += [f] * d
    return seq


def video(names=None):
    import actions as AC
    v13 = timelines()
    with contextlib.redirect_stdout(io.StringIO()):
        A6 = AC.ACTIONS()
    font = ImageFont.truetype('C:/Windows/Fonts/msyh.ttc', 18); (D / 'videos').mkdir(exist_ok=True); report = {}
    for name, (act, used) in v13.items():
        if names and name not in names: continue
        B.OUT = SRC / 'out'; B.ANCHORS = {}; t6 = render_ticks(A6[name])
        B.OUT = OUTM; B.ANCHORS = {}; t13 = render_ticks(act)
        n = max(len(t6), len(t13)); Z = 3; w, h = t6[0].width * Z, t6[0].height * Z
        tmp = D / 'videos' / '_f'; shutil.rmtree(tmp, ignore_errors=True); tmp.mkdir()
        for k in range(n):
            fr = Image.new('RGB', (w * 2 + 16, h + 32), (25, 25, 25)); d = ImageDraw.Draw(fr)
            for j, (lab, seq) in enumerate((('v6 original', t6), ('v13 interpolated', t13))):
                fr.paste(seq[min(k, len(seq) - 1)].resize((w, h), Image.NEAREST), (j * (w + 16), 32)); d.text((j * (w + 16) + 6, 4), f'{lab}  {name}', fill=(235, 235, 235), font=font)
            fr.save(tmp / f'{k:04d}.png')
        subprocess.run([FF, '-y', '-loglevel', 'error', '-framerate', '60', '-i', str(tmp / '%04d.png'), '-c:v', 'libx264', '-pix_fmt', 'yuv420p',
                        '-crf', '14', '-vf', 'pad=ceil(iw/2)*2:ceil(ih/2)*2', str(D / 'videos' / f'{name}.mp4')], check=True)
        shutil.rmtree(tmp, ignore_errors=True)
        report[name] = dict(ticks_v6=len(t6), ticks_v13=len(t13), transitions=sorted(set(used)))
        print(f'{name:12s} ticks v6 {len(t6)} v13 {len(t13)}  in-betweened transitions {len(set(used))}', flush=True)
    json.dump(report, open(D / 'videos' / 'report.json', 'w'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    what = sys.argv[1]
    if what == 'frames': build_frames(json.load(open(MV / 'decisions.json')))
    elif what == 'video': video(sys.argv[2:] or None)
