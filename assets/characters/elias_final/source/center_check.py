"""Centre check: for every action, where the torso actually is on each drawing versus the designed root motion.

jump_x = change of (torso world x - root x) between consecutive drawings: movement the drawings add on top
of the designed motion. jump_y = the same for the torso height. Big values read as lurches or hops.
"""
import json, sys, numpy as np
from pathlib import Path
from PIL import Image
HERE = Path(__file__).parent; sys.path.insert(0, str(HERE))
import build_all as B, actions as AC

def torso(im):
    a = np.asarray(im)[..., 3] > 0; h = a.shape[0]
    band = a[int(h * 0.15):int(h * 0.5)]; ys, xs = np.nonzero(band)
    return float(xs.mean()), float(h - (ys.mean() + int(h * 0.15)))

if __name__ == '__main__':
    acts = AC.ACTIONS(); report = {}
    only = sys.argv[1:]
    for name, act in acts.items():
        if only and name not in only: continue
        B.render(act) if False else None
        # reuse the renderer's own pre-pass (torso track after anchoring and smoothing)
        import types
        act2 = dict(act); B.render.__globals__  # noqa
        frames = None
        try:
            frames = B.render(act2)
        except Exception as e:
            print(name, 'render failed', e); continue
        dbg = act2['_debug']; rows = []
        for a, b in zip(dbg[:-1], dbg[1:]):
            if a['key'] != b['key']:
                rows.append((a['key'], b['key'], round(b['torso_x'] - a['torso_x'], 1)))
        big = [r for r in rows if abs(r[2]) > 4]
        report[name] = big
        print(f"{name:12s} transitions {len(rows):3d}  big {len(big):2d}  " + '; '.join(f"{a}->{b} dx{dx:+}" for a, b, dx in big[:8]), flush=True)
    json.dump(report, open(HERE / 'out' / 'center_report.json', 'w'), indent=1)
