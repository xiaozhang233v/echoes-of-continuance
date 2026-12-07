"""Guided in-betweens for run v6: sprite-gen's interpolate_between, plus the stick-figure pose for that phase as a
third reference (frame A, frame B, pose guide). Takes land in raw/run.takes/tw_<i>_<j>.png like before.
Usage: <venv python> tween_v6.py [pair index ...]   (pair i = keys i and i+1, phase 2i+1)"""
import shutil, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image
HERE = Path(__file__).parent; sys.path.insert(0, str(HERE))
import gait_guide as G
from sprite_gen.effects import interpolate as I
from sprite_gen.gen import generate_image
from sprite_gen.spec.layout import raw_rel
from sprite_gen.spec.runio import load_request
D = HERE / 'v6_run'
NOTE = " Both hands are empty loose fists; the Arc Cutter stays clipped on his back and never appears in his hands."
GUIDE_TEXT = (" Reference image 3 is a stick-figure pose guide for exactly this in-between: the orange limbs are his RIGHT arm and leg "
              "(nearer the viewer, bare forearm), the blue limbs his LEFT arm and leg (far side), the cyan dot the bracer. Match its "
              "limb angles, foot heights and hand positions; take only the pose from it, never its colours, lines or style.")


EXTRA = {}                     # pair index -> extra sentence for that in-between


def one(i):
    j = (i + 1) % 8
    request = load_request(D); chroma = tuple(request['chroma_key']['rgb'])
    strip = Image.open(D / raw_rel(request, 'run')).convert('RGBA')
    a, b = I.aligned_pair_on_chroma(strip, 8, i, j, chroma)
    work = Path(tempfile.mkdtemp(prefix='tw6-'))
    try:
        a.save(work / 'a.png'); b.save(work / 'b.png')
        G.draw_pose(2 * i + 1, a.size).save(work / 'g.png')
        generate_image('codex', I.tween_prompt(request, 0.5) + GUIDE_TEXT + NOTE + EXTRA.get(i, ''), work / 'mid.png',
                       refs=[work / 'a.png', work / 'b.png', work / 'g.png'])
        mid = Image.open(work / 'mid.png').convert('RGB')
    finally:
        shutil.rmtree(work, ignore_errors=True)
    mid = I.normalize_tween_scale(mid, a, b, chroma)
    out = D / 'raw' / 'run.takes' / f'tw_{i}_{j}.png'; out.parent.mkdir(parents=True, exist_ok=True)
    mid.save(out); return i, out.name


if __name__ == '__main__':
    if '--extra' in sys.argv:                 # --extra <pair> <text>
        j = sys.argv.index('--extra'); EXTRA[int(sys.argv[j + 1])] = ' ' + sys.argv[j + 2]; del sys.argv[j:j + 3]
    idx = [int(x) for x in sys.argv[1:]] or list(range(8))
    with open(D / 'qa-notes.md', 'a', encoding='utf-8') as f:
        f.write(f"- run: in-betweens {idx} via interpolate.tween_prompt + aligned_pair_on_chroma + normalize_tween_scale, with the "
                "gait_guide pose for that phase as a third reference (tween_v6.py); saved as raw/run.takes/tw_i_j.png, not registered as takes\n")
    with ThreadPoolExecutor(4) as ex:
        for i, name in ex.map(one, idx):
            print('done', i, name, flush=True)
