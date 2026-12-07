"""Offline deflect-only pixel, registration and final exported head-height check."""
import hashlib
import json
import os
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

os.environ.setdefault('ELIAS_SET', 'final')
os.environ.setdefault('ELIAS_BH', '120')
import build_all as B
import register as RG

sys.path.insert(0, str(B.HERE / 'final_combo'))
import compose_combo as CC

ROOT = B.HERE.resolve().parents[3]
ASSETS = ROOT / 'game/assets/characters/elias'
EVIDENCE = ROOT / 'production/qa/evidence/elias-deflect-2026-11-04'


def read(path):
    return json.loads(path.read_text(encoding='utf-8'))


def head_match(frame, roi, pivot):
    """Match the same identity head template on the actual exported pixels, x8 nearest."""
    zoom = 8
    match = CC.norm.head_match(frame.resize((frame.width*zoom, frame.height*zoom), Image.Resampling.NEAREST),
                               [v*zoom for v in roi], CC.hp.templates(CC.norm), zoom/CC.norm.K)
    x, y, w, h = [v/zoom for v in match['box']]
    return dict(score=round(match['score'], 6), box=[x, y, w, h],
                center=[x+w/2-pivot[0], y+h/2-pivot[1]])


def check():
    assert B.SET == 'final' and B.BH == 120
    report = read(B.HERE / 'final_combo/deflect/compose-report.json')
    metadata = read(B.OUT / 'frames/deflect_meta.json')
    anchors = read(B.OUT / 'frames/anchors.json')
    manifest = read(ASSETS / 'manifest.json')
    clip = manifest['clips']['deflect']
    ids = [f'd{i}' for i in range(1, 6)]
    assert [r['id'] for r in report['frames']] == ids
    assert set(metadata) == {'deflect_' + fid for fid in ids}
    assert [f['drawing'] for f in clip['frames']] == ['deflect_' + fid for fid in ids]
    assert [f['ticks'] for f in clip['frames']] == [3, 5, 5, 6, 7]
    assert clip['ticks'] == 26 and clip['next'] == 'idle_armed' and clip['cancel_from'] == 16
    assert [f['dx'] for f in clip['frames']] == [0, -5.5, -5.5, 0, 0]
    assert abs(report['source_px_per_art_px'] - B.COMBO_DENSITY) < 1e-12
    pal = Image.open(B.HERE / 'final_air/pal_v6.png')
    palette = {tuple(c) for c in np.array(pal.getpalette()).reshape(-1, 3)}
    palette.update((B.PR.OUTLINE, B.PR.CYAN))
    master = Image.open(B.HERE / 'final_combo/tool_master.png').convert('RGBA')
    strip = Image.open(ASSETS / clip['sheet']).convert('RGBA')
    w, h = clip['frame_size']
    pivot = clip.get('pivot', manifest['character_canvas']['pivot'])
    assert strip.size == (w*5, h)
    rows, contact_frames = [], []
    for index, record in enumerate(report['frames']):
        fid = record['id']; key = 'deflect_' + fid
        source_path = B.HERE / 'final_combo/deflect/composed' / (fid + '.png')
        source = Image.open(source_path).convert('RGBA')
        tool, _ = CC.render_tool(master, report['master']['grip'], record,
                                 report['master']['shared_scale'], record['output_grip_px'],
                                 source.size, B.COMBO_DENSITY)
        expected, crop = B.combo_pixel(source, pal, tool)
        actual = Image.open(B.OUT / 'frames' / (key + '.png')).convert('RGBA')
        assert actual.size == expected.size and actual.tobytes() == expected.tobytes(), key + ': source sampling'
        assert metadata[key] == dict(crop=list(crop), source_size=list(source.size), size=list(actual.size))
        rgba = np.array(actual); colors = rgba[..., :3][rgba[..., 3] > 0]
        assert set(np.unique(rgba[..., 3])) <= {0, 255}, key + ': alpha'
        assert {tuple(c) for c in colors} <= palette, key + ': palette'
        rgb = colors.astype(int)
        magenta = int(np.count_nonzero(np.minimum(rgb[:, 0], rgb[:, 2])-rgb[:, 1] > 30))
        cyan = int(np.count_nonzero(np.all(colors == B.PR.CYAN, axis=1)))
        outline = int(np.count_nonzero(np.all(colors == B.PR.OUTLINE, axis=1)))
        assert magenta == 0 and cyan > 0 and outline > 0, key + ': colors'
        assert anchors[key] == dict(ax=round(RG.rear_foot(key), 1), lift=0.0), key + ': rear heel'
        offset = (round(pivot[0]-anchors[key]['ax']-anchors['_D']), pivot[1]-actual.height)
        exported = strip.crop((index*w, 0, (index+1)*w, h))
        expected_export = Image.new('RGBA', (w, h))
        expected_export.alpha_composite(actual, offset)
        assert expected_export.tobytes() == exported.tobytes(), key + ': export registration'
        box = report['head_path'][index]['after']['box']
        x0, y0 = B.combo_point(box[:2], source.size, crop)
        x1, y1 = B.combo_point((box[0]+box[2], box[1]+box[3]), source.size, crop)
        roi = [x0+offset[0], y0+offset[1], x1+offset[0], y1+offset[1]]
        head = head_match(exported, roi, pivot)
        rows.append(dict(id=fid, size=list(actual.size), ticks=clip['frames'][index]['ticks'],
                         root_dx=clip['frames'][index]['dx'], anchor=anchors[key],
                         source_sha256=hashlib.sha256(source_path.read_bytes()).hexdigest(),
                         magenta_pixels=magenta, cyan_pixels=cyan, outline_pixels=outline,
                         head=head, projected_source_head_center=[(x0+x1)/2+offset[0]-pivot[0],
                                                                  (y0+y1)/2+offset[1]-pivot[1]]))
        contact_frames.append((fid, exported, pivot, head))
    idle_clip = manifest['clips']['idle_armed']
    iw, ih = idle_clip['frame_size']
    idle = Image.open(ASSETS / idle_clip['sheet']).convert('RGBA').crop((0, 0, iw, ih))
    idle_pivot = idle_clip.get('pivot', manifest['character_canvas']['pivot'])
    idle_roi = read(B.HERE / 'final_combo/deflect/tool_track.json')['idle_head_roi']
    idle_head = head_match(idle, idle_roi, idle_pivot)
    contact_frames.append(('idle_armed', idle, idle_pivot, idle_head))
    gap = rows[-1]['head']['center'][1] - idle_head['center'][1]
    result = dict(passed=True, density=B.COMBO_DENSITY, frames=rows,
                  checks=['five approved source samples', 'same 29-color palette plus outline and cyan',
                          'same 1px outline sampler', 'no magenta fringe', 'rear-heel anchors',
                          'exact exported sprite placement', '26 ticks and 11px retreat'],
                  head_measurement=dict(method='Identity head template matched on final exported pixels at x8 nearest; center relative to each clip pivot; +y down. This is a geometric estimate, not a feel judgment.',
                                        d5=rows[-1]['head'], idle_armed_first=idle_head,
                                        d5_minus_idle_y_art_px=gap,
                                        composed_report_gap_art_px=report['idle_head_residual_art_px']))
    EVIDENCE.mkdir(parents=True, exist_ok=True)
    (EVIDENCE / 'deflect-pixel-checks.json').write_text(json.dumps(result, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    zoom, cw, ch, ground = 3, 240, 185, 165
    contact = Image.new('RGB', (cw*3*zoom, ch*2*zoom), '#242a34')
    for index, (fid, frame, piv, head) in enumerate(contact_frames):
        cell = Image.new('RGBA', (cw, ch), '#242a34')
        dx, dy = cw//2-piv[0], ground-piv[1]
        cell.alpha_composite(frame, (dx, dy))
        draw = ImageDraw.Draw(cell)
        draw.line((0, ground, cw, ground), fill='#536372')
        x, y, bw, bh = head['box']
        draw.rectangle((x+dx, y+dy, x+bw+dx, y+bh+dy), outline='#92c7b4')
        draw.text((6, 5), fid + (f"  {clip['frames'][index]['ticks']}t" if index < 5 else ''), fill='white')
        draw.text((6, 173), f"head y={head['center'][1]:.3f}", fill='white')
        contact.paste(cell.convert('RGB').resize((cw*zoom, ch*zoom), Image.Resampling.NEAREST),
                      ((index%3)*cw*zoom, (index//3)*ch*zoom))
    contact.save(EVIDENCE / 'deflect-pixel-contact.png')
    print(json.dumps(dict(passed=True, frames=len(rows), d5_minus_idle_y_art_px=gap,
                         d5_head_score=rows[-1]['head']['score'], idle_head_score=idle_head['score']), indent=2))
    return result


if __name__ == '__main__':
    check()
