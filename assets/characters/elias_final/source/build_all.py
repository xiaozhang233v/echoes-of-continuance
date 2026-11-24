"""Elias v2: every motion as 88-art-px pixel art on one palette, timed (60 Hz), with root motion and VFX.
ELIAS_BH=120 (pix_rows.py): the same at 120 art px, written to out_<set>_bh120/.

Inputs: sprite-gen extracted rows (v2_stowed, v2_armed, run_attacks), the S1 / key A stills.
Outputs (out/): <action>.gif (x3, game speed), <action>_sheet.png + actions.json (for the board),
frames/<state>_<i>.png (the clean pixel drawings, no VFX), contact sheets.
"""
import json, os, subprocess, sys, numpy as np
from pathlib import Path
from PIL import Image, ImageDraw
from scipy import ndimage
from sprite_gen_paths import venv_executable

HERE = Path(__file__).parent
SG = HERE.parent
DESIGN = HERE.parent / 'design'                    # assets/characters/elias_final/design
SET = os.environ.get('ELIAS_SET', 'v6')                # v6 = exported set; v7 = 24-drawing run + cross-row in-betweens;
                                                        # v8 = v7 + despeckled pixels + locked run head (headlock.py);
                                                        # v9 = v8 pixels + designed upper-body bob and a head riding it (runbody.py);
                                                        # v10 = v9 + shoulder and upper-arm pass (armfix.py)
                                                        # final = v6 look, run in-betweened to 48 drawings (inbetween_final.py)
sys.path.insert(0, str(HERE))
import pix_rows as PR                                   # head_scale, down, pixel, cyan_mask; ELIAS_BH (BH, SC, sc, sci)
OUT = HERE / (('out' if SET == 'v6' else f'out_{SET}') + PR.SUFFIX); (OUT / 'frames').mkdir(parents=True, exist_ok=True)

K = PR.K
BH = PR.BH
ROWS = {  # state -> run dir
    'run16': 'v6_run', 'run': 'v6_run', 'run_start': 'v2_stowed', 'run_stop': 'v2_stowed', 'turn': 'v2_stowed',
    'crouch': 'v2_stowed', 'slide': 'v2_stowed', 'jump': 'v2_stowed', 'double_jump': 'v2_stowed',
    'heavy_land': 'v2_stowed', 'push': 'v2_stowed', 'pulse': 'v2_stowed', 'hurt': 'v2_stowed', 'death': 'v2_stowed',
    'interact': 'v2_stowed', 'draw_slash': 'v4_draw',
    'slash2a': 'v3_armed', 'slash2b': 'v3_armed', 'stow': 'v2_armed',
    'thrust3': 'run_attacks', 'air_slash': 'run_attacks', 'plunge': 'run_attacks'}
if SET in ('v7', 'v8', 'v9', 'v10'): ROWS['run24'] = 'v7_run'
if SET == 'final': ROWS['run48'] = 'final_run'
if SET == 'final' and PR.SC != 1: ROWS['pinned'] = 'final_pin/rows'   # 2026-10-27 reactions row, 120 px set only
if SET == 'final' and PR.SC != 1:                       # 2026-10-28 shot reaction rows (final_shot/), 120 px set only
    ROWS.update({s: 'final_shot/rows' for s in ('shot_hit', 'shot_hit_air') if (HERE / 'final_shot/rows/frames' / s).exists()})
if SET == 'final' and PR.SC != 1 and (HERE / 'final_shock/rows/frames/shocked').exists():
    ROWS['shocked'] = 'final_shock/rows'                # 2026-10-28 Arc paralysis row (final_shock/), 120 px set only
STILLS = {'idle': (DESIGN / 'identity' / 'S1_idle_cut.png', 0.99), 'armed': (None, 1.0)}

# final_combo/tool_track.json and combo_scale.json: calibrated against the 120-px
# idle_armed head and scale_final_v3.json's stow density. Do not rescale per pose.
COMBO_DENSITY = 5.993983926191674


def combo_clean(img):
    """Remove the extracted magenta fringe before palette sampling; retain cyan."""
    a = np.array(img.convert('RGBA')); rgb = a[..., :3].astype(int)
    spill = np.maximum(np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1], 0)
    for channel in (0, 2): a[..., channel] = np.maximum(rgb[..., channel] - spill, 0)
    return a


