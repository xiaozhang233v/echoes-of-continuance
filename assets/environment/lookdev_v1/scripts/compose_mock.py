"""Compose a 1280x720 target frame (one texel = one canvas pixel) from the snapped look-dev pieces,
Elias at 120 px and the patrol hound at 65 px, with the lighting the engine would add (light shaft,
amber lamp glow and puddle reflection, floor fog, foreground silhouettes, vignette)."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 1280, 720
GROUND = 628
rng = np.random.default_rng(7)


def load(p):
    return Image.open(p).convert('RGBA')


def slab_top(im):
    """First row (from the top) where the piece covers most of its width: the floor's top lip."""
    a = np.array(im)[..., 3] > 0
    cover = a.mean(axis=1)
    return int(np.argmax(cover > 0.9))


def tint(im, mul, add=(0, 0, 0)):
    a = np.array(im).astype(np.float32)
    a[..., :3] = np.clip(a[..., :3] * np.array(mul) + np.array(add), 0, 255)
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def glow_layer(cx, cy, r, colour, strength, squash=1.0, steps=6):
    """Pixel-stepped radial glow (bands, not a smooth gradient), returned as an RGBA layer."""
    g = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    for i in range(steps, 0, -1):
        rr = r * i / steps
        al = int(255 * strength * (1 - (i - 1) / steps) ** 1.6)
        d.ellipse((cx - rr, cy - rr * squash, cx + rr, cy + rr * squash), fill=colour + (al,))
    return g


def add(base, layer):
    b = np.array(base).astype(np.float32)
    l = np.array(layer).astype(np.float32)
    al = l[..., 3:4] / 255
    b[..., :3] = np.clip(b[..., :3] + l[..., :3] * al, 0, 255)
    return Image.fromarray(b.astype(np.uint8), 'RGBA')


