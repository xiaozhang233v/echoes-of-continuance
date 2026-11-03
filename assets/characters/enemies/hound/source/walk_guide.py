"""Draw a 6-frame four-beat walk as a stick-figure strip, the motion reference for walk rows (the patrol hound's
prowl, the Bulwark's advance), like gallop_guide.py for the run.

usage: python walk_guide.py OUT.png [low]
Facing left. Orange = near legs, blue = far legs, grey = spine, neck and head, black line = ground. `low` draws the
stalking prowl (head and chest low); without it the head is carried level. Lateral-sequence walk: near hind, near fore,
far hind, far fore, a quarter cycle apart; each paw is on the ground 70% of the cycle, so three paws carry the body in
every frame and one leg swings forward.
"""
import math
import sys

from PIL import Image, ImageDraw

NEAR, FAR, BODY = (235, 120, 30), (60, 120, 230), (120, 120, 120)
SCALE, SLOT_W, SLOT_H, N = 10, 1000, 800, 6
S, H, GROUND = (30, 26), (62, 24), 55            # shoulder, hip (100 x 60 box per frame, as gallop_guide.py)
STRIDE, LIFT, STANCE = 9.0, 6.0, 0.7
LEGS = {'hn': (0.0, H, 1), 'fn': (0.25, S, -1), 'hf': (0.5, H, 1), 'ff': (0.75, S, -1)}   # phase, joint, knee side
SEG = (15.5, 16.5)


def paw(phase, base_x):
    """Paw position at a phase of its cycle: stance sweeps back along the ground, swing lifts it forward."""
    if phase < STANCE:
        u = phase / STANCE
        return base_x - STRIDE + 2 * STRIDE * u, GROUND
    v = (phase - STANCE) / (1 - STANCE)
    return base_x + STRIDE - 2 * STRIDE * v, GROUND - LIFT * math.sin(math.pi * v)


def knee(j, p, side):
    """Two-segment leg from joint j to paw p; the knee bends to `side` (+1 back, -1 forward)."""
    dx, dy = p[0] - j[0], p[1] - j[1]; d = min(math.hypot(dx, dy), SEG[0] + SEG[1] - 0.01)
    a = (SEG[0] ** 2 - SEG[1] ** 2 + d * d) / (2 * d); h = math.sqrt(max(0.0, SEG[0] ** 2 - a * a))
    mx, my = j[0] + a * dx / d, j[1] + a * dy / d
    return mx - side * h * dy / d * -1, my + side * h * dx / d * -1


def P(x, y, ox, oy):
    return (ox + x * SCALE, oy + y * SCALE)


if __name__ == '__main__':
    low = len(sys.argv) > 2 and sys.argv[2] == 'low'
    im = Image.new('RGB', (SLOT_W * N, SLOT_H), (255, 255, 255))
    d = ImageDraw.Draw(im)
    for i in range(N):
        ox, oy = i * SLOT_W, 100
        d.line([(ox, oy + GROUND * SCALE), (ox + SLOT_W, oy + GROUND * SCALE)], fill=(0, 0, 0), width=6)
        legs = {}
        for name, (off, j, side) in LEGS.items():
            p = paw((i / N - off) % 1.0, j[0])
            legs[name] = [j, knee(j, p, side), p]
        for name in ('ff', 'hf'):
            d.line([P(*q, ox, oy) for q in legs[name]], fill=FAR, width=26, joint='curve')
        mid = ((S[0] + H[0]) / 2, (S[1] + H[1]) / 2 - 1)
        d.line([P(*S, ox, oy), P(*mid, ox, oy), P(*H, ox, oy)], fill=BODY, width=60, joint='curve')
        head = (16, 33) if low else (15, 19)
        d.line([P(*S, ox, oy), P(*head, ox, oy)], fill=BODY, width=30)
        hx, hy = P(*head, ox, oy)
        d.ellipse((hx - 45, hy - 35, hx + 45, hy + 35), fill=BODY)
        d.line([P(*H, ox, oy), P(H[0] + 14, H[1] + (6 if low else -3), ox, oy)], fill=BODY, width=10)
        for name in ('fn', 'hn'):
            d.line([P(*q, ox, oy) for q in legs[name]], fill=NEAR, width=30, joint='curve')
            for q in legs[name][1:]:
                x, y = P(*q, ox, oy)
                d.ellipse((x - 16, y - 16, x + 16, y + 16), fill=NEAR)
    im.resize((im.width // 2, im.height // 2), Image.LANCZOS).save(sys.argv[1])
    print('wrote', sys.argv[1], im.width // 2, im.height // 2)