def combo_pixel(img, pal, tool=None, density=COMBO_DENSITY):
    """Existing area sampler / palette, with the weapon's 1-px rim inside its 46-px silhouette.

    An outside rim would enlarge the approved 46-px weapon to 48 px. Body pixels
    keep the usual outside rim. A separately rendered tool identifies its visible
    edge, so the hands and body retain their approved foreground occlusion.
    """
    cov, rgb, cyan = PR.down(combo_clean(img), 1 / density)
    p = PR.pixel(cov, rgb, cyan, pal)
    base = np.pad((cov > .5) | (cyan > .2), 1)
    if tool is None:
        tool_cov, tool_rgb, tool_cyan = cov, rgb, cyan
    else:
        tool_cov, tool_rgb, tool_cyan = PR.down(combo_clean(tool), 1 / density)
    tool_mask = np.pad((tool_cov > .5) | (tool_cyan > .2), 1)
    cross = ndimage.generate_binary_structure(2, 1)
    p[(p[..., 3] > 0) & ~base & ndimage.binary_dilation(tool_mask, cross)] = 0
    edge = tool_mask & ~ndimage.binary_erosion(tool_mask, cross)
    visible = np.pad(np.max(np.abs(rgb - tool_rgb), axis=2) < 12, 1)
    edge &= visible & base & ~np.pad(cyan > .2, 1)
    p[edge, :3] = PR.OUTLINE
    ys, xs = np.nonzero(p[..., 3]); box = (int(xs.min()), int(ys.min()), int(xs.max()+1), int(ys.max()+1))
    return Image.fromarray(p).crop(box), box


def combo_point(point, source_size, crop, density=COMBO_DENSITY):
    """High-resolution point -> cropped art-pixel coordinates, matching PR.down."""
    pad = int(np.ceil(2 * density)); height = source_size[1] + pad
    sample_top = height - int(height / density) * density
    return (point[0] / density + 1 - crop[0],
            (point[1] + pad - sample_top) / density + 1 - crop[1])


def pixelate_combo_master():
    """The shared 46-px RGBA weapon and its grip in pixel-image coordinates."""
    track = json.loads((HERE / 'final_combo/tool_track.json').read_text(encoding='utf-8'))
    master = Image.open(HERE / 'final_combo/tool_master.png').convert('RGBA')
    density = master.width / 46
    pixel, crop = combo_pixel(master, Image.open(HERE / 'final_air/pal_v6.png'), density=density)
    assert pixel.width == 46, pixel.size
    return pixel, combo_point(track['master']['grip'], master.size, crop, density)


# Grip, clockwise angle, exposed old weapon, foreground fingers; coordinates are
# the existing 120-px drawings. The seven later stow drawings hide the weapon
# behind the head/scarf: leave them untouched and report them for manual cleanup.
COMBO_HELD = {
    'armed': ((27, 75), 25, [(28,71),(35,74),(41,74),(55,80),(55,86),(49,92),(44,92),(36,85),(29,83)], [(22,68),(28,68),(30,76),(28,80),(22,77)]),
    'tw_armed__stow_0_1': ((22,64), 25, [(22,61),(28,62),(34,63),(49,70),(51,74),(45,80),(40,82),(31,76),(25,74)], [(16,57),(23,58),(24,64),(22,67),(16,65)]),
    'tw_armed__stow_0_2': ((24,64), 25, [(24,61),(31,62),(38,64),(53,69),(52,76),(47,80),(39,81),(33,76),(26,74)], [(17,56),(24,57),(26,64),(24,67),(18,65)]),
    'stow_0': ((25,63), 22, [(25,60),(32,60),(43,64),(55,67),(55,74),(49,79),(42,80),(35,76),(28,72)], [(19,54),(26,56),(28,63),(26,66),(20,63)]),
    'tw_stow_0__stow_1_m': ((14,10), 116, [(9,10),(15,15),(16,22),(10,30),(14,33),(10,37),(4,35),(0,30),(0,25),(5,16)], [(10,6),(15,4),(18,9),(18,13),(14,15),(10,11)]),
    'stow_1': ((23,10), 116, [(15,9),(22,13),(20,24),(18,30),(11,39),(4,37),(0,33),(0,25),(7,17)], [(18,5),(24,4),(29,9),(29,13),(24,15),(20,12)]),
}


