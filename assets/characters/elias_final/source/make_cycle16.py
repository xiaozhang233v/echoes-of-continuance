"""Interleave a sprite-gen row's 8 extracted frames with its 8 interpolation takes into a 16-drawing cycle.

The takes are keyed with `sprite-gen cutout --key magenta` (extract refuses takes without fit.pixel_unfake),
then scaled so the tweens match the keys (median of head and shoulder-pad template scales).
Usage: python make_cycle16.py <run dir> <state>
"""
import json, os, subprocess, sys, numpy as np
from pathlib import Path
from PIL import Image
from sprite_gen_paths import venv_executable
HERE = Path(__file__).parent; sys.path.insert(0, str(HERE))
import pix_rows as PR, size_audit as SA
SG = venv_executable('sprite-gen')

def cut(src, dst):
    env = dict(os.environ, PYTHONIOENCODING='utf-8', PYTHONUTF8='1')
    subprocess.run([SG, 'cutout', str(src), '--key', 'magenta', '--out', str(dst)], check=True, capture_output=True, env=env)

def scale_of(rgba):
    fr = rgba.astype(np.float32) / 255
    return PR.head_scale(fr)[1], SA.best_scale(fr, *SA.PARTS['shoulder_pad'])[1]

if __name__ == '__main__':
    run = Path(sys.argv[1]); state = sys.argv[2]
    keys = [np.asarray(Image.open(run / 'frames' / state / f'frame-{i}.png').convert('RGBA')) for i in range(8)]
    (run / 'tweens').mkdir(exist_ok=True)
    tws = []
    for i in range(8):
        src = run / 'raw' / f'{state}.takes' / f'tw_{i}_{(i + 1) % 8}.png'; dst = run / 'tweens' / src.name
        cut(src, dst)
        t = Image.open(dst).convert('RGBA'); tws.append(t.crop(t.getbbox()))
    ks = [scale_of(k) for k in keys]
    raw = [np.asarray(t.resize((round(t.width * 0.985), round(t.height * 0.985)), Image.LANCZOS)) for t in tws]
    ts = [scale_of(np.pad(r, ((40, 40), (40, 40), (0, 0)))) for r in raw]
    f = float(np.median([np.median([k[0] for k in ks]) / np.median([t[0] for t in ts]),
                         np.median([k[1] for k in ks]) / np.median([t[1] for t in ts])]))
    print('keys head/pad', np.round(np.median(ks, 0), 3), 'tweens', np.round(np.median(ts, 0), 3), '-> tween factor', round(f, 3))
    out = run / 'derived' / f'{state}16'; out.mkdir(parents=True, exist_ok=True)
    for i in range(8):
        Image.fromarray(keys[i]).save(out / f'frame-{2 * i}.png')
        t = tws[i]; k = 0.985 * f
        t = t.resize((round(t.width * k), round(t.height * k)), Image.LANCZOS)
        cell = Image.new('RGBA', (1000, 800)); cell.paste(t, ((1000 - t.width) // 2, 725 - t.height), t)
        cell.save(out / f'frame-{2 * i + 1}.png')
    json.dump({'tween_factor': f}, open(out / 'cycle16.json', 'w'))
    with open(run / 'qa-notes.md', 'a', encoding='utf-8') as q:
        q.write(f"- {state}: 8 interpolation takes keyed with `sprite-gen cutout --key magenta`, scaled x{0.985 * f:.3f} to match the keys, interleaved into derived/{state}16\n")
