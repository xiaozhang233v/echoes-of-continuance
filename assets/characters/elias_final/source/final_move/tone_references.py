"""Read committed 120-art-pixel references without running an export pipeline.

Only in-memory masks are produced. Importing this module writes nothing; run
with Python -B, like the other offline final_move scripts. Palette/material
classification belongs to the caller. AUDIT records the mask limitations.
"""
import ast
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

HERE = Path(__file__).resolve().parent
SOURCE = HERE.parent
ROOT = HERE.parents[4]
CLIPS = ('idle', 'run', 'attack_1', 'attack_2', 'attack_3', 'deflect')
AUDIT = {
    'source': 'game/assets/characters/elias/manifest.json and its sprite sheets',
    'scale': 'Original native pixels; 120 px is the standing character art height, not the cell height.',
    'idle': 'Exact 149-pixel frame-0 weapon stencil, translated by the highest cyan cluster. Every selected RGBA pixel is verified against frame 0 for all 12 breathing frames.',
    'run': 'Conservative rectangle around the highest cyan cluster: x=[cyan_min_x-6, cyan_max_x+8), y=[cyan_min_y-17, cyan_max_y+5). This also excludes nearby body/scarf pixels; it is not a semantic weapon-only mask.',
    'attack_deflect': 'Exact existing tool render and sampler coordinates; exclude every sample touched by any tool alpha. This conservatively excludes occluding hand/body pixels too. Masks are not claimed to identify only visible weapon pixels.',
    'alignment': 'Each committed cell is checked against out_final_bh120/frames/<drawing>.png for identical dimensions, alpha, and all opaque RGBA pixels before aligning its tool footprint.',
}


def _read(path):
    return json.loads(path.read_text(encoding='utf-8'))


def _functions(path, names, scope):
    nodes = [node for node in ast.parse(path.read_text(encoding='utf-8')).body
             if isinstance(node, ast.FunctionDef) and node.name in names]
    assert len(nodes) == len(names)
    exec(compile(ast.Module(body=nodes, type_ignores=[]), str(path), 'exec'), scope)
    return scope


def _highest_cyan(image):
    a = np.asarray(image)
    ys, xs = np.nonzero((a[..., 3] > 0) & np.all(a[..., :3] == (120, 236, 255), axis=2))
    assert len(xs), 'Reference is missing its cyan shoulder lamp'
    upper = ys <= ys.min() + 7
    return xs[upper], ys[upper]


def load_references():
    """Return ``{clip_NN: (RGBA_frame, bool_weapon_exclusion_mask)}``.

    Source files are opened read-only. All frames in all six committed clips
    are included, without duration weighting or duplicate-drawing removal.
    """
    game = ROOT / 'game/assets/characters/elias'
    manifest = _read(game / 'manifest.json')
    frames = {}
    for clip in CLIPS:
        record = manifest['clips'][clip]
        width, height = record['frame_size']
        sheet = Image.open(game / record['sheet']).convert('RGBA')
        assert sheet.size == (width * len(record['frames']), height)
        for index, item in enumerate(record['frames']):
            image = sheet.crop((index * width, 0, (index + 1) * width, height))
            frames[f'{clip}_{index:02d}'] = (clip, item['drawing'], image)

    stencil = _read(HERE / 'back_tool_pixel_mask.json')
    idle = frames['idle_00'][2]
    selected = np.zeros((idle.height, idle.width), dtype=bool)
    for row, (left, right) in stencil['mask_rows'].items():
        selected[int(row), left:right + 1] = True
    selected &= np.asarray(idle)[..., 3] > 0
    yy, xx = np.nonzero(selected)
    idle_x, idle_y = _highest_cyan(idle)
    assert len(xx) == stencil['opaque_pixels'] == 149

    combo = SOURCE / 'final_combo'
    tool_code = _functions(combo / 'compose_combo.py',
                           {'affine', 'tool_transform', 'render_tool'},
                           dict(np=np, math=math, Image=Image, ImageFilter=ImageFilter,
                                PERSPECTIVE={'b3', 'b4', 'b5'}))
    sample_code = _functions(SOURCE / 'pix_rows.py', {'down', 'cyan_mask'},
                             dict(np=np, Image=Image))
    master = Image.open(combo / 'tool_master.png').convert('RGBA')
    tracks = {'combo': _read(combo / 'tool_track.json'),
              'deflect': _read(combo / 'deflect/compose-report.json')}
    pixel_dir = SOURCE / 'out_final_bh120/frames'
    metadata = {kind: _read(pixel_dir / f'{kind}_meta.json') for kind in tracks}
    records = {kind: {r['id']: r for r in track['frames']} for kind, track in tracks.items()}
    footprints = {}
    result = {}
    checks = {}
    for fid, (clip, drawing, image) in frames.items():
        alpha = np.asarray(image)[..., 3] > 0
        mask = np.zeros(alpha.shape, dtype=bool)
        if clip == 'idle':
            xs, ys = _highest_cyan(image)
            dx, dy = int(xs.min() - idle_x.min()), int(ys.min() - idle_y.min())
            assert np.array_equal(np.asarray(image)[yy + dy, xx + dx], np.asarray(idle)[yy, xx]), fid
            mask[yy + dy, xx + dx] = True
        elif clip == 'run':
            xs, ys = _highest_cyan(image)
            mask[max(0, int(ys.min()) - 17):min(image.height, int(ys.max()) + 5),
                 max(0, int(xs.min()) - 6):min(image.width, int(xs.max()) + 8)] = True
        else:
            kind, frame_id = drawing.split('_', 1)
            track = tracks[kind]
            meta = metadata[kind][drawing]
            bounds = image.getbbox()
            original = np.asarray(Image.open(pixel_dir / f'{drawing}.png').convert('RGBA'))
            current = np.asarray(image.crop(bounds))
            assert current.shape == original.shape, fid
            assert np.array_equal(current[..., 3], original[..., 3]), fid
            opaque = original[..., 3] > 0
            assert np.array_equal(current[opaque], original[opaque]), fid
            if drawing not in footprints:
                record = dict(records[kind][frame_id])
                density = track['source_px_per_art_px']
                tool, _ = tool_code['render_tool'](
                    master, track['master']['grip'], record,
                    track['master']['shared_scale'], record['output_grip_px'],
                    tuple(meta['source_size']), density)
                coverage, _, _ = sample_code['down'](np.asarray(tool), 1 / density)
                # ponytail: conservative support also removes occluding hands;
                # visibility-only statistics would require a separate semantic mask.
                support = np.pad(coverage > 0, 1)
                left, top, right, bottom = meta['crop']
                footprints[drawing] = support[top:bottom, left:right]
            left, top, right, bottom = bounds
            assert footprints[drawing].shape == (bottom - top, right - left), fid
            mask[top:bottom, left:right] = footprints[drawing]
        mask &= alpha
        assert mask.any() and (alpha & ~mask).any(), fid
        result[fid] = (image, mask)
        checks[fid] = {'excluded_opaque_pixels': int(mask.sum()),
                       'remaining_opaque_pixels': int((alpha & ~mask).sum())}
    AUDIT['frame_counts'] = {clip: sum(c == clip for c, _, _ in frames.values()) for clip in CLIPS}
    AUDIT['frame_checks'] = checks
    return result


if __name__ == '__main__':
    references = load_references()
    assert len(references) == 88
    print(json.dumps({'frames': len(references), 'counts': AUDIT['frame_counts'],
                      'mask_notes': {key: AUDIT[key] for key in ('idle', 'run', 'attack_deflect', 'alignment')}},
                     indent=2, ensure_ascii=False))