def combo_held_weapon(im, key):
    """Overlay the master only when exporting idle_armed/stow; shared sources stay intact."""
    cfg = COMBO_HELD.get('armed' if key.startswith('armed_b') else key)
    if cfg is None or BH != 120: return im, 0, 0
    grip, angle, erase, fingers = cfg
    if key.startswith('armed_b'):
        cyan = PR.cyan_mask(np.asarray(im)); cyan[:75] = False
        yy, xx = np.nonzero(cyan)
        # The old weapon light follows the baked breathing; frame 00 is the reference.
        dx, dy = round(float(xx.mean()) - 39.2222222222), round(float(yy.mean()) - 85.7777777778)
        grip = (grip[0] + dx, grip[1] + dy)
        erase = [(x + dx, y + dy) for x, y in erase]
        fingers = [(x + dx, y + dy) for x, y in fingers]
    tool, (gx, gy) = pixelate_combo_master()
    pad = tool.width + 2
    canvas = Image.new('RGBA', (im.width + 2 * pad, im.height + 2 * pad)); canvas.paste(im, (pad, pad))
    body, hand = np.array(canvas), np.array(canvas)
    for polygon, target, outside in ((erase, body, False), (fingers, hand, True)):
        mask = Image.new('L', canvas.size)
        ImageDraw.Draw(mask).polygon([(x + pad, y + pad) for x, y in polygon], fill=255)
        target[(np.asarray(mask) == 0) if outside else (np.asarray(mask) > 0)] = 0
    c, s = np.cos(np.radians(angle)), np.sin(np.radians(angle)); dx, dy = grip[0] + pad, grip[1] + pad
    rotated = tool.transform(canvas.size, Image.Transform.AFFINE,
                             (c, s, gx - c * dx - s * dy, -s, c, gy + s * dx - c * dy),
                             resample=Image.Resampling.NEAREST)
    canvas = Image.fromarray(body); canvas.alpha_composite(rotated); canvas.alpha_composite(Image.fromarray(hand))
    box = canvas.getbbox()
    return canvas.crop(box), box[0] - pad, box[1] - pad


def pixelate_combo():
    """Only the 21 approved drawings; never rebuild unrelated animation rows."""
    assert SET == 'final' and BH == 120
    sys.path.insert(0, str(HERE / 'final_combo'))
    from compose_combo import render_tool
    track = json.loads((HERE / 'final_combo/tool_track.json').read_text(encoding='utf-8'))
    assert abs(track['source_px_per_art_px'] - COMBO_DENSITY) < 1e-12
    pal = Image.open(HERE / 'final_air/pal_v6.png')
    master = Image.open(HERE / 'final_combo/tool_master.png').convert('RGBA')
    meta = {}
    for record in track['frames']:
        key = 'combo_' + record['id']
        source = Image.open(HERE / 'final_combo/composed' / (record['id'] + '.png')).convert('RGBA')
        tool, _ = render_tool(master, track['master']['grip'], record, track['master']['shared_scale'],
                              record['output_grip_px'], source.size, COMBO_DENSITY)
        pixel, crop = combo_pixel(source, pal, tool)
        pixel.save(OUT / 'frames' / (key + '.png'))
        meta[key] = dict(crop=list(crop), source_size=list(source.size), size=list(pixel.size))
    assert len(meta) == 21
    (OUT / 'frames/combo_meta.json').write_text(json.dumps(meta, indent=1), encoding='utf-8')
    print('combo pixel drawings:', len(meta), 'density:', COMBO_DENSITY)


def pixelate_deflect():
    """Five approved shield-recoil drawings through the same 120-px combo sampler."""
    assert SET == 'final' and BH == 120
    sys.path.insert(0, str(HERE / 'final_combo'))
    from compose_combo import render_tool
    source_dir = HERE / 'final_combo/deflect'
    track = json.loads((source_dir / 'compose-report.json').read_text(encoding='utf-8'))
    assert abs(track['source_px_per_art_px'] - COMBO_DENSITY) < 1e-12
    pal = Image.open(HERE / 'final_air/pal_v6.png')
    master = Image.open(HERE / 'final_combo/tool_master.png').convert('RGBA')
    meta = {}
    for record in track['frames']:
        key = 'deflect_' + record['id']
        source = Image.open(source_dir / 'composed' / (record['id'] + '.png')).convert('RGBA')
        tool, _ = render_tool(master, track['master']['grip'], record, track['master']['shared_scale'],
                              record['output_grip_px'], source.size, COMBO_DENSITY)
        pixel, crop = combo_pixel(source, pal, tool)
        pixel.save(OUT / 'frames' / (key + '.png'))
        meta[key] = dict(crop=list(crop), source_size=list(source.size), size=list(pixel.size))
    assert len(meta) == 5
    (OUT / 'frames/deflect_meta.json').write_text(json.dumps(meta, indent=1), encoding='utf-8')
    print('deflect pixel drawings:', len(meta), 'density:', COMBO_DENSITY)

