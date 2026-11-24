"""Run-cycle guide on the orthographic capsule mannequin. 16 poses per cycle (two steps).
Feet follow designed paths; knees by two-bone IK; arms counter-swing. Units: head heights, +x facing, +z up."""
import sys, math
sys.path.insert(0, 'v22')
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from mannequin2 import render, SUIT, SKIN, BOOT
NEAR=(52,120,205); FAR=(232,140,50); NEARL=(40,95,170); FARL=(200,115,40)
THIGH, SHIN = 1.3, 1.3
HIP_H = 2.52                 # hip height at mid-stance
STRIDE = 2.0                 # foot travel during stance, relative to the hip
STANCE = 0.38                # share of a leg's cycle on the ground
BOB = 0.10                   # hip rise at flight
LEAN = math.radians(9)

def foot(p):
    """Foot (x, z) relative to the hip's ground point for leg phase p in [0,1)."""
    if p < STANCE:
        u = p / STANCE
        return STRIDE/2 - STRIDE*u, 0.0
    u = (p - STANCE) / (1 - STANCE)
    x = -STRIDE/2 + STRIDE*(0.5 - 0.5*math.cos(math.pi*u))
    x -= 0.55*math.sin(math.pi*u)**2 * (1 - u)          # heel kicks back early in the swing
    z = 1.15*math.sin(math.pi*u)**1.4 * (1 - 0.35*u)    # peak early, lower before contact
    return x, z

def ik(h, f, side):
    d = f - h; L = np.linalg.norm(d); L = min(L, THIGH + SHIN - 1e-3)
    a = math.acos((THIGH**2 + L**2 - SHIN**2) / (2*THIGH*L))
    base = math.atan2(d[2], d[0])
    ang = base + a                                    # knee points forward (+x)
    k = h + THIGH*np.array([math.cos(ang), 0, math.sin(ang)])
    k[1] = h[1]
    return k

def pose(t):
    """t in [0,1) over one full cycle (two steps)."""
    hip_z = HIP_H + BOB*(0.5 - 0.5*math.cos(4*math.pi*(t - STANCE/4)))
    hip = np.array([0., 0., hip_z])
    caps = []
    R = lambda v: np.array([v[0]*math.cos(LEAN) + v[2]*math.sin(LEAN), v[1], -v[0]*math.sin(LEAN) + v[2]*math.cos(LEAN)])
    chest = hip + R(np.array([0, 0, 1.6])); neck = hip + R(np.array([0, 0, 2.05])); head = hip + R(np.array([0.05, 0, 2.6]))
    caps += [(hip, chest, .55, SUIT), (hip + R(np.array([0, -.5, 1.55])), hip + R(np.array([0, .5, 1.55])), .34, SUIT),
             (neck, head, .44, SKIN), (head + R(np.array([.42, 0, -.02])), head + R(np.array([.58, 0, -.04])), .1, SKIN)]
    info = {}
    for side, phase, col, lcol in ((-1, t, NEAR, NEARL), (1, (t + .5) % 1, FAR, FARL)):
        h = hip + np.array([0, side*.3, -.1])
        fx, fz = foot(phase)
        f = np.array([fx, side*.3, fz + .2])
        k = ik(h, f, side)
        toe = f + np.array([.55, 0, -.12])
        lc = lcol if side < 0 else tuple(int(v*.82) for v in lcol)
        caps += [(h, k, .36, lc), (k, f, .28, lc), (f, toe, .26, BOOT if side < 0 else tuple(int(v*.8) for v in BOOT))]
        # arm swings opposite to this side's leg
        swing = -math.cos(2*math.pi*phase) * math.radians(42)
        s = hip + R(np.array([0, side*.62, 1.55]))
        upper = np.array([math.sin(swing), 0, -math.cos(swing)])
        e = s + 1.15*upper
        fore_ang = swing + math.radians(95)
        w = e + 1.0*np.array([math.sin(fore_ang), 0, -math.cos(fore_ang)])
        acol = col
        caps += [(s, e, .23, acol), (e, w, .2, acol), (w, w + .2*(w-e)/np.linalg.norm(w-e), .24, (40, 40, 44))]
        info['near' if side < 0 else 'far'] = dict(knee=k, foot=f, hand=w)
    info['head'] = head
    return caps, info

if __name__ == '__main__':
    BG = (245, 244, 240); f = ImageFont.truetype('C:/Windows/Fonts/msyh.ttc', 20)
    N = 16
    frames = []; sheet = Image.new('RGB', (8*230, 2*420), BG); d = ImageDraw.Draw(sheet)
    track = []
    for i in range(N):
        caps, info = pose(i/N)
        im = render(caps, 'side', W=230, H=400, scale=52, centre=(.4, 1.9), bg=BG)
        sheet.paste(im, ((i % 8)*230, (i//8)*420 + 20)); d.text(((i % 8)*230 + 6, (i//8)*420), f'{i+1}', font=f, fill=(40, 40, 40))
        frames.append(im)
        track.append((info['near']['knee'][[0, 2]], info['far']['knee'][[0, 2]], info['head'][2]))
    d.line([(0, 20 + 400*0 + int(200 - (track[0][2] - 1.9 + .0)*0)), (0, 0)], fill=BG)
    sheet.save('run_v2/guide-sheet.png')
    # real-speed loop: 3 ticks per pose -> 50 ms each, two cycles, slow4 too
    big = [x.resize((460, 800), Image.NEAREST) for x in frames]
    big[0].save('run_v2/guide.gif', save_all=True, append_images=big[1:], duration=50, loop=0)
    big[0].save('run_v2/guide_slow4.gif', save_all=True, append_images=big[1:], duration=200, loop=0)
    kn = np.array([[a[0], a[1], b[0], b[1]] for a, b, _ in track]); hd = np.array([h for _, _, h in track])
    step = np.abs(np.diff(np.vstack([kn, kn[:1]]), axis=0))
    print('max knee step per pose (head units): near', step[:, :2].max(0).round(3), 'far', step[:, 2:].max(0).round(3))
    print('head z range', round(hd.min(), 3), round(hd.max(), 3))
