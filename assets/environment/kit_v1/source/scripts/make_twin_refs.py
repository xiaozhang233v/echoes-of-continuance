"""Build the reference boards for Memory twins: the Elias ruler and the Present pieces, all shown 3x on grey,
in the order the twin sheet must keep. Boards are frozen inputs in refs/ (the build never rewrites them).

usage: python make_twin_refs.py SPEC.json      (run from kit_v1/source)
SPEC maps a board name to a list of Present piece names, e.g. {"twin_bay_plain_a": ["wall_bay_plain_a"]}.
"""
import json
import os
import sys

from PIL import Image

SRC = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE = os.path.join(os.path.dirname(SRC), 'present', 'env_outerlab_pre_')
GREY = (128, 128, 128, 255)


def x3(im):
    return im.resize((im.width * 3, im.height * 3), Image.NEAREST)


def board(names, gap=60, pad=30):
    el = x3(Image.open(os.path.join(SRC, 'refs', 'elias120_idle_0.png')).convert('RGBA'))
    ims = [x3(Image.open(PRE + n + '.png').convert('RGBA')) for n in names]
    h = max([el.height] + [i.height for i in ims]) + 2 * pad
    w = pad + el.width + gap + sum(i.width + gap for i in ims)
    c = Image.new('RGBA', (w, h), GREY)
    x, base = pad, h - pad
    c.alpha_composite(el, (x, base - el.height))
    x += el.width + gap
    for i in ims:
        c.alpha_composite(i, (x, base - i.height))
        x += i.width + gap
    return c.convert('RGB')


if __name__ == '__main__':
    spec = json.load(open(sys.argv[1], encoding='utf-8'))
    for name, names in spec.items():
        out = os.path.join(SRC, 'refs', name + '.png')
        if os.path.exists(out):
            print(f'{name}: exists, kept')
            continue
        b = board(names)
        b.save(out)
        print(f'{name}: {b.size} <- {names}')
