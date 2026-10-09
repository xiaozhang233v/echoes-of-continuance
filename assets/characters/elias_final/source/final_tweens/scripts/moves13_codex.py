"""Other moves: drawn middle frames where RIFE cannot follow. sprite-gen generative in-between (codex, ChatGPT quota):
the pair as placed by moves13.pair (A's facing, common scale, torso on the centre line, feet on the ground line) on the
magenta key, tween_prompt(t=0.5) + a stowed/armed note (+ an optional per-transition note), scale matched by
normalize_tween_scale and then refined on the key-A head template against A and B, keyed out, seated like the pair.
Writes mv/<name>_codex.png (+ mv/<name>_codex_raw.png). Usage: python moves13_codex.py <name> [<name> ...]"""
import sys, shutil, tempfile, json, numpy as np
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image
import moves13 as M
sys.path.insert(0, r'C:/Users/jstzl/.claude/skills/sprite-gen')
from sprite_gen.effects import interpolate as I
from sprite_gen.frames.extract import remove_chroma_background_ycbcr
from sprite_gen.gen import generate_image
from sprite_gen.spec.runio import load_request
sys.path.insert(0, str(M.D)); import fixscale as FS
KEY = (255, 0, 255); RUN = M.SRC / 'v6_run'
STOWED = (" Both hands are empty; the Arc Cutter stays clipped on his back. Keep the head, torso and scarf where they sit in "
          "frames A and B; the figure is exactly as tall and as large as in A and B.")
ARMED = (" He keeps holding the Arc Cutter by its wrapped grip in his right hand, rigid and the same size as in A and B. "
         "Keep the head and torso where they sit in frames A and B; the figure is exactly as tall and as large as in A and B.")
ARMED_ROWS = ('draw_slash', 'slash2a', 'slash2b', 'thrust3', 'air_slash', 'plunge', 'armed')
NOTES = json.load(open(M.MV / 'codex_notes.json')) if (M.MV / 'codex_notes.json').exists() else {}


def one(nm):
    tr = json.load(open(M.MV / 'index.json'))[nm]; A, Bm, s = M.pair(tr)
    armed = tr['a'].startswith(ARMED_ROWS) and tr['b'].startswith(ARMED_ROWS)
    al = (A[..., 3] > 0) | (Bm[..., 3] > 0); ys, xs = np.nonzero(al)
    x0, x1, y0, y1 = max(0, xs.min() - 24), min(M.CW, xs.max() + 25), max(0, ys.min() - 24), min(M.CH, ys.max() + 1)
    w, h = (x1 - x0 + 31) // 32 * 32, (y1 - y0 + 31) // 32 * 32
    x0 = max(0, min(M.CW - w, x0 - (w - (x1 - x0)) // 2)); y0 = max(0, y1 - h); h = y1 - y0
    pair = []
    for F in (A, Bm):
        c = Image.new('RGBA', (w, h), KEY + (255,)); c.alpha_composite(Image.fromarray(F[y0:y1, x0:x0 + w])); pair.append(c.convert('RGB'))
    work = Path(tempfile.mkdtemp(prefix='mv13-'))
    try:
        pair[0].save(work / 'a.png'); pair[1].save(work / 'b.png')
        prompt = I.tween_prompt(load_request(RUN), 0.5) + (ARMED if armed else STOWED) + (' ' + NOTES[nm] if nm in NOTES else '')
        generate_image('codex', prompt, work / 'mid.png', refs=[work / 'a.png', work / 'b.png'])
        shutil.copy(work / 'mid.png', M.MV / f'{nm}_codex_raw.png'); mid = Image.open(work / 'mid.png').convert('RGB')
    finally:
        shutil.rmtree(work, ignore_errors=True)
    mid = I.normalize_tween_scale(mid, pair[0], pair[1], KEY)
    cut = np.asarray(remove_chroma_background_ycbcr(mid, KEY).convert('RGBA'))
    canvas = np.zeros_like(A); canvas[y0:y1, x0:x0 + w] = cut
    f01 = lambda a: a.astype(np.float32) / 255
    ka, kb, km = FS.fine_scale(f01(A)), FS.fine_scale(f01(Bm)), FS.fine_scale(f01(canvas))
    ys, xs = np.nonzero(canvas[..., 3] > 0); fit = M.place(canvas[ys.min():ys.max() + 1, xs.min():xs.max() + 1], km, (ka + kb) / 2)
    Image.fromarray(fit).save(M.MV / f'{nm}_codex.png')
    return f'{nm}: head scale A {ka:.4f} B {kb:.4f} drawn {km:.4f} -> x{(ka + kb) / 2 / km:.3f}'


if __name__ == '__main__':
    with ThreadPoolExecutor(2) as ex:
        for r in ex.map(one, sys.argv[1:]): print(r, flush=True)