# ---------------------------------------------------------------- pixel drawings
def load_rows():
    frames, scales = {}, {}
    for state, run in ROWS.items():
        d = HERE / run / 'frames' / state
        if state == 'run16': d = HERE / 'v6_run' / 'derived' / 'run16'
        if state == 'run24': d = HERE / 'v7_run' / 'derived' / 'run24'
        if state == 'run48': d = HERE / 'final_run' / 'derived' / 'run48'
        if not d.exists():
            print('missing row', state); continue
        fs = sorted(d.glob('frame-*.png'), key=lambda p: int(p.stem.split('-')[1]))
        frames[state] = [np.asarray(Image.open(p).convert('RGBA')) for p in fs]
        cache = HERE / f'scale_v2_{state}.json'
        if state in ('run16', 'run', 'run24', 'run48'): cache = HERE / 'scale_v6_run.json'
        if cache.exists():
            ms = json.load(open(cache))
        else:
            ms = [PR.head_scale(f.astype(np.float32) / 255) for f in frames[state]]
            json.dump(ms, open(cache, 'w'))
        top = max(v for v, _ in ms)
        scales[state] = float(np.median([k for v, k in ms if v >= top - 0.08]))
        final = HERE / 'scale_final_v3.json'              # median of head match, rigid-part match and silhouette area
        if final.exists() and isinstance(json.load(open(final)).get(state), float):
            scales[state] = json.load(open(final))[state]
        if state in ('run24', 'run48'): scales[state] = json.load(open(final))['run']
        print(f'{state:12s} scale {scales[state]:.3f}  best {top:.2f}')
    idx = HERE / 'tweens_v7' / 'index.json'
    if SET in ('v7', 'v8', 'v9', 'v10') and idx.exists():                        # cross-row in-betweens, each at the scale it was drawn at
        for name, e in json.load(open(idx)).items():
            frames[name] = [np.asarray(Image.open(HERE / 'tweens_v7' / f'{name}.png').convert('RGBA'))]; scales[name] = e['scale']
    return frames, scales


def still_frames():
    s1 = np.asarray(Image.open(STILLS['idle'][0]).convert('RGBA'))
    a = np.asarray(Image.open(DESIGN / 'identity' / 'key_A_cut.png').convert('RGBA'))
    ys, xs = np.nonzero(a[..., 3]); a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return {'idle': ([s1], 0.99), 'armed': ([a], 1.0)}


def pixelate_all():
    frames, scales = load_rows()
    for k, (fr, sc) in still_frames().items():
        frames[k], scales[k] = fr, sc
    downs = {s: [PR.down(f, 1 / (scales[s] * K)) for f in frames[s]] for s in frames}
    if PR.SC == 1:
        pal_rows = [v for s, v in downs.items() if not (SET == 'final' and s in ('run48', 'pinned'))]   # final keeps the v6 palette exactly
        stack = np.concatenate([np.clip(d[1], 0, 255)[d[0] > .5] for v in pal_rows for d in v])[None].astype(np.uint8)
        pal = Image.fromarray(stack).quantize(colors=29, method=Image.Quantize.MEDIANCUT)
    else:                                                # other heights: the same 29 colours (the 88 median cut, saved)
        pal = Image.open(HERE / 'final_air' / 'pal_v6.png')
    meta = {}
    for s, v in downs.items():
        meta[s] = []
        for i, d in enumerate(v):
            p = PR.pixel(*d, pal)
            if SET in ('v8', 'v9', 'v10'):             # v8+: clear isolated pixels (they crawl from drawing to drawing)
                import pixclean; p = pixclean.despeckle_rgba(p)
            ys, xs = np.nonzero(p[..., 3]); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
            crop = p[y0:y1, x0:x1]
            a = crop[..., 3] > 0
            low = a[int(a.shape[0] * 0.8):]                  # foot centroid = horizontal anchor
            ax = float(np.nonzero(low)[1].mean()) if low.any() else a.shape[1] / 2
            Image.fromarray(crop).save(OUT / 'frames' / f'{s}_{i}.png')
            meta[s].append({'w': int(x1 - x0), 'h': int(y1 - y0), 'ax': round(ax, 1)})
    if len(meta.get('shocked', [])) > 2:                 # 2026-10-28: feet planted through the shocked tremble
        sys.path.insert(0, str(HERE / 'final_shock')); import lock_legs
        meta['shocked'][2] = lock_legs.lock(OUT / 'frames' / 'shocked_1.png', OUT / 'frames' / 'shocked_2.png')
    json.dump({'scales': scales, 'frames': meta}, open(OUT / 'frames' / 'meta.json', 'w'), indent=1)
    if SET == 'final' and PR.SC == 1:                    # the in-between drawings, pixelated once from final_tweens/hires
        import shutil
        for f in (HERE / 'final_tweens' / 'px').glob('tw_*.png'): shutil.copy(f, OUT / 'frames' / f.name)
    elif SET == 'final':
        pixelate_tweens(pal)
    return meta


