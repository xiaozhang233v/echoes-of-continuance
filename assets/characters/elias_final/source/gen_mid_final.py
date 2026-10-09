"""Drawn in-betweens for the final run where RIFE cannot follow (the legs trade places: v6 intervals 1->2 and 9->10).
sprite-gen's generative in-between (interpolate.tween_prompt, codex - uses the ChatGPT quota), the two torso-aligned
drawings as references on the run's magenta key, scale matched to the pair (normalize_tween_scale; then refine with
fixscale_final.py), keyed out (remove_chroma_background_ycbcr), put back on the torso-aligned 1000x800 canvas.
  mid   <i>: halfway between v6 drawings i and i+1             -> final_run/mids/mid_<i>.png   (+ raw_<i>.png)
  third <i>: 1/3 from the drawn middle frame to v6 drawing i+1  -> final_run/mids/third_<i>.png (+ raw_third_<i>.png)
Usage: <sprite-gen venv python> gen_mid_final.py mid 1 9 | third 1 9"""
import shutil, sys, tempfile, numpy as np
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image
from sprite_gen.effects import interpolate as I
from sprite_gen.frames.extract import remove_chroma_background_ycbcr
from sprite_gen.gen import generate_image
from sprite_gen.spec.runio import load_request
HERE = Path(__file__).parent; RUN = HERE / 'v6_run'; MIDS = HERE / 'final_run' / 'mids'; MIDS.mkdir(parents=True, exist_ok=True)
KEY = (255, 0, 255)
NOTE = (" Both hands are empty loose fists; the Arc Cutter stays clipped on his back. Keep the head, torso and scarf exactly where "
        "they sit in frames A and B (same height, same lean): only the arms and legs move between them.")
LEGS = (" The leg that trails behind in frame A is the leg whose knee is raised in front in frame B: in this in-between it is "
        "halfway through that swing, knee bent and passing under the hips, foot hanging below the hips behind the support ankle. "
        "The other leg is the support leg, planted under the body as in both frames. Not a wide stride: the hips stay at the "
        "same height as in frames A and B, and the figure is exactly as tall as in A and B.")
UPRIGHT = (" Not crouched: the support leg stands straight under the body exactly as in frame B, and the hips, shoulders and head "
           "stay at the same height as in frames A and B, so the figure is exactly as tall as in A and B. The swinging leg's knee "
           "is rising forward toward its raised position in frame B, its boot hanging below the knee.")
EXTRA = {('mid', 1): LEGS, ('mid', 9): LEGS, ('third', 1): UPRIGHT}     # the notes the accepted takes were drawn with


def torso_x(a):
    al = a[..., 3] > 127; ys, xs = np.nonzero(al); top, h = ys.min(), ys.max() - ys.min()
    return float(np.nonzero(al[top + int(.15 * h):top + int(.5 * h)])[1].mean())


def shift(a, dx):
    b = np.zeros_like(a)
    if dx > 0: b[:, dx:] = a[:, :a.shape[1] - dx]
    elif dx < 0: b[:, :dx] = a[:, -dx:]
    else: b = a.copy()
    return b


def aligned(i):
    a = np.asarray(Image.open(RUN / 'derived' / 'run16' / f'frame-{i % 16}.png').convert('RGBA'))
    return shift(a, int(round(a.shape[1] / 2 - torso_x(a))))


def one(job):
    kind, i = job
    A = aligned(i) if kind == 'mid' else np.asarray(Image.open(MIDS / f'mid_{i}.png').convert('RGBA')); B = aligned(i + 1)
    t = 0.5 if kind == 'mid' else 1 / 3
    al = (A[..., 3] > 0) | (B[..., 3] > 0); ys, xs = np.nonzero(al)
    x0, x1, y0, y1 = max(0, xs.min() - 24), min(A.shape[1], xs.max() + 25), max(0, ys.min() - 24), min(A.shape[0], ys.max() + 1)
    w, h = (x1 - x0 + 31) // 32 * 32, (y1 - y0 + 31) // 32 * 32
    x0 = max(0, min(A.shape[1] - w, x0 - (w - (x1 - x0)) // 2)); y0 = y1 - h
    pair = []
    for F in (A, B):
        c = Image.new('RGBA', (w, h), KEY + (255,)); c.alpha_composite(Image.fromarray(F[y0:y1, x0:x0 + w])); pair.append(c.convert('RGB'))
    request = load_request(RUN); work = Path(tempfile.mkdtemp(prefix='finaltw-'))
    raw_name = f'raw_{i}.png' if kind == 'mid' else f'raw_third_{i}.png'
    try:
        pair[0].save(work / 'a.png'); pair[1].save(work / 'b.png')
        generate_image('codex', I.tween_prompt(request, t) + NOTE + EXTRA.get(job, ''), work / 'mid.png', refs=[work / 'a.png', work / 'b.png'])
        mid = Image.open(work / 'mid.png').convert('RGB'); shutil.copy(work / 'mid.png', MIDS / raw_name)
    finally:
        shutil.rmtree(work, ignore_errors=True)
    mid = I.normalize_tween_scale(mid, pair[0], pair[1], KEY)
    cut = np.asarray(remove_chroma_background_ycbcr(mid, KEY).convert('RGBA'))
    canvas = np.zeros_like(A); canvas[y0:y1, x0:x0 + w] = cut
    Image.fromarray(shift(canvas, int(round(canvas.shape[1] / 2 - torso_x(canvas))))).save(MIDS / f'{kind}_{i}.png')
    return job


if __name__ == '__main__':
    kind = sys.argv[1]; jobs = [(kind, int(a)) for a in sys.argv[2:]]
    with ThreadPoolExecutor(2) as ex:
        for job in ex.map(one, jobs): print('done', job, '- now run fixscale_final.py', flush=True)