def build(far_p, wall_p, floor_p, props_prefix, out, upper_p=None):
    canvas = Image.new('RGBA', (W, H), (20, 18, 16, 255))
    # far layer: the ruined city through the breach, cold and value-compressed
    far = load(far_p).resize((W, int(W * load(far_p).height / load(far_p).width)), Image.LANCZOS)
    far = far.crop((0, max(0, far.height - GROUND - 40), W, max(0, far.height - GROUND - 40) + GROUND + 40))
    far = far.convert('RGB').quantize(colors=20, method=Image.Quantize.MEDIANCUT).convert('RGBA')
    fa = np.array(far).astype(np.float32)
    fa[..., :3] = fa[..., :3] * 0.42 + 38          # compress value range toward a dim haze
    far = Image.fromarray(np.clip(fa, 0, 255).astype(np.uint8), 'RGBA')
    canvas.alpha_composite(far, (0, -40))
    # upper interior: the same wall texture, much darker, tiled above the wall line; a big breach on the
    # left shows the city, a ceiling band closes the top
    wall_src = load(upper_p or wall_p)
    upper = tint(wall_src, (0.40, 0.38, 0.36))
    up = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    yy = GROUND - wall_src.height * 2 + 30
    row = 0
    while yy > -wall_src.height:
        x, k = -120 - (row * 173) % wall_src.width, 0
        row += 1
        while x < W:
            piece = upper if k % 2 == 0 else upper.transpose(Image.FLIP_LEFT_RIGHT)
            up.alpha_composite(piece, (x, yy))
            x += wall_src.width - 8; k += 1
        yy -= wall_src.height - 20
    hole = Image.new('L', (W, H), 255)
    ImageDraw.Draw(hole).polygon([(120, 40), (470, 20), (560, 150), (520, 300), (300, 330), (150, 250), (90, 130)], fill=0)
    up.putalpha(Image.fromarray(np.minimum(np.array(up)[..., 3], np.array(hole)).astype(np.uint8)))
    canvas.alpha_composite(up)
    d = ImageDraw.Draw(canvas)
    d.rectangle((0, 0, W, 34), fill=(22, 20, 18, 255))
    for bx in (40, 600, 1000):
        d.rectangle((bx, 34, bx + 26, 52), fill=(30, 27, 24, 255))
    d.rectangle((0, 52, W, 60), fill=(30, 27, 24, 255))
    # back wall, tiled and alternately mirrored so the repeat does not read
    wall = load(wall_p)
    x, k = -60, 0
    while x < W:
        wpiece = wall if k % 2 == 0 else wall.transpose(Image.FLIP_LEFT_RIGHT)
        canvas.alpha_composite(wpiece, (x, GROUND - wall.height + 6))
        x += wall.width - 8
        k += 1
    # floor strip: its top lip on the ground line
    floor = load(floor_p)
    top = slab_top(floor)
    x, k = -40, 0
    while x < W:
        fpiece = floor if k % 2 == 0 else floor.transpose(Image.FLIP_LEFT_RIGHT)
        canvas.alpha_composite(fpiece, (x, GROUND - top))
        x += floor.width - 6
        k += 1
    d = ImageDraw.Draw(canvas)
    d.rectangle((0, GROUND - top + floor.height, W, H), fill=(16, 14, 12, 255))
    # props on the wall and the floor
    props = {i: load(f'{props_prefix}_{i}.png') for i in range(1, 6)}
    lamp, cart, locker, cables, planter = (props[i] for i in range(1, 6))
    lamp_xy = (612, GROUND - 210)
    canvas.alpha_composite(lamp, lamp_xy)
    canvas.alpha_composite(locker, (1010, GROUND - locker.height + 2))
    canvas.alpha_composite(cart, (150, GROUND - cart.height + 3))
    canvas.alpha_composite(planter, (1150, GROUND - planter.height + 2))
    canvas.alpha_composite(cables, (905, 70))
    # characters: Elias facing right, the hound facing left, each with a contact shadow
    elias = load('../elias_res/bh120/idle_0.png')
    hound = load('hound65_fixed/enemy_hound_idle.png')
    hound = hound.crop(hound.getbbox())
    def rim(spr, lift=1.12):
        a = np.array(spr).astype(np.float32)
        m = a[..., 3] > 0
        a[m, :3] = np.clip(a[m, :3] * lift, 0, 255)
        left = m.copy(); left[:, 1:] &= ~m[:, :-1]; left[:, 0] = m[:, 0]
        top = m.copy(); top[1:] &= ~m[:-1]
        e = (left | top) & m
        a[e, :3] = np.clip(a[e, :3] * 0.4 + np.array([196, 202, 204]) * 0.6, 0, 255)
        return Image.fromarray(a.astype(np.uint8), 'RGBA')
    elias, hound = rim(elias), rim(hound)
    for spr, x in ((elias, 500), (hound, 790)):
        sh = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(sh).ellipse((x - 4, GROUND - 4, x + spr.width + 4, GROUND + 4), fill=(8, 6, 5, 120))
        canvas.alpha_composite(sh)
        canvas.alpha_composite(spr, (x, GROUND - spr.height + 1))
    # lighting: grade down, then cold daylight shaft from the breach, amber lamp and its puddle
    canvas = tint(canvas, (0.86, 0.84, 0.80))
    shaft = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shaft)
    for i, al in enumerate((26, 18, 12)):
        o = i * 30
        sd.polygon([(200 - o, 30), (470 + o, 30), (760 + o * 2, GROUND), (360 - o * 2, GROUND)], fill=(170, 176, 178, al))
    canvas = add(canvas, shaft)
    dust = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dust)
    for _ in range(140):
        yy = rng.uniform(10, GROUND - 4)
        t = yy / GROUND
        xx = rng.uniform(200 + t * 160, 470 + t * 290)
        dd.point((xx, yy), fill=(214, 210, 200, int(rng.uniform(60, 150))))
    canvas.alpha_composite(dust)
    lx, ly = lamp_xy[0] + lamp.width // 2 + 8, lamp_xy[1] + lamp.height // 2 + 6
    canvas = add(canvas, glow_layer(lx, ly, 150, (232, 162, 58), 0.30))
    canvas = add(canvas, glow_layer(lx, GROUND + 8, 120, (232, 162, 58), 0.16, squash=0.18))
    # floor fog and a soft cold rim on the far city
    fog = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fog)
    for i in range(8):
        y0 = GROUND - 70 + i * 9
        fd.rectangle((0, y0, W, y0 + 9), fill=(120, 118, 112, 10 + i * 3))
    canvas.alpha_composite(fog)
    # foreground silhouettes: out-of-focus debris and a hanging cable, darkest values
    fg = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(fg)
    gd.polygon([(0, H), (0, 640), (60, 612), (130, 628), (210, 600), (300, 640), (330, H)], fill=(10, 9, 8, 255))
    gd.polygon([(1080, H), (1140, 650), (1210, 636), (1280, 604), (1280, H)], fill=(10, 9, 8, 255))
    gd.line([(40, 0), (52, 120), (70, 210), (64, 300)], fill=(10, 9, 8, 255), width=7)
    gd.line([(1240, 0), (1228, 90), (1236, 170)], fill=(10, 9, 8, 255), width=6)
    canvas.alpha_composite(fg)
    # vignette in stepped bands
    vg = Image.new('L', (W, H), 0)
    vd = ImageDraw.Draw(vg)
    for i in range(10):
        vd.rectangle((i * 18, i * 12, W - i * 18, H - i * 12), outline=int(110 - i * 11), width=18)
    canvas.alpha_composite(Image.merge('RGBA', (Image.new('L', (W, H), 0),) * 3 + (vg,)))
    canvas.convert('RGB').save(out)
    print('wrote', out)


if __name__ == '__main__':
    build('raw/far_2.png', 'px/wall_2.png', 'px/floor_1.png', 'px/props_1', 'mock_a.png', upper_p='px/wall_1.png')
    build('raw/far_1.png', 'px/wall_1.png', 'px/floor_2.png', 'px/props_2', 'mock_b.png', upper_p='px/wall_2.png')
