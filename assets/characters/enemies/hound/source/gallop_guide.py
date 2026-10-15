"""Draw the 6-frame rotary-gallop stick-figure strip used as the motion reference for the run row.

usage: python gallop_guide.py OUT.png
Facing left. Orange = near legs, blue = far legs, grey = spine, neck and head, black line = ground.
Joint positions are in a 100 x 60 box per frame (ground at y = 55) and follow the usual rotary
gallop of a sighthound: gathered -> hind push -> extended flight -> lead fore lands -> fore support
-> collection (hind legs reach past the fore legs).
"""
import sys

from PIL import Image, ImageDraw

# per frame: shoulder, hip, spine mid-point lift (+ = arched up), head, and four legs as
# (upper joint, knee/elbow, paw).  Fore legs hang from the shoulder, hind legs from the hip.
F = [
    dict(name='1 gathered', S=(32, 25), H=(58, 22), arch=4, head=(16, 31),
         fn=[(32, 25), (33, 40), (34, 55)], ff=[(32, 25), (36, 39), (39, 48)],
         hn=[(58, 22), (52, 35), (46, 55)], hf=[(58, 22), (55, 35), (51, 53)]),
    dict(name='2 hind push', S=(28, 23), H=(58, 23), arch=1, head=(11, 25),
         fn=[(28, 23), (20, 31), (12, 38)], ff=[(28, 23), (22, 34), (16, 43)],
         hn=[(58, 23), (64, 38), (72, 55)], hf=[(58, 23), (62, 37), (68, 52)]),
    dict(name='3 extended', S=(24, 22), H=(58, 24), arch=-1, head=(7, 21),
         fn=[(24, 22), (14, 30), (4, 36)], ff=[(24, 22), (16, 33), (8, 41)],
         hn=[(58, 24), (68, 32), (80, 38)], hf=[(58, 24), (66, 35), (76, 43)]),
    dict(name='4 fore lands', S=(26, 25), H=(58, 22), arch=0, head=(10, 28),
         fn=[(26, 25), (19, 40), (14, 55)], ff=[(26, 25), (22, 40), (20, 53)],
         hn=[(58, 22), (64, 32), (62, 44)], hf=[(58, 22), (61, 34), (58, 46)]),
    dict(name='5 fore support', S=(30, 27), H=(58, 21), arch=3, head=(14, 32),
         fn=[(30, 27), (32, 42), (34, 55)], ff=[(30, 27), (34, 42), (38, 54)],
         hn=[(58, 21), (54, 34), (48, 44)], hf=[(58, 21), (56, 34), (52, 46)]),
    dict(name='6 collection', S=(32, 25), H=(58, 20), arch=4, head=(16, 32),
         fn=[(32, 25), (36, 40), (42, 50)], ff=[(32, 25), (34, 41), (38, 55)],
         hn=[(58, 20), (52, 32), (44, 52)], hf=[(58, 20), (54, 33), (48, 54)]),
]
NEAR, FAR, BODY = (235, 120, 30), (60, 120, 230), (120, 120, 120)
SCALE, SLOT_W, SLOT_H = 10, 1000, 800


def P(x, y, ox, oy):
    return (ox + x * SCALE, oy + y * SCALE)


if __name__ == '__main__':
    im = Image.new('RGB', (SLOT_W * len(F), SLOT_H), (255, 255, 255))
    d = ImageDraw.Draw(im)
    for i, f in enumerate(F):
        ox, oy = i * SLOT_W, 100
        d.line([(ox, oy + 55 * SCALE), (ox + SLOT_W, oy + 55 * SCALE)], fill=(0, 0, 0), width=6)
        for leg, col in (('ff', FAR), ('hf', FAR)):
            d.line([P(*p, ox, oy) for p in f[leg]], fill=col, width=26, joint='curve')
        (sx, sy), (hx, hy) = f['S'], f['H']
        mid = ((sx + hx) / 2, (sy + hy) / 2 - f['arch'])
        d.line([P(sx, sy, ox, oy), P(*mid, ox, oy), P(hx, hy, ox, oy)], fill=BODY, width=60, joint='curve')
        d.line([P(sx, sy, ox, oy), P(*f['head'], ox, oy)], fill=BODY, width=30)
        hx_, hy_ = P(*f['head'], ox, oy)
        d.ellipse((hx_ - 45, hy_ - 35, hx_ + 45, hy_ + 35), fill=BODY)
        tail = P(hx + 14, hy - 3, ox, oy)
        d.line([P(hx, hy, ox, oy), tail], fill=BODY, width=10)
        for leg, col in (('fn', NEAR), ('hn', NEAR)):
            d.line([P(*p, ox, oy) for p in f[leg]], fill=col, width=30, joint='curve')
            for p in f[leg][1:]:
                x, y = P(*p, ox, oy)
                d.ellipse((x - 16, y - 16, x + 16, y + 16), fill=col)
    im.resize((im.width // 2, im.height // 2), Image.LANCZOS).save(sys.argv[1])
    print('wrote', sys.argv[1], im.width // 2, im.height // 2)