def pixelate_tweens(pal):
    """final_tweens/px/ at another body height: each high-res in-between back on its working canvas (hires/crops.json),
    then the same pixelation at its pair's scale. At 88 this reproduces final_tweens/px/ exactly (checked 2026-10-26)."""
    hi = HERE / 'final_tweens' / 'hires'
    for k, c in json.load(open(hi / 'crops.json')).items():
        cv = Image.new('RGBA', tuple(c['canvas'])); cv.paste(Image.open(hi / f'{k}.png').convert('RGBA'), (c['x'], c['y']))
        p = PR.pixel(*PR.down(np.asarray(cv), 1 / (c['scale'] * K)), pal); ys, xs = np.nonzero(p[..., 3])
        Image.fromarray(p[ys.min():ys.max() + 1, xs.min():xs.max() + 1]).save(OUT / 'frames' / f'{k}.png')


def breathe(state, n, cfg):
    """Idle breathing baked by sprite-gen's own engine (its venv interpreter)."""
    code = (
        "import sys, json; from PIL import Image; from sprite_gen.effects.breathe import bake_breathe_sequence\n"
        f"src = Image.open(r'{OUT / 'frames' / (state + '_0.png')}').convert('RGBA')\n"
        f"pad = Image.new('RGBA', (src.width + {PR.sci(8)}, src.height + {PR.sci(8)})); pad.paste(src, ({PR.sci(4)}, {PR.sci(8)}))\n"
        f"out, ph = bake_breathe_sequence([pad] * {n}, json.loads('{json.dumps(cfg)}'))\n"
        f"[im.save(r'{OUT / 'frames'}' + '/' + '{state}_b%02d.png' % i) for i, im in enumerate(out)]\n"
        "print(len(out), [round(p, 3) for p in ph])\n")
    py = venv_executable('python')
    r = subprocess.run([py, '-c', code], capture_output=True, text=True, env={'PYTHONIOENCODING': 'utf-8', 'SYSTEMROOT': 'C:\\Windows'})
    print('breathe', state, r.stdout.strip()[:120], r.stderr.strip()[-300:])


# ---------------------------------------------------------------- VFX (art px, stage coords)
WHITE, MINT, TEAL = (255, 255, 255, 255), (191, 243, 234, 255), (95, 201, 192, 255)
BONE, DUST, CYAN, CYAN_D = (234, 227, 210, 255), (176, 166, 148, 255), (120, 236, 255, 255), (46, 170, 200, 255)
SW, SH, GROUND = PR.sci(256), PR.sci(236), PR.sci(220)   # lengths below are art px at 88, scaled by PR.sc / PR.sci;
                                                           # 1-px rims, outlines and dither patterns stay 1 px


def put(img, x, y, c):
    x, y = int(round(x)), int(round(y))
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), c)


def crescent(layer, C, r0, r1, a0, a1, thick, level, ry_k=1.0):
    """Swept crescent around C from angle a0 to a1 (deg, y up); radius r0->r1; thin tail, thick head.
    level 0 = full, 1 = thinner + broken, 2 = scattered remnants near the head."""
    n = max(12, int(abs(a1 - a0) / 3))
    mask = Image.new('L', (SW, SH)); d = ImageDraw.Draw(mask)
    pts_o, pts_i = [], []
    for k in range(n + 1):
        u = k / n
        if level >= 1 and u < 0.35 * level: continue
        a = np.radians(a0 + (a1 - a0) * u); r = r0 + (r1 - r0) * u
        t = thick * (0.12 + 0.88 * u ** 0.75) * (1.0, 0.6, 0.35)[level]
        pts_o.append((C[0] + np.cos(a) * r, C[1] - np.sin(a) * r * ry_k))
        pts_i.append((C[0] + np.cos(a) * (r - t), C[1] - np.sin(a) * (r - t) * ry_k))
    for o0, o1, i1, i0 in zip(pts_o[:-1], pts_o[1:], pts_i[1:], pts_i[:-1]):
        d.polygon([o0, o1, i1, i0], fill=255)
    s = np.asarray(mask) > 0
    if level == 2:
        s = s & ((np.indices(s.shape).sum(0) % 3) == 0)
    edge = ndimage.binary_dilation(s, ndimage.generate_binary_structure(2, 1)) & ~s
    core = ndimage.binary_erosion(s, iterations=1)
    arr = np.asarray(layer).copy()
    arr[edge] = TEAL; arr[s] = MINT; arr[core] = WHITE
    layer.paste(Image.fromarray(arr))


def sparks(layer, P, k, n=6, seed=0):
    for i in range(n):
        a = (i / n) * 2 * np.pi + seed
        for j in range(PR.sci(2 + (i % 2))):
            r = PR.sc(3 + k * 3) + j
            put(layer, P[0] + np.cos(a) * r, P[1] - np.sin(a) * r, WHITE if j == 0 else MINT)


def disc(layer, cx, cy, r, core, rim):
    ri = int(np.ceil(r))
    for dy in range(-ri, ri + 1):
        for dx in range(-ri, ri + 1):
            d = (dx * dx + dy * dy) ** 0.5
            if d <= r - 0.6: put(layer, cx + dx, cy + dy, core)
            elif d <= r + 0.2: put(layer, cx + dx, cy + dy, rim)


