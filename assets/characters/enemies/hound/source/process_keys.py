"""Snap the hound idle + key frames to native pixels, check body scale against the idle,
lock one shared palette, unify the outline, and build a key strip next to Elias.

usage: TARGET=48 python process_keys.py IDLE.png WINDUP.png POUNCE.png WHIFF.png OUT_DIR
(run with the sprite-gen venv python: it imports sprite_gen.frames.extract)
PALETTE_TARGET=48 with another TARGET (65 for the 120 px Elias): the 30 colours are picked on the set snapped at
PALETTE_TARGET and then put on the TARGET set, so the colours stay the 2026-10-15 ones and palette_fix.json, which
maps those exact colours, still applies.
"""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from sprite_gen.frames import extract as X

OUTLINE = (0x18, 0x16, 0x15)
NAMES = ['idle', 'windup', 'pounce', 'whiff']


def snap(path):
    im = Image.open(path).convert('RGBA')
    comp = im.crop(X.solid_alpha_bbox(im))
    pitch, _ = X.detect_pixel_grid(comp)
    rl = X.estimate_pixel_grid_runlen(comp, 48)
    src = 'edge'
    if min(rl) > 2 and abs(rl[0] - pitch[0]) > 1.5:
        pitch, src = rl, 'runlen'
    phase = X._best_phase(comp, pitch)
    s = X.binarize_alpha(X.grid_snap_downscale(comp, pitch, detail_bias=True, phase=phase))
    s = s.crop(X.solid_alpha_bbox(s))
    return comp, pitch, src, s


def regrid(comp, pitch):
    s = X.binarize_alpha(X.grid_snap_downscale(comp, pitch, detail_bias=True, phase=X._best_phase(comp, pitch)))
    return s.crop(X.solid_alpha_bbox(s))


def kmeans(rgb, n):
    n = max(1, min(n, len(np.unique(rgb.astype(np.uint8), axis=0))))
    data = rgb * np.array([0.8, 1.0, 0.7], np.float32)
    order = np.argsort(rgb @ np.array([0.299, 0.587, 0.114]))
    cent = data[order[np.linspace(0, len(order) - 1, n).astype(int)]].copy()
    for _ in range(30):
        lab = ((data[:, None, :] - cent[None]) ** 2).sum(-1).argmin(1)
        for k in range(n):
            sel = data[lab == k]
            if len(sel):
                cent[k] = sel.mean(0)
    pal = []
    for k in range(n):
        sel = rgb[lab == k]
        if len(sel):
            vals, cnt = np.unique(sel.astype(np.uint8), axis=0, return_counts=True)
            pal.append(tuple(int(v) for v in vals[cnt.argmax()]))
    return pal


def shared_palette(frames, n=30):
    rgb = np.concatenate([np.array(f)[np.array(f)[..., 3] >= 128][:, :3] for f in frames]).astype(np.float32)
    mx, mn = rgb.max(1), rgb.min(1)
    sat = (mx - mn) / np.maximum(mx, 1)
    glow = (mx > 170) & (sat > 0.45)
    purple = (rgb[:, 0] > rgb[:, 1] + 18) & (rgb[:, 2] > rgb[:, 1] + 18) & ~glow
    pal = []
    used = 0
    for sel, k in ((glow, 5), (purple, 2)):
        if sel.sum() >= k:
            pal += kmeans(rgb[sel], k)
            used += k
    pal += kmeans(rgb[~(glow | purple)], n - used)
    return pal


def apply(frame, pal):
    a = np.array(frame).astype(np.int32)
    m = a[..., 3] >= 128
    P = np.array(pal, np.int32)
    rgb = a[m][:, :3]
    idx = ((rgb[:, None, :] - P[None]) ** 2).sum(-1).argmin(1)
    a[m, :3] = P[idx]
    a[m, 3] = 255
    a[~m] = 0
    out = Image.fromarray(a.astype(np.uint8), 'RGBA').copy()
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            if px[x, y][3] < 128:
                continue
            if any(nx < 0 or ny < 0 or nx >= w or ny >= h or px[nx, ny][3] < 128
                   for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))):
                r, g, b, _ = px[x, y]
                if 0.299 * r + 0.587 * g + 0.114 * b < 70:
                    px[x, y] = OUTLINE + (255,)
    pad = Image.new('RGBA', (w + 2, h + 2), (0, 0, 0, 0))
    pad.alpha_composite(out, (1, 1))
    return pad


def area(f):
    return int((np.array(f)[..., 3] >= 128).sum())


