"""Offline 120-px combo check; run with the same Python as build_all.py.

Checks the sampled weapon silhouette (not only its transform metadata), approved
source-to-output pixels, palette, planted registration and actual hit-front pixels.
"""
import hashlib
import json
import math
import os
import sys

import numpy as np
from PIL import Image

os.environ.setdefault('ELIAS_SET', 'final')
os.environ.setdefault('ELIAS_BH', '120')
import build_all as B
import register as RG

sys.path.insert(0, str(B.HERE / 'final_combo'))
from compose_combo import render_tool


def check():
    assert B.SET == 'final' and B.BH == 120
    track = json.loads((B.HERE / 'final_combo/tool_track.json').read_text(encoding='utf-8'))
    anchors = json.loads((B.OUT / 'frames/anchors.json').read_text(encoding='utf-8'))
    pal = Image.open(B.HERE / 'final_air/pal_v6.png')
    palette = {tuple(c) for c in np.array(pal.getpalette()).reshape(-1, 3)}
    palette.update((B.PR.OUTLINE, B.PR.CYAN))
    master = Image.open(B.HERE / 'final_combo/tool_master.png').convert('RGBA')
    pixel_master, grip = B.pixelate_combo_master()
    assert pixel_master.getbbox() == (0, 0, 46, pixel_master.height)
    assert pixel_master.width == 46
    result = dict(density=B.COMBO_DENSITY, master_size=list(pixel_master.size),
                  master_grip=list(grip), nonperspective={}, perspective=[], hit_points={}, source_sha256={})
    for record in track['frames']:
        fid = record['id']; key = 'combo_' + fid
        source_path = B.HERE / 'final_combo/composed' / (fid + '.png')
        result['source_sha256'][fid] = hashlib.sha256(source_path.read_bytes()).hexdigest()
        source = Image.open(source_path).convert('RGBA')
        tool, _ = render_tool(master, track['master']['grip'], record, track['master']['shared_scale'],
                              record['output_grip_px'], source.size, B.COMBO_DENSITY)
        expected, _ = B.combo_pixel(source, pal, tool)
        actual = Image.open(B.OUT / 'frames' / (key + '.png')).convert('RGBA')
        assert actual.size == expected.size and actual.tobytes() == expected.tobytes(), key
        rgba = np.array(actual); colors = rgba[..., :3][rgba[..., 3] > 0]
        assert {tuple(c) for c in colors} <= palette, key + ': palette'
        rgb = colors.astype(int)
        assert not np.any(np.minimum(rgb[:, 0], rgb[:, 2]) - rgb[:, 1] > 30), key + ': magenta fringe'
        assert np.any(np.all(colors == B.PR.CYAN, axis=1)), key + ': cyan'
        assert anchors[key] == {'ax': round(RG.rear_foot(key), 1), 'lift': 0.0}, key + ': rear heel'
        if record['width_scale'] == record['length_scale'] == 1:
            # Restore the isolated rendered silhouette at the very same sampling
            # phase as the composited frame, then project its pixels on tool axes.
            raster, _ = B.combo_pixel(tool, pal)
            ys, xs = np.nonzero(np.array(raster)[..., 3])
            angle = math.radians(record['angle'])
            length = float(np.ptp(xs * math.cos(angle) + ys * math.sin(angle)) + 1)
            width = float(np.ptp(-xs * math.sin(angle) + ys * math.cos(angle)) + 1)
            assert abs(round(width) - pixel_master.height) <= 1, (fid, width, pixel_master.height)
            assert abs(length - 46) <= 1, (fid, length)
            result['nonperspective'][fid] = dict(length=round(length, 3), width=round(width, 3))
        else:
            result['perspective'].append(fid)
    assert len(result['nonperspective']) == 18 and result['perspective'] == ['b3', 'b4', 'b5']
    # Old exported manifest hit points, recorded before this integration.
    old = {'a4': [78.7, -87.0], 'b4': [93.4, -72.0], 'c4': [107.0, -63.0]}
    for fid, previous in old.items():
        key = 'combo_' + fid
        actual = Image.open(B.OUT / 'frames' / (key + '.png')).convert('RGBA')
        ys, xs = np.nonzero(np.array(actual)[..., 3]); tip_x = int(xs.max())
        tip_y = float(np.median(ys[xs == tip_x]))
        point = [round(tip_x - anchors[key]['ax'] - anchors['_D'], 1), round(tip_y - actual.height, 1)]
        if fid != 'c4': assert point[0] >= previous[0] * .85, (fid, point, previous)
        result['hit_points'][fid] = dict(old=previous, new=point, pixel=[tip_x, tip_y],
                                         horizontal_ratio=round(point[0] / previous[0], 4))
    print(json.dumps(result, indent=2))
    return result


if __name__ == '__main__':
    check()
