"""Air drawings added 2026-10-14 (design/quick-specs/elias-motion-feel-tweak-2026-10-14.md §5), pixelated the v6 way.

jump_1b / jump_3b / fall_long_1 are flutter variants: only the scarf tail comes from the new drawing; every other pixel
is the original drawing's (jump_1 / jump_3 / fall_long_0), bit for bit. fall_long_0 is a new pose.
Scale: the new drawing's key-A head match relative to its reference drawing's, times the reference row's scale.
Run from source/:  python final_air/air.py [px|check]
ELIAS_BH (pix_rows.py): at another body height the drawings are pixelated at that height, the tail zones and padding
scale with it, and the results go to ../out_final_bh<BH>/air/ (build output) instead of px/ and report.json."""
import json, sys, numpy as np
from pathlib import Path
from PIL import Image
from scipy import ndimage
HERE = Path(__file__).parent; SRC = HERE.parent; sys.path.insert(0, str(SRC))
import pix_rows as PR

PAL = Image.open(HERE / 'pal_v6.png')
K = PR.K; OUTLINE = np.array(PR.OUTLINE, np.uint8); CYAN = np.array(PR.CYAN, np.uint8)
ROW_SCALE = 0.46711992811812025                           # scale_final_v3.json['jump']
HI = SRC / 'v2_stowed' / 'frames' / 'jump'
PAD = PR.sci(14)
PX = HERE / 'px' if PR.SC == 1 else SRC / f'out_final{PR.SUFFIX}' / 'air'
REPORT = HERE / 'report.json' if PR.SC == 1 else PX / 'report.json'
# drawing -> (new hi-res, reference hi-res, reference pixel drawing or None, tail zone in the reference's pixel coordinates
#             (x0, y0, x1, y1) at 88, padded by PAD at export time; None for a new pose)
JOBS = {
    'jump_1b':     ('raw/jump_1b.png', HI / 'frame-1.png', 'jump_1', (0, 0, 16, 21)),
    'jump_3b':     ('raw/jump_3b.png', HI / 'frame-3.png', 'jump_3', (0, 0, 15, 12)),
    'fall_long_0': ('raw/fall_long_0.png', HI / 'frame-3.png', None, None),
    'fall_long_1': ('raw/fall_long_1.png', HI / 'frame-3.png', 'fall_long_0', (13, 0, 25, 26)),
}


def load(p):
    p = Path(p); p = p if p.is_absolute() else HERE / p
    return np.asarray(Image.open(p).convert('RGBA'))


TWINS = {'fall_long_1': 'fall_long_0'}


def prescale(a, ref, twin=None):
    """Bring a new drawing to its reference's figure height (codex draws bigger), so the key-A head match stays in
    range (k 0.20-0.70); the head match then sets the exact scale."""
    hb = lambda x: np.ptp(np.nonzero(x[..., 3] > 0)[0]) + 1
    f = hb(ref) / hb(twin if twin is not None else a)
    if abs(f - 1) < 0.02: return a
    im = Image.fromarray(a); return np.asarray(im.resize((round(im.width * f), round(im.height * f)), Image.LANCZOS))


