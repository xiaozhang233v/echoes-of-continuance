"""Export the chosen humanoid elite idles to Godot and build the lineup previews.

usage: python build_elites.py CANDS_DIR GODOT_DIR PREVIEW_DIR
Reads elite_picks.json. Each elite gets its own canvas: bottom on the ground row, x anchored on
the centroid of its lowest 20% of rows (the feet).
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
HOUND = os.path.join(HERE, '..', '..', 'hound')
sys.path.insert(0, os.path.join(HOUND, 'source'))
import enemy_scale as ES  # noqa: E402  ELIAS_BH / ELIAS_GODOT: the scale and the Elias export to measure against
NAMES = {'handler': 'Handler', 'lineman': 'Lineman', 'orderly': 'Isolation Orderly'}


def crop(im):
    return im.crop(im.getbbox())


def foot_anchor(im):
    a = np.array(im)[..., 3] >= 128
    ys, xs = np.nonzero(a)
    top, bot = ys.min(), ys.max()
    return float(xs[ys >= bot - (bot - top) * 0.2].mean())


if __name__ == '__main__':
    cands, godot, prev = sys.argv[1:4]
    picks = json.load(open(os.path.join(HERE, 'elite_picks.json'), encoding='utf-8'))['picks']
    hm = json.load(open(os.path.join(HOUND, 'godot', 'manifest.json'), encoding='utf-8'))
    os.makedirs(os.path.join(godot, 'sprites'), exist_ok=True)
    os.makedirs(prev, exist_ok=True)
    elias_h = crop(ES.elias_idle()).height
    man = {'schema': 'echoes-enemy-sprites/2', 'family': 'humanoid elites', 'scale_reference': 'Elias',
           'status': 'idle frames, heights and combat rules confirmed by the lead 2026-10-15; no animation yet', 'display_scale': 2,
           'texture_filter': 'nearest', 'facing': 'left (mirror for right)', 'elias_art_height_px': elias_h, 'elites': {}}
    man['shared_rules'] = json.load(open(os.path.join(HERE, 'elite_picks.json'), encoding='utf-8')).get('shared_rules', [])
    if ES.SC != 1:
        man = ES.for_world_canvas(man)
    sprites = {}
    for v, p in picks.items():
        im = crop(Image.open(os.path.join(cands, f"{v}_{p['candidate']}.png")).convert('RGBA'))
        ax = foot_anchor(im)
        W = im.width + 8
        H = im.height + 3
        px, py = int(round(4 + ax)), H - 1
        cv = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        cv.alpha_composite(im, (4, py - im.height))
        rel = f'sprites/enemy_{v}_idle.png'
        cv.save(os.path.join(godot, rel))
        a = np.array(cv)
        man['elites'][v] = {'idle': rel, 'frame_size': [W, H], 'pivot': [px, py], 'thread': p.get('thread'),
                              'art_height_px': im.height, 'height_vs_elias': round(im.height / elias_h, 2),
                              'colours': len({tuple(c) for c in a[a[..., 3] > 0][:, :3].tolist()}),
                              **{k: p[k] for k in ('role', 'attack', 'weak_point', 'rules') if k in p}}
        sprites[v] = im
    with open(os.path.join(godot, 'manifest.json'), 'w', encoding='utf-8', newline='\n') as f:
        json.dump(man, f, indent=2, ensure_ascii=False)
        f.write('\n')

    # lineup at game scale: Elias, base hound, the four variants, Present-ish ground, x3
    el = crop(ES.elias_idle())
    W0, H0 = hm['frame_size']
    base = crop(Image.open(os.path.join(HOUND, 'godot', 'sprites', 'enemy_hound_idle.png')).convert('RGBA').crop((0, 0, W0, H0)))
    row = [('Elias', el), ('Hound', base)] + [(NAMES[v], sprites[v]) for v in picks]
    gap, K = 14, 3
    W = gap + sum(i.width + gap for _, i in row)
    H = max(i.height for _, i in row) + 16
    bg = Image.new('RGBA', (W, H), (52, 44, 38, 255))
    d = ImageDraw.Draw(bg)
    g = H - 6
    d.rectangle((0, g, W, H), fill=(47, 40, 34, 255))
    d.line((0, g, W, g), fill=(138, 122, 102, 255))
    x, xs = gap, []
    for _, im in row:
        bg.alpha_composite(im, (x, g - im.height + 1))
        xs.append((x, im.width))
        x += im.width + gap
    big = bg.resize((W * K, H * K), Image.NEAREST)
    out = Image.new('RGBA', (W * K, H * K + 40), (27, 27, 32, 255))
    out.alpha_composite(big, (0, 0))
    d = ImageDraw.Draw(out)
    font = ImageFont.truetype('C:/Windows/Fonts/msyhbd.ttc', 20)
    for (x0, w), (name, _) in zip(xs, row):
        d.text(((x0 + w / 2) * K - d.textlength(name, font=font) / 2, H * K + 8), name, font=font, fill=(228, 220, 203))
    out.save(os.path.join(prev, 'elites_lineup_vs_elias.png'))
    # detail sheet x4
    tiles = [im.resize((im.width * 4, im.height * 4), Image.NEAREST) for _, im in row]
    S = Image.new('RGBA', (sum(t.width + 20 for t in tiles) + 20, max(t.height for t in tiles) + 20), (92, 84, 76, 255))
    x = 20
    for t in tiles:
        S.alpha_composite(t, (x, S.height - 10 - t.height))
        x += t.width + 20
    S.save(os.path.join(prev, 'elites_idle_x4.png'))
    # flat-black silhouette test (art bible section 3): each archetype must read as a black shape
    sil = []
    for t in tiles:
        a = np.array(t)
        a[a[..., 3] > 0, :3] = (27, 27, 32)
        sil.append(Image.fromarray(a, 'RGBA'))
    S2 = Image.new('RGBA', S.size, (228, 220, 203, 255))
    x = 20
    for t in sil:
        S2.alpha_composite(t, (x, S2.height - 10 - t.height))
        x += t.width + 20
    S2.save(os.path.join(prev, 'elites_silhouette_test.png'))
    for v, e in man['elites'].items():
        print(f"{v:8s} {e['frame_size']} pivot {e['pivot']} height {e['art_height_px']} ({e['height_vs_elias']}x Elias) colours {e['colours']}")
