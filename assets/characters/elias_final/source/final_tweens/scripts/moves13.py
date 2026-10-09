"""Other moves, phase 1: every transition between two different drawings in the v13 timelines (actions_v13.ACTIONS),
except the run cycle's own drawings and snaps into an active frame (label 'act': the hit stays a snap). For each one a
RIFE middle frame on the high-res drawings: both brought to A's source scale (B mirrored when the facing flips), torso on
the centre line, feet on the ground line. Writes mv/<name>_m.png, mv/index.json (A, B, scales, uses) and review sheets.
Shared helpers are imported by phase 2 (moves13_build.py)."""
import os, sys, io, json, contextlib, numpy as np
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
os.environ['ELIAS_SET'] = 'v13'
SRC = Path(r'C:/Users/jstzl/Desktop/echoes-of-continuance-main/art/character_2d/elias/source'); sys.path.insert(0, str(SRC))
sys.path.insert(0, r'C:/Users/jstzl/.claude/skills/sprite-gen')
with contextlib.redirect_stdout(io.StringIO()):
    import build_all as B, pix_rows as PR, actions_v13 as AV
D = Path(__file__).parent; MV = D / 'mv'; MV.mkdir(exist_ok=True)
PAL = Image.open(D / 'pal_v6.png'); CW, CH = 1400, 1300; GL = 1250                 # working canvas and ground line


def norm(k):
    return 'idle' if k.startswith('idle_b') else 'armed' if k.startswith('armed_b') else k


def transitions():
    A = AV.ACTIONS(); out = {}
    for name, act in A.items():
        st = act['steps']
        for a, b in zip(st, st[1:]):
            ka, kb = norm(a['key']), norm(b['key'])
            if ka == kb or (ka.startswith('run48_') and kb.startswith('run48_')): continue
            if b.get('label') == 'act' and a.get('label') != 'act': continue                  # a snap into the hit
            flip = bool(a.get('flip')) != bool(b.get('flip'))
            nm = f'{ka}__{kb}' + ('__flip' if flip else '')
            out.setdefault(nm, dict(a=ka, b=kb, flip=flip, uses=[]))['uses'].append(name)
    return out


_cache = {}
def source(key):
    """(high-res RGBA cropped to the figure, its source scale)"""
    if not _cache:
        with contextlib.redirect_stdout(io.StringIO()):
            fr, sc = B.load_rows()
        for k, (f, s) in B.still_frames().items(): fr[k], sc[k] = f, s
        _cache['f'], _cache['s'] = fr, sc
    fr, sc = _cache['f'], _cache['s']
    if key in ('idle', 'armed'):
        a = fr[key][0]; s = sc[key]
    else:
        st, i = key.rsplit('_', 1); a = fr[st][int(i)]; s = sc[st]
    ys, xs = np.nonzero(a[..., 3] > 0); a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]   # tight; place() scales and seats it
    return a, s


def torso_x(a):
    al = a[..., 3] > 127; ys, xs = np.nonzero(al); top, h = ys.min(), ys.max() - ys.min()
    return float(np.nonzero(al[top + int(.15 * h):top + int(.5 * h)])[1].mean())


def place(a, scale_from, scale_to):
    """Resize a drawing from one source scale to another, then torso on the centre line and lowest pixel on the ground line."""
    im = Image.fromarray(a); ys, xs = np.nonzero(a[..., 3] > 0); im = im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    if abs(scale_from - scale_to) > 1e-6:
        r = scale_to / scale_from; im = im.resize((max(1, round(im.width * r)), max(1, round(im.height * r))), Image.LANCZOS)
    c = Image.new('RGBA', (CW, CH)); c.alpha_composite(im, ((CW - im.width) // 2, GL + 1 - im.height)); c = np.asarray(c)
    dx = int(round(CW / 2 - torso_x(c))); out = np.zeros_like(c)
    if dx > 0: out[:, dx:] = c[:, :CW - dx]
    elif dx < 0: out[:, :dx] = c[:, -dx:]
    else: out = c
    return out


def pair(tr):
    a, sa = source(tr['a']); b, sb = source(tr['b']); s = min(sa, sb)          # only ever shrink
    if tr['flip']: b = b[:, ::-1].copy()
    return place(a, sa, s), place(b, sb, s), s


def rife_crop(R, a, b, t):
    """RIFE on the pair's common box only (the working canvas is large), pasted back on the canvas."""
    al = (a[..., 3] > 0) | (b[..., 3] > 0); ys, xs = np.nonzero(al)
    x0, y0 = max(0, xs.min() - 32), max(0, ys.min() - 32); x1, y1 = min(CW, xs.max() + 33), min(CH, ys.max() + 33)
    m = np.asarray(R(Image.fromarray(a[y0:y1, x0:x1]), Image.fromarray(b[y0:y1, x0:x1]), t).convert('RGBA'))
    out = np.zeros_like(a); out[y0:y1, x0:x1] = m; return out


def pixel(a, scale):
    p = PR.pixel(*PR.down(a, 1 / (scale * B.K)), PAL); ys, xs = np.nonzero(p[..., 3]); return p[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def semi(a):
    al = a[..., 3]; return float(((al > 0) & (al < 200)).sum() / max(1, (al > 0).sum()))


if __name__ == '__main__':
    from sprite_gen.video.rife import Rife
    R = Rife(); T = transitions(); idx = {}; fnt = ImageFont.truetype('C:/Windows/Fonts/arial.ttf', 14); tiles = []
    for nm, tr in T.items():
        A, Bm, s = pair(tr)
        m = rife_crop(R, A, Bm, 0.5); Image.fromarray(m).save(MV / f'{nm}_m.png')
        sm = semi(m) - (semi(A) + semi(Bm)) / 2
        idx[nm] = dict(tr, scale=s, smear=round(sm, 3))
        Z = 3; row = []
        for lab, im in ((tr['a'], A), (f'RIFE {sm:+.3f}', m), (tr['b'] + (' (flip)' if tr['flip'] else ''), Bm)):
            p = Image.fromarray(pixel(im, s)); c = Image.new('RGB', (90, 100), (52, 61, 72)); c.paste(p, ((90 - p.width) // 2, 98 - p.height), p)
            c = c.resize((90 * Z, 100 * Z), Image.NEAREST); t = Image.new('RGB', (c.width + 4, c.height + 18), (20, 20, 20)); t.paste(c, (0, 18))
            ImageDraw.Draw(t).text((3, 1), lab[:34], fill='white', font=fnt); row.append(t)
        tiles.append(row); print(nm, round(sm, 3), flush=True)
    json.dump(idx, open(MV / 'index.json', 'w'), indent=1)
    tw, th = tiles[0][0].size; per = 8
    for p in range(0, len(tiles), per):
        S = Image.new('RGB', (tw * 3 * 2 + 20, th * ((min(per, len(tiles) - p) + 1) // 2)), (10, 10, 10))
        for k, row in enumerate(tiles[p:p + per]):
            for j, t in enumerate(row): S.paste(t, ((k % 2) * (tw * 3 + 20) + j * tw, (k // 2) * th))
        S.save(MV / f'review_{p // per:02d}.png')
    print(len(T), 'transitions')