def pixel(a, scale):
    p = PR.pixel(*PR.down(a, 1 / (scale * K)), PAL); ys, xs = np.nonzero(p[..., 3])
    return p[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def scarfish(p):
    """Warm light colours: the scarf's cream, beige and tan (skin shares them; tail zones keep skin out)."""
    r, g, b = (p[..., c].astype(int) for c in range(3))
    return (p[..., 3] > 0) & (r >= 140) & (r - b >= 25) & ~((r == 120) & (g == 236))


def is_outline(p):
    return (p[..., 3] > 0) & (p[..., :3] == OUTLINE).all(-1)


def align(o, n, zone):
    """Translation of n onto o that matches the most opaque pixels outside the tail zone (exact colour)."""
    best = (-1, 0, 0); H, W = o.shape[:2]
    keep = np.ones((H, W), bool); x0, y0, x1, y1 = zone; keep[y0:y1, x0:x1] = False
    for dy in range(0, 2 * PAD + 1):                      # o is padded by PAD; n is a tight crop
        for dx in range(0, 2 * PAD + 1):
            c = np.zeros_like(o); ys0, xs0 = max(0, dy), max(0, dx)
            ys1, xs1 = min(H, n.shape[0] + dy), min(W, n.shape[1] + dx)
            if ys1 <= ys0 or xs1 <= xs0: continue
            c[ys0:ys1, xs0:xs1] = n[ys0 - dy:ys1 - dy, xs0 - dx:xs1 - dx]
            m = keep & (o[..., 3] > 0) & (c[..., 3] > 0)
            score = int(((o[..., :3] == c[..., :3]).all(-1) & m).sum()) + int(m.sum()) // 4
            if score > best[0]: best = (score, dx, dy)
    return best[1], best[2]


def outline(p):
    """Re-ring: drop outline pixels no longer next to the body, add outline around newly exposed edges."""
    body = (p[..., 3] > 0) & ~is_outline(p)
    near = ndimage.binary_dilation(body, ndimage.generate_binary_structure(2, 2))
    p[is_outline(p) & ~near] = 0
    ring = ndimage.binary_dilation(body, ndimage.generate_binary_structure(2, 1)) & (p[..., 3] == 0)
    p[ring, :3] = OUTLINE; p[ring, 3] = 255
    return p


def flutter(o, n, zone):
    """o with its scarf tail replaced by n's (n already pixelated). zone (x0, y0, x1, y1, reference pixels) holds only
    the tail: everything of o inside it goes; n's tail grows from its scarf-coloured pixels inside the zone through n's
    own pixels, left of the zone's right edge, into the zone or wherever o is empty. Returns (result, offset of o in it,
    the region that may differ from o)."""
    O = np.pad(o, ((PAD, PAD), (PAD, PAD), (0, 0)))
    zx0, zy0, zx1, zy1 = (v + PAD for v in zone)
    H, W = O.shape[:2]; yy, xx = np.mgrid[:H, :W]
    Z = (xx >= zx0) & (xx < zx1) & (yy >= zy0) & (yy < zy1)
    dx, dy = align(O, n, (zx0, zy0, zx1, zy1))
    N = paste(O.shape, n, (dx, dy))
    R = O.copy(); R[Z] = 0
    r, b = N[..., 0].astype(int), N[..., 2].astype(int)
    warm = (N[..., 3] > 0) & (r - b >= 20) & ~is_outline(N) & ~((N[..., :3] == CYAN).all(-1))   # scarf and its folds
    allowed = (xx < zx1) & (Z | (O[..., 3] == 0)) & warm
    seeds = Z & scarfish(N)
    lab, _ = ndimage.label(allowed, ndimage.generate_binary_structure(2, 1))
    keep = np.isin(lab, np.unique(lab[seeds & allowed])) & (lab > 0)
    R[keep] = N[keep]
    R = outline(R)
    changed = Z | keep
    ys, xs = np.nonzero(R[..., 3]); y0, x0 = ys.min(), xs.min()
    crop = (slice(y0, ys.max() + 1), slice(x0, xs.max() + 1))
    return R[crop], (int(PAD - x0), int(PAD - y0)), changed[crop]


def paste(shape, img, off):
    """img placed at off=(x, y) on an empty canvas of shape, clipped."""
    c = np.zeros(shape, np.uint8); x, y = off; h, w = img.shape[:2]
    ys0, xs0, ys1, xs1 = max(0, y), max(0, x), min(shape[0], y + h), min(shape[1], x + w)
    c[ys0:ys1, xs0:xs1] = img[ys0 - y:ys1 - y, xs0 - x:xs1 - x]
    return c


def run(names):
    sc = json.load(open(HERE / 'scales.json')) if (HERE / 'scales.json').exists() else {}
    out = PX; out.mkdir(parents=True, exist_ok=True); report = json.load(open(REPORT)) if REPORT.exists() else {}
    for name in names:
        new, ref, ref_px, zone = JOBS[name]
        zone = zone and tuple(PR.sci(v) for v in zone)
        twin = TWINS.get(name)                            # a re-render of another new drawing: same size, same scale
        A = prescale(load(new), load(ref), load(JOBS[twin][0]) if twin else None)
        if twin: sc[name] = dict(scale=sc[twin]['scale'], twin=twin)
        if name not in sc:
            kn, kr = PR.head_scale(A.astype(np.float32) / 255), PR.head_scale(load(ref).astype(np.float32) / 255)
            base = ROW_SCALE if not str(ref).startswith('raw/') else sc[Path(ref).stem]['scale']
            sc[name] = dict(scale=base * kn[1] / kr[1], head_new=kn, head_ref=kr)
            json.dump(sc, open(HERE / 'scales.json', 'w'), indent=1)
        n = pixel(A, sc[name]['scale'])
        if ref_px is None:
            Image.fromarray(n).save(out / f'{name}.png'); report[name] = dict(kind='new pose', size=list(n.shape[:2]))
        else:
            o = np.asarray(Image.open((out if ref_px.startswith('fall_long') else SRC / f'out_final{PR.SUFFIX}' / 'frames') / f'{ref_px}.png').convert('RGBA'))
            r, off, inz = flutter(o, n, zone)
            Image.fromarray(r).save(out / f'{name}.png')
            # outside the zone (plus its 1-px rim) every pixel equals the reference drawing
            ref_on = paste(r.shape, o, off)
            rim = ndimage.binary_dilation(inz, np.ones((3, 3)))
            diff = ((r != ref_on).any(-1)) & ~rim
            report[name] = dict(kind='flutter of ' + ref_px, offset=[int(v) for v in off], size=list(r.shape[:2]), changed_outside_zone=int(diff.sum()),
                                changed_inside_zone=int(((r != ref_on).any(-1) & rim).sum()))
        print(name, report[name])
    json.dump(report, open(REPORT, 'w'), indent=1)


if __name__ == '__main__':
    run([a for a in sys.argv[1:]] or ['jump_1b', 'jump_3b', 'fall_long_0'])
