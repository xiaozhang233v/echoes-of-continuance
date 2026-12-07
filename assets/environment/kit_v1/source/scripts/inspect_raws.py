"""Candidate review: snap raw sheets, split them into parts and draw a numbered contact sheet.

usage: python inspect_raws.py OUT.png NAME [NAME ...] [--layer present|memory] [--rule memory_b] [--cyan]
NAME is a raw/ basename without .png. Each row shows the Elias sample, then the parts the build would
split (numbered from 1, left to right) with their sizes printed, at 1x on mid grey.
"""
import argparse
import os
import sys
from multiprocessing import Pool

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kitlib as K  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

SRC = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def work(args):
    name, layer, cyan, rule = args
    snap, pitch = K.snap_raw(os.path.join(SRC, 'raw', name + '.png'))
    img = K.quantise(snap, layer, 32, cyan=cyan, rule=rule)
    return name, pitch, img, K.split_parts(img)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('out'); ap.add_argument('names', nargs='+')
    ap.add_argument('--layer', default='present')
    ap.add_argument('--cyan', action='store_true')
    ap.add_argument('--rule', default=None, help='surface colour rule, e.g. memory_b (default: the layer rule)')
    a = ap.parse_args()
    el = Image.open(os.path.join(SRC, 'refs', 'elias120_idle_0.png')).convert('RGBA')
    with Pool(6) as pool:
        res = pool.map(work, [(n, a.layer, a.cyan, a.rule) for n in a.names])
    rows = []
    for name, pitch, img, parts in res:
        print(f'{name}: pitch {pitch:.2f}, whole {img.size}, {len(parts)} parts: {[p.size for _, _, p in parts]}')
        h = max([el.height] + [p.height for _, _, p in parts]) + 24
        w = el.width + 16 + sum(p.width + 16 for _, _, p in parts)
        row = Image.new('RGBA', (w, h), (96, 96, 96, 255))
        d = ImageDraw.Draw(row)
        d.text((2, 2), name, fill=(255, 255, 255, 255))
        row.alpha_composite(el, (0, h - el.height))
        x = el.width + 16
        for i, (_, _, p) in enumerate(parts, 1):
            row.alpha_composite(p, (x, h - p.height))
            d.text((x, 12), str(i), fill=(255, 255, 0, 255))
            x += p.width + 16
        rows.append(row)
    W = max(r.width for r in rows)
    sheet = Image.new('RGBA', (W, sum(r.height + 4 for r in rows)), (40, 40, 40, 255))
    y = 0
    for r in rows:
        sheet.alpha_composite(r, (0, y))
        y += r.height + 4
    sheet.convert('RGB').save(a.out)


if __name__ == '__main__':
    main()
