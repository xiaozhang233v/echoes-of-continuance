"""Compose kit previews: 1280x720 target frames (one texel = one canvas pixel) built only from kit pieces,
Elias at 120 px for scale, plus joint checks. Every structural row is checked for gaps: a canvas pixel
that no structural piece covers, outside a piece's intended opening, fails the build."""
import json
import os

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.dirname(HERE)
ELIAS = os.path.join(SRC, 'refs', 'elias120_idle_0.png')
W, H = 1280, 720
GROUND = 628


class Scene:
    """Paints kit pieces onto a canvas and records which pixels structural pieces cover."""

    def __init__(self, kit, layer, w=W, h=H, fill=(20, 18, 16)):
        self.dir = os.path.join(kit, layer)
        man = json.load(open(os.path.join(self.dir, 'manifest.json'), encoding='utf-8'))
        self.prefix = man['pieces'][0]['file'].split('_')[0:3]
        self.prefix = '_'.join(self.prefix) + '_'
        self.names = {p['file'][len(self.prefix):-4] for p in man['pieces']}
        self.lamps = {p['file'][len(self.prefix):-4] for p in man['pieces'] if 'states' in p}
        self.lamp_off = set()                          # lamps drawn with their _off state (flicker preview)
        self.pre = {}                                  # Present sizes: twins are anchored on their Present piece
        pm = os.path.join(kit, 'present', 'manifest.json')
        if os.path.exists(pm):
            for e in json.load(open(pm, encoding='utf-8'))['pieces']:
                self.pre[e['file'][len('env_outerlab_pre_'):-4]] = tuple(e['size'])
        self.canvas = Image.new('RGBA', (w, h), fill + (255,))
        self.cover = np.zeros((h, w), bool)
        self.opening = np.zeros((h, w), bool)
        self.w, self.h = w, h

    def at(self, name, x, y, mode, im):
        """Shift a twin so it sits where its Present piece sits: centred in x, aligned top / centre / bottom."""
        if name not in self.pre:
            return x, y
        pw, ph = self.pre[name]
        x += (pw - im.width) // 2
        if mode == 'centre':
            y += (ph - im.height) // 2
        elif mode == 'bottom':
            y += ph - im.height
        return x, y

    def has(self, name):
        return name in self.names

    def img(self, name, flip=False):
        state = '_off' if name in self.lamp_off else ''
        im = Image.open(os.path.join(self.dir, self.prefix + name + state + '.png')).convert('RGBA')
        return im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im

    def put(self, name, x, y, structural=False, opening=False, flip=False, im=None):
        im = im or self.img(name, flip)
        self._paste_clipped(im, x, y)
        if structural or opening:
            a = np.array(im)[..., 3] > 0
            x0, y0 = max(x, 0), max(y, 0)
            x1, y1 = min(x + im.width, self.w), min(y + im.height, self.h)
            if x1 > x0 and y1 > y0:
                sub = a[y0 - y:y1 - y, x0 - x:x1 - x]
                if structural:
                    self.cover[y0:y1, x0:x1] |= sub
                if opening:
                    self.opening[y0:y1, x0:x1] |= ~sub
        return im

    def _paste_clipped(self, im, x, y):
        cx, cy = max(0, -x), max(0, -y)
        cx1, cy1 = min(im.width, self.w - x), min(im.height, self.h - y)
        if cx1 <= cx or cy1 <= cy:
            return
        self.canvas.alpha_composite(im.crop((cx, cy, cx1, cy1)), (x + cx, y + cy))

    def tile_x(self, name, y, x0=0, structural=True):
        im = self.img(name)
        x = x0
        while x < self.w:
            self.put(name, x, y, structural=structural, im=im)
            x += im.width
        return im

    def bay_row(self, names, x0, ground, joint=None):
        """Bays side by side, bottom on the ground line; a joint piece centred on every boundary."""
        xs, x = [], x0
        k = 0
        while x < self.w:
            n = names[k % len(names)]
            flip = n.endswith('~')
            n = n.rstrip('~')
            im = self.img(n, flip)
            self.put(n, x, ground - im.height, structural=True, opening='breach' in n, im=im)
            xs.append(x)
            x += im.width
            k += 1
        xs.append(x)
        if joint:
            jim = self.img(joint)
            for jx in xs:
                self.put(joint, jx - jim.width // 2, ground - jim.height, structural=True, im=jim)
        return xs

    def row(self, names, x0, bottom, joint=None, tint=None):
        """Upper wall row: band tiles and modules side by side (a module replaces the tiles under it);
        a joint piece covers each boundary next to an opening module. Repeats names to fill the width."""
        x, k, xs = x0, 0, []
        while x < self.w:
            n = names[k % len(names)]
            flip = n.endswith('~')
            n = n.rstrip('~')
            im = self.img(n, flip)
            if tint:
                im = _tint(im, tint)
            self.put(n, x, bottom - im.height, structural=True, opening='breach' in n, im=im)
            xs.append((x, x + im.width, 'breach' in n))
            x += im.width
            k += 1
        if joint:
            jim = self.img(joint)
            if tint:
                jim = _tint(jim, tint)
            for i, (a, b, op) in enumerate(xs):
                if op:
                    for jx in (a, b):
                        self.put(joint, jx - jim.width // 2, bottom - jim.height, structural=True, im=jim)
        return xs

    def gaps(self, box):
        x0, y0, x1, y1 = box
        hole = ~self.cover[y0:y1, x0:x1] & ~self.opening[y0:y1, x0:x1]
        return int(hole.sum())


def _tint(im, mul):
    a = np.array(im).astype(np.float32)
    a[..., :3] *= np.array(mul, np.float32)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')


def elias(scene, x, ground):
    im = Image.open(ELIAS).convert('RGBA')
    sh = Image.new('RGBA', scene.canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse((x - 4, ground - 3, x + im.width + 4, ground + 3), fill=(8, 6, 5, 110))
    scene.canvas.alpha_composite(sh)
    scene.canvas.alpha_composite(im, (x, ground - im.height))


def tint(im, mul, add=(0, 0, 0)):
    a = np.array(im).astype(np.float32)
    a[..., :3] = np.clip(a[..., :3] * np.array(mul) + np.array(add), 0, 255)
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def glow_layer(size, cx, cy, r, colour, strength, squash=1.0, steps=6):
    """Pixel-stepped radial glow (bands, not a smooth gradient), as an additive RGBA layer."""
    g = Image.new('RGBA', size, (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    for i in range(steps, 0, -1):
        rr = r * i / steps
        al = int(255 * strength * (1 - (i - 1) / steps) ** 1.6)
        d.ellipse((cx - rr, cy - rr * squash, cx + rr, cy + rr * squash), fill=tuple(colour) + (al,))
    return g


def add(base, layer):
    b = np.array(base).astype(np.float32)
    l = np.array(layer).astype(np.float32)
    al = l[..., 3:4] / 255
    b[..., :3] = np.clip(b[..., :3] + l[..., :3] * al, 0, 255)
    return Image.fromarray(b.astype(np.uint8), 'RGBA')


def vignette(im, depth=110, bands=10):
    w, h = im.size
    vg = Image.new('L', (w, h), 0)
    vd = ImageDraw.Draw(vg)
    sx, sy = w // (bands * 7), h // (bands * 6)
    for i in range(bands):
        vd.rectangle((i * sx, i * sy, w - i * sx, h - i * sy), outline=int(depth - i * depth / bands), width=max(sx, sy))
    out = im.copy()
    out.alpha_composite(Image.merge('RGBA', (Image.new('L', (w, h), 0),) * 3 + (vg,)))
    return out


def zoom(im, box, k):
    return im.crop(box).resize(((box[2] - box[0]) * k, (box[3] - box[1]) * k), Image.NEAREST)


def review_present_sample(kit):
    """Review board 01: the first Present modules, lit roughly like the approved target frame, with
    3x close-ups of a bay joint and a floor seam."""
    s = Scene(kit, 'present', 1280, 330)
    g = 300
    xs = s.bay_row(['wall_bay_plain_a', 'wall_bay_window_a', 'wall_bay_plain_b', 'wall_bay_window_b',
                    'wall_bay_plain_a~'], -40, g + 4, joint='wall_joint_a')
    s.tile_x('floor_slab_a', g, -60)
    elias(s, 560, g)
    c = tint(s.canvas, (0.80, 0.78, 0.74))
    c = add(c, glow_layer(c.size, 625, 112, 150, (232, 162, 58), 0.22))
    c = add(c, glow_layer(c.size, 625, g + 6, 110, (232, 162, 58), 0.12, squash=0.18))
    c = vignette(c, 90)
    board = Image.new('RGBA', (1280, 330 + 20 + 3 * 120), (24, 22, 20, 255))
    board.alpha_composite(c, (0, 0))
    jx = xs[2]
    board.alpha_composite(zoom(s.canvas, (jx - 50, 60, jx + 50, 180), 3), (0, 350))
    fx = -60 + 2 * 256
    board.alpha_composite(zoom(s.canvas, (fx - 60, g - 40, fx + 60, g + 30), 3).crop((0, 0, 360, 210)), (320, 350))
    x = 700
    el = Image.open(ELIAS).convert('RGBA')
    board.alpha_composite(el, (x, 350 + 240 - el.height))
    x += el.width + 12
    for n in ('wall_bay_plain_a', 'wall_bay_window_b', 'wall_joint_a'):
        im = s.img(n)
        board.alpha_composite(im, (x, 350 + 240 - im.height))
        x += im.width + 12
    for i, n in enumerate(('floor_slab_a', 'floor_slab_b')):
        im = s.img(n)
        board.alpha_composite(im, (700 + i * 270, 350 + 260))
    board.convert('RGB').save(os.path.join(kit, 'previews', 'review_01_present_sample.png'))


def joint_sample(kit):
    """Present sample: two bay types side by side with joints, floor tiled below, Elias for scale.
    Left: as built. Right: the same row on magenta with joints hidden, so any gap would show."""
    s = Scene(kit, 'present', 1280, 330)
    g = 300
    xs = s.bay_row(['wall_bay_plain_a', 'wall_bay_window_a', 'wall_bay_plain_b', 'wall_bay_window_b',
                    'wall_bay_plain_a~'], -40, g + 4, joint='wall_joint_a')
    s.tile_x('floor_slab_a', g, -60)
    holes = s.gaps((0, g - 236, 1280, g + 20))
    elias(s, 560, g)
    out = os.path.join(kit, 'previews', 'pre_sample_corridor.png')
    s.canvas.convert('RGB').save(out)
    raw = Scene(kit, 'present', 1280, 330, fill=(255, 0, 255))
    raw.bay_row(['wall_bay_plain_a', 'wall_bay_window_a', 'wall_bay_plain_b', 'wall_bay_window_b',
                 'wall_bay_plain_a~'], -40, g + 4)
    raw.tile_x('floor_slab_b', g, -60)
    raw.canvas.convert('RGB').save(os.path.join(kit, 'previews', 'pre_sample_corridor_nojoints.png'))
    print(f'sample corridor: {holes} uncovered px (bays + joints + floor), joints at {xs[:6]}')
    if holes:
        raise SystemExit('gap check failed: structural pieces leave uncovered pixels')


# ------------------------------------------------------------------ target frame (shared by both layers)
# One layout, two layers: the Memory frame swaps every piece for its twin at the same coordinates.
BAY_BOTTOM = GROUND + 4          # bays tuck 4 px behind the floor's top lip
ROW1_BOTTOM = BAY_BOTTOM - 240 + 8   # upper row 1 laps 8 px over the bay tops
ROW2_BOTTOM = ROW1_BOTTOM - 200 + 8
LAYOUT = {
    # one band variant per row, so every tile-to-tile join is the band's own seamless wrap; joints only
    # cover the boundaries next to an opening module
    'row2': (['wall_upper_band_b', 'wall_upper_breach_b~', 'wall_upper_band_b', 'wall_upper_band_b', 'wall_upper_band_b'], -340),
    'row1': (['wall_upper_band_a', 'wall_upper_breach_a', 'wall_upper_band_a', 'wall_upper_band_a', 'wall_upper_band_a'], -324),
    'bays': (['wall_bay_plain_a', 'wall_bay_window_a', 'wall_bay_plain_b', 'wall_bay_door_a', 'wall_bay_breach_a',
              'wall_bay_plain_a~'], -40),
    'girders': [('girder_broken_a', 470, 70), ('girder_beam_a', 640, 72), ('girder_truss_a', 960, 74), ('duct_a', 1150, 76)],
    'wall_props': [('prop_lamp_cage_a', 680, 432), ('prop_junction_off_a', 1180, 488), ('prop_terminal_wall_a', 276, 470)],
    'hanging': [('prop_vines_a', 330, 60), ('prop_cables_hanging_a', 880, 70), ('prop_lamp_hanging_a', 1032, 150)],
    'floor_props': [('prop_pod_open_a', 30), ('prop_console_a', 218), ('prop_locker_open_a', 404), ('prop_rubble_a', 590),
                    ('prop_panel_fallen_a', 760), ('prop_weeds_a', 900), ('prop_anchor_bench_a', 968), ('collapse_heap_a', 1150)],
    'decals': [('decal_puddle_long_a', 610), ('decal_puddle_small_a', 860)],
    'elias_x': 520,
}


LAMP_GROUPS = {'cage': {'prop_lamp_cage_a'}, 'hanging': {'prop_lamp_hanging_a'}}   # the rest: 'strips'


def frame(kit, layer, out, gap_out=None, mood=None, lit=None):
    """Compose the 1280x720 target frame for a layer from kit pieces only, Elias at 120 px.
    lit: the lamp groups drawn on (None = all); the others use their _off state and drop their light pool."""
    s = Scene(kit, layer)
    if lit is not None:
        for n in s.lamps:
            g = next((k for k, v in LAMP_GROUPS.items() if n in v), 'strips')
            if g not in lit:
                s.lamp_off.add(n)
    if s.has('sky_a'):
        s.put('sky_a', 0, 0)
    if s.has('far_strip_a'):
        s.put('far_strip_a', -200, 420 - 330)
    if s.has('mid_strip_a'):
        s.put('mid_strip_a', -300, 560 - 404)
    jrow = 'wall_column_upper_a'
    s.row(*LAYOUT['row2'], ROW2_BOTTOM, joint=jrow, tint=(0.62, 0.62, 0.62))
    s.row(*LAYOUT['row1'], ROW1_BOTTOM, joint=jrow, tint=(0.76, 0.76, 0.76))
    s.bay_row(*LAYOUT['bays'], BAY_BOTTOM, joint='wall_joint_a')
    s.tile_x('ceiling_slab_a', 0, -20)
    for group, mode in (('girders', 'top'), ('hanging', 'top'), ('wall_props', 'centre')):
        for n, x, y in LAYOUT[group]:                       # Memory has no twin for decay: skipped
            if s.has(n):
                im = s.img(n)
                s.put(n, *s.at(n, x, y, mode, im), im=im)
    fl = s.tile_x('floor_slab_a', GROUND, -60)
    fill = s.img('floor_fill_a')
    for y in range(GROUND + fl.height, H, fill.height):
        for x in range(0, W, fill.width):
            s.put('floor_fill_a', x, y, structural=True, im=fill)
    for n, x in LAYOUT['decals']:
        if not s.has(n):
            continue
        im = s.img(n)
        s.put(n, x, GROUND + 4 - im.height, im=im)
    for n, x in LAYOUT['floor_props']:
        if not s.has(n):
            continue
        im = s.img(n)
        s.put(n, s.at(n, x, 0, 'top', im)[0], GROUND - im.height + 2, im=im)
    holes = s.gaps((0, 0, W, H))
    if gap_out:
        dbg = s.canvas.copy()
        a = np.array(dbg)
        a[~s.cover & ~s.opening] = (255, 0, 255, 255)
        Image.fromarray(a, 'RGBA').convert('RGB').save(gap_out)
    elias(s, LAYOUT['elias_x'], GROUND)
    c = light_present(s, mood, lit) if layer == 'present' else light_memory(s)
    if out is None:
        return c
    c.convert('RGB').save(out)
    print(f'{layer} frame: {holes} uncovered px')
    if holes:
        raise SystemExit(f'gap check failed on the {layer} frame: {holes} uncovered px')
    return s


MOOD_DEFAULT = {'tint': (0.76, 0.74, 0.70), 'fog': (120, 118, 112), 'dust': (214, 210, 200), 'lamp_gain': 1.0,
                'shaft_gain': 1.0, 'vignette': 110}


def present_mood():
    """The Present frame grade: picks/present.json "mood" (the cold grade, lead 2026-10-27) over the defaults."""
    pk = json.load(open(os.path.join(SRC, 'picks', 'present.json'), encoding='utf-8'))
    m = dict(MOOD_DEFAULT)
    m.update({k: tuple(v) if isinstance(v, list) else v for k, v in pk.get('mood', {}).items()})
    return m


def _gain(layer, k):
    if k == 1.0:
        return layer
    a = np.array(layer).astype(np.float32)
    a[..., 3] = np.clip(a[..., 3] * k, 0, 255)
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def light_present(s, mood=None, lit=None):
    """Present grade: cold and failing. Daylight shaft from the upper breach with dust, weak lamp pools and
    their floor glints, the pod's cold-white glow, dark foreground silhouettes, vignette."""
    mood = mood or present_mood()
    c = tint(s.canvas, mood['tint'])
    rng = np.random.default_rng(7)
    if s.has('light_shaft_a'):
        sh = s.img('light_shaft_a')
        layer = Image.new('RGBA', c.size, (0, 0, 0, 0))
        layer.alpha_composite(sh, (150, ROW1_BOTTOM - 190))
        c = add(c, _gain(layer, mood['shaft_gain']))
        dust = Image.new('RGBA', c.size, (0, 0, 0, 0))
        dd = ImageDraw.Draw(dust)
        for _ in range(120):
            yy = rng.uniform(220, GROUND - 6)
            t = (yy - 220) / (GROUND - 220)
            xx = rng.uniform(200 + t * 170, 470 + t * 330)
            dd.point((int(xx), int(yy)), fill=tuple(mood['dust']) + (int(rng.uniform(60, 150)),))
        c.alpha_composite(dust)
    on = {'cage', 'hanging', 'strips'} if lit is None else set(lit)
    for name, (x, y), grp in (('light_lamp_pool_a', (680 + 21, 432 + 44), 'cage'),
                              ('light_lamp_pool_small_a', (1032 + 24, 150 + 84), 'hanging')):
        if s.has(name) and grp in on:
            g = s.img(name)
            layer = Image.new('RGBA', c.size, (0, 0, 0, 0))
            layer.alpha_composite(g, (x - g.width // 2, y - g.height // 2))
            c = add(c, _gain(layer, mood['lamp_gain']))
    if s.has('light_floor_glint_a'):
        g = s.img('light_floor_glint_a')
        for x, grp in ((700, 'cage'), (1056, 'hanging')):
            if grp not in on:
                continue
            layer = Image.new('RGBA', c.size, (0, 0, 0, 0))
            layer.alpha_composite(g, (x - g.width // 2, GROUND + 6 - g.height // 2))
            c = add(c, _gain(layer, mood['lamp_gain']))
    if s.has('light_pod_a'):
        g = s.img('light_pod_a')
        layer = Image.new('RGBA', c.size, (0, 0, 0, 0))
        layer.alpha_composite(g, (30 + 91 - g.width // 2, GROUND - 70 - g.height // 2))
        c = add(c, layer)
    fog = Image.new('RGBA', c.size, (0, 0, 0, 0))
    fd = ImageDraw.Draw(fog)
    for i in range(6):
        y0 = GROUND - 60 + i * 10
        fd.rectangle((0, y0, W, y0 + 10), fill=tuple(mood['fog']) + (8 + i * 3,))
    c.alpha_composite(fog)
    for n, x, y, flip in (('fg_rubble_a', -50, None, False), ('fg_heap_a', 60, None, False),
                          ('fg_rubble_a', 1170, None, True), ('fg_heap_a', 1090, None, True),
                          ('fg_vines_a', 1190, -30, False), ('fg_cables_a', 40, -40, False)):
        if s.has(n):
            im = s.img(n, flip)
            paste_any(c, im, x, H - im.height + 40 if y is None else y)
    return vignette(c, mood['vignette'])


MEM_MOOD_DEFAULT = {'tint': (0.86, 0.89, 0.92), 'band': (150, 176, 196), 'band_alphas': (14, 10, 6),
                    'reflection': 46, 'vignette': 70}


def memory_mood():
    """The Memory frame grade: picks/memory.json "mood" over the v2 defaults. Look B (lead 2026-10-27)
    sets a neutral tint and no top band: light must not wash the background out."""
    pk = json.load(open(os.path.join(SRC, 'picks', 'memory.json'), encoding='utf-8'))
    m = dict(MEM_MOOD_DEFAULT)
    m.update({k: tuple(v) if isinstance(v, list) else v for k, v in pk.get('mood', {}).items()})
    return m


def light_memory(s, mood=None):
    """Memory grade: steady and even. No pools, no shaft, no dust; an optional soft top light band and the
    polished floor's faint reflection of Elias. The art carries the colour, so the grade stays light."""
    mood = mood or memory_mood()
    c = tint(s.canvas, mood['tint'])
    if mood['band']:
        band = Image.new('RGBA', c.size, (0, 0, 0, 0))
        bd = ImageDraw.Draw(band)
        for i, al in enumerate(mood['band_alphas']):
            bd.rectangle((0, 70 + i * 40, W, 70 + (i + 1) * 40), fill=tuple(mood['band']) + (al,))
        c = add(c, band)
    el = Image.open(ELIAS).convert('RGBA').transpose(Image.FLIP_TOP_BOTTOM)
    a = np.array(el)
    a[..., 3] = (a[..., 3] > 0) * mood['reflection']
    paste_any(c, Image.fromarray(a, 'RGBA'), LAYOUT['elias_x'], GROUND + 2)
    return vignette(c, mood['vignette'])


def paste_any(dst, im, x, y):
    cx, cy = max(0, -x), max(0, -y)
    cx1, cy1 = min(im.width, dst.width - x), min(im.height, dst.height - y)
    if cx1 > cx and cy1 > cy:
        dst.alpha_composite(im.crop((cx, cy, cx1, cy1)), (x + cx, y + cy))


def side_by_side(kit, a, b, out):
    A, B = Image.open(a).convert('RGB'), Image.open(b).convert('RGB')
    c = Image.new('RGB', (A.width, A.height * 2 + 8), (16, 16, 16))
    c.paste(A, (0, 0)); c.paste(B, (0, A.height + 8))
    c.save(out)


def wipe(a, b, out, xs=(420, 860)):
    """Correspondence check: the same coordinates, Present left of the seam and Memory right of it, at a few
    seam positions stacked. The seam is the transition's thin near-white line with a cyan edge."""
    A, B = Image.open(a).convert('RGB'), Image.open(b).convert('RGB')
    rows = []
    for x in xs:
        c = A.copy()
        c.paste(B.crop((x, 0, B.width, B.height)), (x, 0))
        d = ImageDraw.Draw(c)
        d.line((x, 0, x, c.height), fill=(232, 240, 242), width=2)
        d.line((x + 2, 0, x + 2, c.height), fill=(63, 224, 245), width=1)
        rows.append(c)
    sheet = Image.new('RGB', (A.width, len(rows) * (A.height + 8) - 8), (16, 16, 16))
    for i, r in enumerate(rows):
        sheet.paste(r, (0, i * (A.height + 8)))
    sheet.save(out)


def flicker_preview(kit, out, box=(300, 60, 1180, 700), seconds=4.8, step=4):
    """Review animation of the failing lamps: the frame is rendered with every lamp group off and with each
    group alone on; each animation frame adds the groups back by their manifest flicker pattern
    (on 1.0, dim 0.45, off 0), sampled every `step` physics ticks. Review only (GIF, one shared palette)."""
    man = {e['file']: e for e in json.load(open(os.path.join(kit, 'present', 'manifest.json'), encoding='utf-8'))['pieces']}
    pat = {g: man['env_outerlab_pre_' + n + '.png']['flicker'] for g, n in
           (('cage', 'prop_lamp_cage_a'), ('hanging', 'prop_lamp_hanging_a'), ('strips', 'wall_bay_plain_a'))}
    base = np.array(frame(kit, 'present', None, lit=set()).convert('RGB')).astype(np.float32)
    contrib = {g: np.array(frame(kit, 'present', None, lit={g}).convert('RGB')).astype(np.float32) - base
               for g in pat}
    level = {'on': 1.0, 'dim': 0.45, 'off': 0.0}

    def state(p, t):
        t %= sum(d for _, d in p)
        for st, d in p:
            if t < d:
                return level[st]
            t -= d
        return 1.0
    frames = []
    for k in range(int(seconds * 60 / step)):
        f = base.copy()
        for g, p in pat.items():
            f += contrib[g] * state(p, k * step)
        frames.append(Image.fromarray(np.clip(f, 0, 255).astype(np.uint8)).crop(box))
    on_all = Image.fromarray(np.clip(base + sum(contrib.values()), 0, 255).astype(np.uint8)).crop(box)
    pal = Image.fromarray(np.concatenate([np.array(on_all), np.array(frames[0])], 0)).quantize(255, method=Image.Quantize.MEDIANCUT)
    q = [fr.quantize(palette=pal, dither=Image.Dither.NONE) for fr in frames]
    q[0].save(out, save_all=True, append_images=q[1:], duration=int(1000 * step / 60), loop=0, optimize=False)


GROUPS = [('wall_', 'column'), ('ceiling', 'girder', 'duct', 'fixture'), ('floor', 'platform', 'oneway', 'stairs', 'ramp'),
          ('prop_pod', 'prop_anchor', 'prop_stool', 'prop_console', 'prop_terminal', 'prop_junction', 'prop_power', 'prop_breaker', 'prop_lever'),
          ('prop_lamp', 'prop_beacon', 'prop_locker', 'prop_cart', 'prop_gurney', 'prop_cabinet'),
          ('prop_pipe', 'prop_cables', 'prop_drum', 'prop_vines', 'prop_moss', 'prop_weeds', 'prop_tree', 'prop_roots'),
          ('prop_rubble', 'prop_panel', 'prop_chair', 'prop_grille', 'prop_crate', 'decal', 'fx_', 'prop_blast', 'prop_door', 'collapse',
           'prop_argus', 'prop_vent', 'hatch', 'gantry', 'tower', 'bridge', 'prop_pin'),
          ('far_tower', 'far_'), ('mid_',), ('sky', 'light', 'fg_')]


def kit_sheet(kit, layer, out, width=2400):
    """Every piece of a layer at 1:1 on mid grey, grouped by role, Elias at the start of each group."""
    man = json.load(open(os.path.join(kit, layer, 'manifest.json'), encoding='utf-8'))
    prefix = '_'.join(man['pieces'][0]['file'].split('_')[:3]) + '_'
    names = [p['file'][len(prefix):-4] for p in man['pieces']]
    el = Image.open(ELIAS).convert('RGBA')
    used, rows = set(), []
    for g in GROUPS:
        sel = [n for n in names if n not in used and n.startswith(g)]
        used.update(sel)
        if sel:
            rows.append(sel)
    rest = [n for n in names if n not in used]
    if rest:
        rows.append(rest)
    blocks = []
    for sel in rows:
        line, x, h, lines = [], el.width + 16, el.height, []
        for n in sel:
            im = Image.open(os.path.join(kit, layer, prefix + n + '.png')).convert('RGBA')
            if n.startswith('sky') or n.endswith('strip_a'):
                im = im.resize((im.width // 3, im.height // 3), Image.NEAREST)
            if x + im.width > width and line:
                lines.append((line, h)); line, x, h = [], el.width + 16, el.height
            line.append((x, im)); x += im.width + 10; h = max(h, im.height)
        lines.append((line, h))
        for line, h in lines:
            b = Image.new('RGBA', (width, h + 12), (104, 104, 104, 255))
            b.alpha_composite(el, (0, h + 6 - el.height))
            for x, im in line:
                if im.getpixel((0, 0))[3] == 0 or True:
                    b.alpha_composite(im, (x, h + 6 - im.height))
            blocks.append(b)
    sheet = Image.new('RGBA', (width, sum(b.height + 6 for b in blocks)), (40, 40, 40, 255))
    y = 0
    for b in blocks:
        sheet.alpha_composite(b, (0, y)); y += b.height + 6
    sheet.convert('RGB').save(out)


def all_previews(kit):
    pv = os.path.join(kit, 'previews')
    os.makedirs(pv, exist_ok=True)
    joint_sample(kit)
    review_present_sample(kit)
    frame(kit, 'present', os.path.join(pv, 'pre_target_frame.png'), os.path.join(pv, 'pre_target_frame_gapcheck.png'))
    flicker_preview(kit, os.path.join(pv, 'pre_lamp_flicker.gif'))
    kit_sheet(kit, 'present', os.path.join(pv, 'pre_kit_sheet.png'))
    if os.path.exists(os.path.join(kit, 'memory', 'manifest.json')):
        frame(kit, 'memory', os.path.join(pv, 'mem_target_frame.png'), os.path.join(pv, 'mem_target_frame_gapcheck.png'))
        side_by_side(kit, os.path.join(pv, 'pre_target_frame.png'), os.path.join(pv, 'mem_target_frame.png'),
                     os.path.join(pv, 'pre_vs_mem_target_frame.png'))
        wipe(os.path.join(pv, 'pre_target_frame.png'), os.path.join(pv, 'mem_target_frame.png'),
             os.path.join(pv, 'pre_mem_wipe.png'))
        kit_sheet(kit, 'memory', os.path.join(pv, 'mem_kit_sheet.png'))