def puff(layer, x, y, k, life=12, spread=1.0, n=3, up=True):
    """Round dust puffs (bone core, dusty rim) rolling out both ways and shrinking."""
    if k >= life: return
    for s in (-1, 1):
        for p in range(n):
            cx = x + s * PR.sc(3 + p * 5 + k * (1.0 + 0.5 * p) * spread)
            cy = y - PR.sc(1) - PR.sc(p * 0.8) - PR.sc(k * 0.3 * (p + 1) if up else 0)
            r = PR.sc((2.6 - p * 0.4) * (1 - k / life) + 0.6)
            disc(layer, cx, cy, r, BONE if k < life * 0.6 else DUST, DUST)


def ring(layer, x, y, rx, ry, c):
    for a in np.linspace(0, 2 * np.pi, max(24, int(rx * 4))):
        put(layer, x + np.cos(a) * rx, y + np.sin(a) * ry, c)


def tip_of(im, where='right', band=None):
    a = np.asarray(im)[..., 3] > 0
    if band: a = a.copy(); a[:band[0]] = False; a[band[1]:] = False
    ys, xs = np.nonzero(a)
    j = {'right': np.argmax(xs), 'left': np.argmin(xs), 'top': np.argmin(ys), 'bottom': np.argmax(ys)}[where]
    return float(xs[j]), float(ys[j])


# ---------------------------------------------------------------- sequencer
ANCHORS = {}


def sprite(key):
    """Drawing + horizontal anchor (foot centroid, or the torso for registered locomotion) + lift (art px)."""
    global ANCHORS
    if not ANCHORS and (OUT / 'frames' / 'anchors.json').exists():
        ANCHORS = json.load(open(OUT / 'frames' / 'anchors.json'))
    im = Image.open(OUT / 'frames' / f'{key}.png').convert('RGBA')
    if key in ANCHORS:
        return im, ANCHORS[key]['ax'], ANCHORS[key]['lift']
    a = np.asarray(im)[..., 3] > 0; low = a[int(a.shape[0] * 0.8):]
    ax = float(np.nonzero(low)[1].mean()) if low.any() else im.width / 2
    return im, ax, 0.0


def keep_cycles(steps, corr):
    """No smoothing inside a v7 run cycle: register.py already steadied those drawings (smoothing would undo it).
    Nor on the shocked tremble: its two drawings share their legs (final_shock/lock_legs.py), so placed by their own
    anchors the feet stay on the same pixels."""
    ks = [st['key'] for st in steps]
    return [0.0 if (k.startswith('run24_') and 0 < i < len(ks) - 1 and ks[i - 1].startswith('run24_') and ks[i + 1].startswith('run24_'))
            or k.startswith(('combo_', 'deflect_')) or k in ('shocked_1', 'shocked_2') else c for i, (k, c) in enumerate(zip(ks, corr))]


def flip_ax(key, w, ax):
    import register as RG
    if key.startswith(RG.TORSO) and '_D' in ANCHORS:
        return w - ax - 2 * ANCHORS['_D']
    return w - ax


