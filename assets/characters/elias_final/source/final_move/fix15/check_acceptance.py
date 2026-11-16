"""Independent numeric acceptance check; returns nonzero for unmet task limits."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image


def inspect(folder):
    timing = json.loads((folder / 'timing.json').read_text(encoding='utf-8'))
    origins = json.loads((folder / 'pose-origin.json').read_text(encoding='utf-8'))
    reference = np.asarray(Image.open(folder.parent / 'fix14/source/reference-material-labels.png'))[:, :200]
    reference_ratio = int((reference == 1).sum()) / int((reference == 2).sum())
    result = dict(brightness={}, materials={}, pelvis={}, failures=[], reference_cloth_leather_ratio=reference_ratio)
    for fid in ('F1', 'F2'):
        a = np.asarray(Image.open(folder / 'frames' / f'{fid}.png').convert('RGBA'))
        lum = (a[..., :3] @ [.299, .587, .114])[a[..., 3] > 0]
        row = dict(mean=float(lum.mean()), below_90=float((lum < 90).mean()))
        result['brightness'][fid] = row
        if not 85 <= row['mean'] <= 92 or not .61 <= row['below_90'] <= .67:
            result['failures'].append(f'{fid}: brightness outside task limits')
        labels = np.asarray(Image.open(folder / 'source' / f'{fid}-material-labels.png'))
        cloth, leather = [int((labels == k).sum()) for k in (1, 2)]
        ratio = cloth / leather
        relative = ratio / reference_ratio - 1
        result['materials'][fid] = dict(cloth=cloth, leather=leather, ratio=ratio, relative_to_L4=relative)
        if abs(relative) > .30 + 1e-9:
            result['failures'].append(f'{fid}: cloth/leather ratio differs from L4 by {relative:+.6%}')
    reference = origins['reference_hip_art_y']
    for name in ('NEW', 'double_jump'):
        ticks = timing['jump'][name]
        first = next(i for i, t in enumerate(ticks) if t['id'] == 'F1')
        last = next(i for i in range(first, len(ticks)) if ticks[i]['id'] == 'F2')
        start = first - 1
        while start > 0 and ticks[start-1]['id'] == ticks[first-1]['id']:
            start -= 1
        while last + 1 < len(ticks) and ticks[last+1]['id'] == 'F2':
            last += 1
        rows = []
        for i in range(start, last + 1):
            t = ticks[i]
            hip = origins['frames'][t['id']]['hip_art_px'][1]
            offset = hip - t['pose_lift_px'] - reference
            raster = hip - round(t['render_height_px']) + t['height_px'] - reference
            rows.append(dict(tick=i + 1, id=t['id'], lift_px=t['pose_lift_px'],
                             hip_offset_px=offset,
                             delta_px=offset - rows[-1]['hip_offset_px'] if rows else 0.,
                             raster_hip_offset_px=raster,
                             raster_delta_px=raster - rows[-1]['raster_hip_offset_px'] if rows else 0.))
        maximum = max(abs(r['delta_px']) for r in rows)
        result['pelvis'][name] = dict(rows=rows, max_per_tick_px=maximum, passed=maximum <= 1.5 + 1e-9,
                                    max_raster_per_tick_px=max(abs(r['raster_delta_px']) for r in rows))
        if maximum > 1.5 + 1e-9:
            result['failures'].append(f'{name}: pelvis step {maximum:.9f} > 1.5 px/tick')
    return result


if __name__ == '__main__':
    result = inspect(Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent)
    print(json.dumps(result, ensure_ascii=False, indent=2))
    sys.exit(bool(result['failures']))