if __name__ == '__main__':
    paths, out_dir = sys.argv[1:5], sys.argv[5]
    os.makedirs(out_dir, exist_ok=True)
    frames, info = [], []
    for name, p in zip(NAMES, paths):
        comp, pitch, src, s = snap(p)
        frames.append([comp, pitch, s])
        info.append((name, os.path.basename(p), tuple(round(v, 2) for v in pitch), src, s.size, area(s)))
    a0 = info[0][5]
    for i, (name, fn, pitch, src, size, ar) in enumerate(info):
        ratio = (ar / a0) ** 0.5
        note = ''
        if i and abs(ratio - 1) > 0.10:
            comp, pt, _ = frames[i]
            newp = (pt[0] * ratio, pt[1] * ratio)
            frames[i][2] = regrid(comp, newp)
            frames[i][1] = newp
            note = f'-> regridded at pitch {newp[0]:.2f} to match idle body area, now {frames[i][2].size}, area ratio {(area(frames[i][2]) / a0) ** 0.5:.2f}'
        print(f'{name:7s} {fn:22s} pitch {pitch} ({src}) native {size} body-scale vs idle {ratio:.2f} {note}')
    target = int(os.environ.get('TARGET', '0'))
    pal_target = int(os.environ.get('PALETTE_TARGET', '0')) or target
    pal_snaps = None
    if pal_target and pal_target != target:
        k = frames[0][2].height / pal_target
        pal_snaps = [regrid(f[0], (f[1][0] * k, f[1][1] * k)) for f in frames]
        print('palette picked at idle', pal_snaps[0].size)
    if target:
        k = frames[0][2].height / target
        for f in frames:
            f[2] = regrid(f[0], (f[1][0] * k, f[1][1] * k))
        print('scaled set by', round(1 / k, 3), '-> idle', frames[0][2].size, [f[2].size for f in frames[1:]])
    snaps = [f[2] for f in frames]
    pal = shared_palette(pal_snaps or snaps, 30)
    finals = [apply(s, pal) for s in snaps]
    for name, f in zip(NAMES, finals):
        f.save(os.path.join(out_dir, f'enemy_hound_{name}.png'))
    print('palette', len(pal) + 1, 'colours incl. outline')

    # key strip next to Elias, Present-ish ground, x3
    import enemy_scale as ES
    try:
        el = ES.elias_idle()
    except (SystemExit, OSError) as e:                 # no Elias export at this scale: skip this out/ preview
        print('no strip next to Elias:', e)
        sys.exit(0)
    el = el.crop(el.getbbox())
    lifts = {'pounce': ES.sci(22)}
    gap = 16
    W = gap + el.width + sum(f.width + gap for f in finals) + gap
    H = max(el.height, max(f.height + lifts.get(n, 0) for n, f in zip(NAMES, finals))) + 16
    bg = Image.new('RGBA', (W, H), (52, 44, 38, 255))
    d = ImageDraw.Draw(bg)
    g = H - 6
    d.rectangle((0, g, W, H), fill=(47, 40, 34, 255))
    d.line((0, g, W, g), fill=(138, 122, 102, 255))
    x = gap
    bg.alpha_composite(el, (x, g - el.height + 1))
    x += el.width + gap
    xs = []
    for n, f in zip(NAMES, finals):
        bg.alpha_composite(f, (x, g - f.height + 2 - lifts.get(n, 0)))
        xs.append((x, f.width))
        x += f.width + gap
    K = 3
    big = bg.resize((W * K, H * K), Image.NEAREST)
    lab = Image.new('RGBA', (W * K, H * K + 40), (27, 27, 32, 255))
    lab.alpha_composite(big, (0, 0))
    d = ImageDraw.Draw(lab)
    font = ImageFont.truetype('C:/Windows/Fonts/msyhbd.ttc', 20)
    for (x0, w), t in zip(xs, ['Idle', 'Windup (tell)', 'Pounce', 'Whiff (weak point)']):
        d.text(((x0 + w / 2) * K - d.textlength(t, font=font) / 2, H * K + 8), t, font=font, fill=(228, 220, 203))
    lab.save(os.path.join(out_dir, 'hound_keys_vs_elias.png'))
    big4 = []
    for f in finals:
        big4.append(f.resize((f.width * 4, f.height * 4), Image.NEAREST))
    W4 = sum(b.width + 20 for b in big4) + 20
    H4 = max(b.height for b in big4) + 20
    sheet = Image.new('RGBA', (W4, H4), (110, 104, 96, 255))
    x = 20
    for b in big4:
        sheet.alpha_composite(b, (x, H4 - 10 - b.height))
        x += b.width + 20
    sheet.save(os.path.join(out_dir, 'hound_keys_x4.png'))
    print('wrote', out_dir)