def render(action):
    """action: dict(steps=[...], follow=bool, x0=..). step: dict(key, t (ticks), vx (screen px/s, start,end),
    y (art px above ground, callable(tick_in_step) or number), flip, fx=[callable(ctx)], shake, flash)."""
    stage_frames, durs, labels = [], [], []
    # --- pre-pass: torso track; grounded runs are smoothed so drawn stance changes do not jolt the body
    import register as RG
    TORSO = RG.TORSO
    xs, tors, grounded = [], [], []
    xx = 0.0
    for st in action['steps']:
        im0, ax0, _ = sprite(st['key'])
        if st.get('flip'): im0 = im0.transpose(Image.FLIP_LEFT_RIGHT); ax0 = flip_ax(st['key'], im0.width, ax0)
        v0, v1 = st.get('vx', (0, 0))
        for k in range(st['t']): xx += (v0 + (v1 - v0) * (k + 1) / st['t']) / 2 / 60
        a0 = np.asarray(im0)[..., 3] > 0; h0 = a0.shape[0]; band = a0[int(h0 * 0.15):int(h0 * 0.5)]
        tx0 = float(np.nonzero(band)[1].mean())
        xs.append(xx); tors.append(xx + tx0 - ax0); grounded.append(not st['key'].startswith(TORSO) and not st.get('y'))
    corr = [0.0] * len(tors)
    if len(tors) >= 3:
        seg = np.array(tors) - np.array(xs); sm = seg.copy()        # torso offset from the root, not world x
        for _ in range(4):
            sm[1:-1] = (sm[:-2] + 2 * sm[1:-1] + sm[2:]) / 4
        corr = [float(v) for v in (sm - seg)]
        corr = keep_cycles(action['steps'], corr)
    action['_debug'] = [{'key': st['key'], 'torso_x': t + c - x0, 'corr': c} for st, t, c, x0 in zip(action['steps'], tors, corr, xs)]
    x = 0.0; ticks_total = 0; step_i = -1
    fx_live = []                                           # persistent world-space effects: (spawn tick, func)
    hist = []
    for st in action['steps']:
        step_i += 1
        im, ax, lift = sprite(st['key'])
        ax -= corr[step_i]
        if st.get('flip'): im = im.transpose(Image.FLIP_LEFT_RIGHT); ax = flip_ax(st['key'], im.width, ax + corr[step_i]) - corr[step_i]
        v0, v1 = st.get('vx', (0, 0))
        T = st['t']
        # one drawing is held for T ticks; root moves every tick but the drawing is shown at its last-tick position
        for k in range(T):
            v = v0 + (v1 - v0) * (k + 1) / T
            x += v / 2 / 60
        yv = st.get('y', 0); y = (yv(T) if callable(yv) else yv) + lift
        cam = x - action.get('cam_x', PR.sci(96)) if action.get('follow') else -action.get('cam_x', PR.sci(96))
        left = int(round(x - cam - ax)); top = int(round(GROUND - im.height - y))
        if st.get('shake'): top += st['shake']
        ctx = {'im': im, 'left': left, 'top': top, 'x': x - cam, 'y': y, 'cam': cam, 'tick': ticks_total, 'hist': hist, 'step': st}
        bg = Image.new('RGBA', (SW, SH), (30, 40, 45, 255)); d = ImageDraw.Draw(bg)
        for gx in range(int(-cam) % 22 - 22, SW, 22):
            d.line([(gx, GROUND + 1), (gx, GROUND + (5 if ((gx + int(cam)) // 22) % 4 == 0 else 2))], fill=(58, 86, 96, 255))
        d.line([(0, GROUND), (SW, GROUND)], fill=(90, 140, 150, 255))
        for h, lab in action.get('guides', []):
            gy = GROUND - int(h * BH)
            for gx in range(0, SW, 4): d.point((gx, gy), fill=(70, 96, 104, 255))
        back = Image.new('RGBA', (SW, SH)); front = Image.new('RGBA', (SW, SH))
        for spawn, f, layer in list(fx_live):
            age = ticks_total - spawn
            if f(ctx, age, back if layer == 'back' else front) is False:
                fx_live.remove((spawn, f, layer))
        for f in st.get('fx', []):
            layer = getattr(f, 'layer', 'front'); persist = getattr(f, 'persist', False)
            if persist: fx_live.append((ticks_total, f, layer)); f(ctx, 0, back if layer == 'back' else front)
            else: f(ctx, 0, back if layer == 'back' else front)
        bg.alpha_composite(back)
        spr = im
        if st.get('flash'):
            w = np.asarray(im).copy(); w[w[..., 3] > 0, :3] = 255; spr = Image.fromarray(w)
        bg.alpha_composite(spr, (left, top))
        bg.alpha_composite(front)
        stage_frames.append(bg.convert('RGB')); durs.append(T); labels.append(st.get('label', ''))
        hist.append(ctx); ticks_total += T
    return stage_frames, durs, labels


def comp(dst, src, x, y):
    """alpha_composite that accepts offsets outside the destination."""
    sx, sy = max(0, -x), max(0, -y); x, y = max(0, x), max(0, y)
    w, h = min(src.width - sx, dst.width - x), min(src.height - sy, dst.height - y)
    if w > 0 and h > 0: dst.alpha_composite(src.crop((sx, sy, sx + w, sy + h)), (x, y))


def render_ticks(action):
    """Like render(), but one stage image per 60 Hz tick, the way the game shows it: the root (and a following
    camera, so the ground) moves every tick while each drawing is held for its ticks; jump heights are eased
    from step to step; effects are drawn once per drawing and kept in place in the world. Identical consecutive
    ticks are merged, so durs still add up to the action's ticks."""
    render(action)                                          # fills _debug (smoothing corrections)
    corr = [d['corr'] for d in action['_debug']]
    frames, durs, labels = [], [], []
    x = 0.0; ticks_total = 0; fx_live = []; hist = []; y_prev = None
    for step_i, st in enumerate(action['steps']):
        im, ax, lift = sprite(st['key']); ax -= corr[step_i]
        if st.get('flip'): im = im.transpose(Image.FLIP_LEFT_RIGHT); ax = flip_ax(st['key'], im.width, ax + corr[step_i]) - corr[step_i]
        if st.get('flash'):
            w = np.asarray(im).copy(); w[w[..., 3] > 0, :3] = 255; im = Image.fromarray(w)
        v0, v1 = st.get('vx', (0, 0)); T = st['t']
        xs = []
        for k in range(T): x += (v0 + (v1 - v0) * (k + 1) / T) / 2 / 60; xs.append(x)
        yv = st.get('y', 0); y_end = (yv(T) if callable(yv) else yv)
        y0 = y_end if y_prev is None else y_prev
        cam_of = (lambda xx: xx - action.get('cam_x', PR.sci(96))) if action.get('follow') else (lambda xx: -action.get('cam_x', PR.sci(96)))
        cam = cam_of(x)
        ctx = {'im': im, 'left': int(round(x - cam - ax)), 'top': int(round(GROUND - im.height - y_end - lift)) + (st.get('shake') or 0),
               'x': x - cam, 'y': y_end + lift, 'cam': cam, 'tick': ticks_total, 'hist': hist, 'step': st}
        back = Image.new('RGBA', (SW, SH)); front = Image.new('RGBA', (SW, SH))
        for spawn, f, layer in list(fx_live):
            if f(ctx, ticks_total - spawn, back if layer == 'back' else front) is False: fx_live.remove((spawn, f, layer))
        for f in st.get('fx', []):
            layer = getattr(f, 'layer', 'front')
            if getattr(f, 'persist', False): fx_live.append((ticks_total, f, layer))
            f(ctx, 0, back if layer == 'back' else front)
        for k in range(T):
            ck = cam_of(xs[k]); shift = int(round(cam - ck))
            yk = y0 + (y_end - y0) * (k + 1) / T
            bg = Image.new('RGBA', (SW, SH), (30, 40, 45, 255)); d = ImageDraw.Draw(bg)
            for gx in range(int(-ck) % 22 - 22, SW, 22):
                d.line([(gx, GROUND + 1), (gx, GROUND + (5 if ((gx + int(ck)) // 22) % 4 == 0 else 2))], fill=(58, 86, 96, 255))
            d.line([(0, GROUND), (SW, GROUND)], fill=(90, 140, 150, 255))
            for h, lab in action.get('guides', []):
                gy = GROUND - int(h * BH)
                for gx in range(0, SW, 4): d.point((gx, gy), fill=(70, 96, 104, 255))
            comp(bg, back, shift, 0)
            comp(bg, im, int(round(xs[k] - ck - ax)), int(round(GROUND - im.height - yk - lift)) + (st.get('shake') or 0))
            comp(bg, front, shift, 0)
            fr = bg.convert('RGB')
            if frames and fr.tobytes() == frames[-1].tobytes() and labels[-1] == st.get('label', ''): durs[-1] += 1
            else: frames.append(fr); durs.append(1); labels.append(st.get('label', ''))
        hist.append(ctx); ticks_total += T; y_prev = y_end
    return frames, durs, labels


def save_grid(name, frames, cols=16):
    rows = (len(frames) + cols - 1) // cols
    sheet = Image.new('RGB', (SW * min(cols, len(frames)), SH * rows))
    for i, f in enumerate(frames): sheet.paste(f, ((i % cols) * SW, (i // cols) * SH))
    sheet.save(OUT / f'{name}_tsheet.png', optimize=True)


def save_gif(name, frames, durs, z=3):
    big = [f.resize((SW * z, SH * z), Image.NEAREST) for f in frames]
    ms = [max(20, int(round(t * 1000 / 60 / 10)) * 10) for t in durs]
    big[0].save(OUT / f'{name}.gif', save_all=True, append_images=big[1:], duration=ms, loop=0)


def save_sheet(name, frames):
    sheet = Image.new('RGB', (SW * len(frames), SH))
    for i, f in enumerate(frames): sheet.paste(f, (i * SW, 0))
    sheet.save(OUT / f'{name}_sheet.png', optimize=True)


if __name__ == '__main__':
    if '--deflect-only' in sys.argv:
        pixelate_deflect()
    if '--combo-only' in sys.argv:
        pixelate_combo()
    if '--pixel' in sys.argv:
        pixelate_all()
        breathe('idle', 12, {'depth': 0.035, 'breaths': 2, 'lag': 0.1})
        breathe('armed', 12, {'depth': 0.035, 'breaths': 2, 'lag': 0.1})
        if SET == 'final' and PR.SC != 1:                # the 2026-10-14 air drawings at this height (88: final_air/px/)
            subprocess.run([sys.executable, str(HERE / 'final_air' / 'air.py'), 'jump_1b', 'jump_3b', 'fall_long_0', 'fall_long_1'],
                           check=True, cwd=HERE)
        if SET == 'final' and BH == 120:
            pixelate_combo()
            pixelate_deflect()
