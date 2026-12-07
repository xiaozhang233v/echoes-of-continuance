"""Lineup at game scale: Elias, the patrol hound, its four variants and the three elites on one 1280x720 world
canvas (1 art px = 1 canvas px), read from the godot/ exports. Writes design/previews/lineup_1280x720.png (the frame
as the game draws it) and lineup_1280x720_x2.png (nearest x2, to look at the pixels).

usage: python lineup.py [ELIAS_GODOT]   (default ../elias_final/godot)
"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ELIAS = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, '..', 'elias_final', 'godot')
W, H, GROUND = 1280, 720, 560
SKY, FLOOR, LIP, TEXT = (52, 44, 38, 255), (40, 34, 29, 255), (138, 122, 102, 255), (228, 220, 203, 255)


def manifest(path):
    return json.load(open(os.path.join(path, 'manifest.json'), encoding='utf-8'))


def first_frame(godot, sheet, size):
    """Frame 0 of a strip, cropped to its pixels, with the pivot's offset inside the crop."""
    im = Image.open(os.path.join(godot, sheet)).convert('RGBA').crop((0, 0, size[0], size[1]))
    return im, im.getbbox()


def figures():
    out = []
    m = manifest(ELIAS)
    im, box = first_frame(ELIAS, m['clips']['idle_armed']['sheet'], m['character_canvas']['size'])
    out.append(('Elias', im, m['character_canvas']['pivot'], m['art_height_px']))
    hg = os.path.join(HERE, 'hound', 'godot'); hm = manifest(hg)
    im, _ = first_frame(hg, hm['clips']['idle']['strip'], hm['frame_size'])
    out.append(('Hound', im, hm['pivot'], hm['art_height_px']))
    names = {'scout': 'Scout Hound', 'bulwark': 'Bulwark Hound', 'arc': 'Arc Hound', 'gun': 'Gun Hound',
             'handler': 'Handler', 'lineman': 'Lineman', 'orderly': 'Isolation Orderly'}
    for fam, key in (('hound_variants', 'variants'), ('elites', 'elites')):
        g = os.path.join(HERE, fam, 'godot'); fm = manifest(g)
        for n, e in fm[key].items():
            im, _ = first_frame(g, e['idle'], e['frame_size'])
            out.append((names[n], im, e['pivot'], e['art_height_px']))
    return out


if __name__ == '__main__':
    figs = figures()
    frame = Image.new('RGBA', (W, H), SKY)
    d = ImageDraw.Draw(frame)
    d.rectangle((0, GROUND + 1, W, H), fill=FLOOR)
    d.line((0, GROUND + 1, W, GROUND + 1), fill=LIP)
    crops = [(n, im.crop(im.getbbox()), im.getbbox(), piv, h) for n, im, piv, h in figs]
    gap = (W - sum(c.width for _, c, *_ in crops)) / (len(crops) + 1)
    font = ImageFont.truetype('C:/Windows/Fonts/msyh.ttc', 16)
    x = gap
    for n, c, box, piv, h in crops:
        bottom = GROUND - (piv[1] - box[3]) + 1             # the pivot row is the ground row
        frame.alpha_composite(c, (int(round(x)), bottom - c.height))
        label = f'{n} {h}'
        d.text((x + c.width / 2 - d.textlength(label, font=font) / 2, GROUND + 14), label, font=font, fill=TEXT)
        x += c.width + gap
    m = manifest(ELIAS)
    d.text((16, 16), f"1280×720 world canvas, 1 art pixel = 1 canvas pixel; Elias {m['art_height_px']} px, numbers give individual art heights",
           font=font, fill=TEXT)
    out = os.path.join(HERE, 'design', 'previews')
    os.makedirs(out, exist_ok=True)
    frame.convert('RGB').save(os.path.join(out, 'lineup_1280x720.png'))
    frame.convert('RGB').resize((W * 2, H * 2), Image.NEAREST).save(os.path.join(out, 'lineup_1280x720_x2.png'))
    print('lineup:', ', '.join(f'{n} {h}' for n, _, _, h in figs))
