"""Offline v4 sampling experiment and final detail panel; writes in final_move.

`down(image, factor, method)` has pix_rows.down's return contract. Coverage and
cyan are always measured from the unchanged input; only RGB sampling changes.
The upstream functions are loaded by AST to avoid their build/import side effects.
"""
import ast
import hashlib
import json
import math
import sys
from pathlib import Path
from types import SimpleNamespace

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
SOURCE = HERE.parent
ROOT = HERE.parents[4]
DENSITY = 5.993983926191674
METHODS = ('area', 'area_sharp', 'kcentroid', 'kcentroid_detail')
PARAMETERS = {
    'area': {'filter': 'pix_rows.down BOX, unchanged'},
    'area_sharp': {'filter': 'BOX after RGB-only enhancement',
                   'unsharp_radius_source_px': 1.2, 'unsharp_percent': 65,
                   'unsharp_threshold': 3, 'local_contrast_radius_source_px': 8,
                   'local_contrast_amount': 0.12},
    'kcentroid': {'detail_bias': False, 'iterations': 3,
                  'source_box': 'rounded pix_rows.down area box; alpha/cyan unchanged'},
    'kcentroid_detail': {'detail_bias': True, 'iterations': 3,
                         'dark_share': 0.40, 'dark_luma_below': 70, 'luma_gap_above': 50},
}
VISUAL_OBSERVATIONS = {
    'reviewed_on': 'v4/detail-methods.png; round3 pose and weapon placement held fixed',
    'area': {
        'shoulder': 'Shoulder plates remain pale patches with less internal shading than idle.',
        'belt': 'Belt, diagonal strap and pouch boundaries read, but small fasteners merge.',
        'wraps_boots': 'Leg wraps and boot soles retain their bands; intermediate tones soften thin separations.'},
    'area_sharp': {
        'shoulder': 'Plate edges gain modest contrast while preserving gradual shading; missing painted detail remains missing.',
        'belt': 'Strap, belt and pouch edges become slightly clearer without creating new hardware.',
        'wraps_boots': 'Wrap separations and boot edges gain modest contrast, closest of the tested methods to idle shading.'},
    'kcentroid': {
        'shoulder': 'Plate, scarf and face highlights collapse into larger flat clusters.',
        'belt': 'Straps get harder edges, but small dark fragments become more conspicuous.',
        'wraps_boots': 'Band boundaries sharpen at the cost of intermediate tones; coarser than idle.'},
    'kcentroid_detail': {
        'shoulder': 'Extra dark minority selection further breaks the face and shoulder shading.',
        'belt': 'Dark strap details survive, alongside additional dark speckles.',
        'wraps_boots': 'Strongest band contrast but most broken tonal transitions; not selected.'},
}


def functions(path, names, scope):
    nodes = [n for n in ast.parse(path.read_text(encoding='utf-8')).body
             if isinstance(n, ast.FunctionDef) and n.name in names]
    assert len(nodes) == len(names)
    exec(compile(ast.Module(body=nodes, type_ignores=[]), str(path), 'exec'), scope)
    return scope


def morphology(mask, structure, erosion=False):
    assert np.array_equal(structure, [[0, 1, 0], [1, 1, 1], [0, 1, 0]])
    p = np.pad(mask.astype(bool), 1)
    values = [p[1:-1, 1:-1], p[:-2, 1:-1], p[2:, 1:-1],
              p[1:-1, :-2], p[1:-1, 2:]]
    return (np.logical_and if erosion else np.logical_or).reduce(values)


NDIMAGE = SimpleNamespace(
    generate_binary_structure=lambda rank, connectivity: np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]]),
    binary_dilation=morphology,
    binary_erosion=lambda a, s: morphology(a, s, True))
_area = functions(SOURCE / 'pix_rows.py', {'down', 'cyan_mask', 'pixel'},
                  dict(np=np, Image=Image, ndimage=NDIMAGE,
                       OUTLINE=(24, 22, 21), CYAN=(120, 236, 255)))
_centroid = functions(ROOT / 'output/tools/sprite-gen/sprite_gen/frames/extract.py',
                      {'_kcentroid_downscale', '_dominant_block_color'}, dict(Image=Image))


def down(image, factor, method='area_sharp'):
    """Preserve original coverage/cyan and geometry; change only sampled RGB."""
    assert method in METHODS, method
    source = np.asarray(image, dtype=np.uint8)
    cov, rgb, cyan = _area['down'](source, factor)
    if method == 'area':
        return cov, rgb, cyan
    if method == 'area_sharp':
        changed = source.copy()
        colors = Image.fromarray(source[..., :3]).filter(
            ImageFilter.UnsharpMask(radius=1.2, percent=65, threshold=3))
        local = np.asarray(colors.filter(ImageFilter.GaussianBlur(8)), dtype=float)
        colors = np.asarray(colors, dtype=float)
        changed[..., :3] = np.clip(colors + 0.12 * (colors - local), 0, 255).astype(np.uint8)
        _, sampled, _ = _area['down'](changed, factor)
    else:
        pad = int(np.ceil(2 / factor))
        padded = np.pad(source, ((pad, 0), (0, pad), (0, 0)))
        height = padded.shape[0]
        h, w = cov.shape
        box = (0, height - h / factor, w / factor, height)
        sample = Image.fromarray(padded).crop(tuple(round(x) for x in box))
        result = np.asarray(_centroid['_kcentroid_downscale'](
            sample, w, h, detail_bias=method == 'kcentroid_detail'))
        sampled = np.where((result[..., 3] >= 128)[..., None], result[..., :3], rgb)
    return cov, sampled, cyan


def metric(image):
    a = np.asarray(image.convert('RGBA'))
    mask = a[..., 3] > 0
    colors, counts = np.unique(a[mask, :3], axis=0, return_counts=True)
    probabilities = counts / counts.sum()
    lum = a[..., :3] @ np.array([.299, .587, .114])
    cross = NDIMAGE.generate_binary_structure(2, 1)
    boundary = mask & ~morphology(mask, cross, True)
    interior = morphology(mask, cross, True)
    # Count neighbouring interior contrasts; pose changes make this a descriptor,
    # not an objective likeness score or a license to maximize visual noise.
    deltas = []
    for axis in (0, 1):
        common = np.take(interior, range(interior.shape[axis] - 1), axis=axis) & np.take(
            interior, range(1, interior.shape[axis]), axis=axis)
        deltas.extend(np.abs(np.diff(lum, axis=axis))[common].tolist())
    return dict(opaque_pixels=int(mask.sum()), bbox=list(image.getbbox()),
                unique_colors=len(colors), effective_colors_entropy=float(2 ** (-sum(probabilities * np.log2(probabilities)))),
                luma_percentiles_10_50_90=np.percentile(lum[mask], [10, 50, 90]).tolist(),
                luma_tiers=np.histogram(lum[mask], bins=[0, 45, 85, 125, 165, 205, 256])[0].tolist(),
                dark_boundary_fraction=float(np.mean(lum[boundary] < 55)),
                internal_neighbor_delta_mean=float(np.mean(deltas)),
                internal_neighbor_delta_above_20_fraction=float(np.mean(np.asarray(deltas) > 20)))


def sampler(method):
    pr = SimpleNamespace(down=lambda image, factor: down(image, factor, method),
                         pixel=_area['pixel'], OUTLINE=(24, 22, 21), CYAN=(120, 236, 255))
    return functions(SOURCE / 'build_all.py', {'combo_clean', 'combo_pixel', 'combo_point'},
                     dict(np=np, Image=Image, ndimage=NDIMAGE, PR=pr, COMBO_DENSITY=DENSITY))


def source_frames():
    manifest = json.loads((ROOT / 'game/assets/characters/elias/manifest.json').read_text(encoding='utf-8'))
    frames = {}
    for clip, index in [('idle', 0), ('run', 5)]:
        record = manifest['clips'][clip]
        w, h = record['frame_size']
        image = Image.open(ROOT / 'game/assets/characters/elias' / record['sheet']).convert('RGBA')
        # The sheets store every frame in one row.
        assert image.width >= w * (index + 1)
        frames[clip] = image.crop((index * w, 0, (index + 1) * w, h))
    return frames


def panel(rows, path):
    width, height, zoom = 520, 880, 6
    columns = max(len(frames) for _, frames in rows)
    canvas = Image.new('RGB', (width * columns, height * len(rows)), (37, 42, 48))
    draw = ImageDraw.Draw(canvas)
    for row, (method, frames) in enumerate(rows):
        for column, (fid, image) in enumerate(frames.items()):
            crop = image.crop(image.getbbox())
            big = crop.resize((crop.width * zoom, crop.height * zoom), Image.Resampling.NEAREST)
            x, y = column * width, row * height
            canvas.paste(big, (x + (width - big.width) // 2, y + height - 60 - big.height), big)
            draw.text((x + 12, y + 12), f'{method} / {fid} / 6x', fill='white')
            metrics = metric(image)
            draw.text((x + 12, y + 32), f"colors={metrics['unique_colors']} effective={metrics['effective_colors_entropy']:.2f}", fill='white')
            draw.line((x + 10, y + height - 60, x + width - 10, y + height - 60), fill=(80, 95, 105))
    canvas.save(path)


def self_check():
    fixture = np.zeros((32, 28, 4), dtype=np.uint8)
    fixture[4:29, 6:22] = (155, 120, 90, 255)
    fixture[4:29, 6:9, :3] = (24, 22, 21)
    fixture[10:14, 13:17] = (120, 236, 255, 255)
    base = down(fixture, .25, 'area')
    for method in METHODS:
        result = down(fixture, .25, method)
        assert np.array_equal(result[0], base[0]), method
        assert np.array_equal(result[2], base[2]), method
        assert result[1].shape == base[1].shape
        assert np.isfinite(result[1]).all()


def final_compare():
    """Read the finished body and native-weapon pixels without modifying them."""
    self_check()
    frames = source_frames()
    report = dict(method='area_sharp', parameters=PARAMETERS['area_sharp'],
                  reference_frames={'idle': 0, 'run': 5}, zoom=6,
                  visual_observations=VISUAL_OBSERVATIONS,
                  measurements={}, versus_round3={}, input_sha256={},
                  comparison_limit='Final versus round3 includes weapon visibility and placement changes. Whole-image metric deltas are not isolated enhancement effects; use detail-metrics.json for the controlled sampling experiment.')
    for clip in ('idle', 'run'):
        path = ROOT / 'game/assets/characters/elias/sprites' / f'char_elias_{clip}.png'
        report['input_sha256'][str(path.relative_to(ROOT).as_posix())] = hashlib.sha256(path.read_bytes()).hexdigest()
    for fid in ('rs2', 'st1', 'j3'):
        current = HERE / 'pixel' / f'{fid}.png'
        previous = HERE / 'round3/pixel' / f'{fid}.png'
        frames[fid] = Image.open(current).convert('RGBA')
        before = Image.open(previous).convert('RGBA')
        a, b = metric(frames[fid]), metric(before)
        assert frames[fid].size == before.size
        report['versus_round3'][fid] = dict(
            before=b, after=a,
            effective_colors_delta=a['effective_colors_entropy'] - b['effective_colors_entropy'],
            dark_boundary_fraction_delta=a['dark_boundary_fraction'] - b['dark_boundary_fraction'],
            luma_median_delta=a['luma_percentiles_10_50_90'][1] - b['luma_percentiles_10_50_90'][1],
            alpha_changed_pixels=int(np.count_nonzero(np.asarray(frames[fid])[..., 3] != np.asarray(before)[..., 3])))
        for path in (current, previous):
            report['input_sha256'][path.relative_to(ROOT).as_posix()] = hashlib.sha256(path.read_bytes()).hexdigest()
    report['measurements'] = {fid: metric(image) for fid, image in frames.items()}
    tone_before = HERE / 'tone-before/pixel/st1.png'
    if tone_before.exists():
        # Place the corrected stop pose beside idle, and keep its exact old pixels.
        frames = {'idle': frames['idle'], 'st1 after': frames['st1'],
                  'st1 before': Image.open(tone_before).convert('RGBA'),
                  'run': frames['run'], 'rs2': frames['rs2'], 'j3': frames['j3']}
        report['tone_before_sha256'] = hashlib.sha256(tone_before.read_bytes()).hexdigest()
        report['tone_report'] = 'tone-report.md'
        report['measurements'] = {fid: metric(image) for fid, image in frames.items()}
    output = HERE / 'detail-compare.png'
    panel([('native tool / material tone to idle', frames)], output)
    report['output'] = dict(path='detail-compare.png', size=list(Image.open(output).size),
                          sha256=hashlib.sha256(output.read_bytes()).hexdigest())
    (HERE / 'v4/detail-final.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print('Final detail comparison saved; input pixels unchanged.')


def main():
    self_check()
    archive = HERE / 'round3'
    out = HERE / 'v4'
    out.mkdir(exist_ok=True)
    palette = Image.open(SOURCE / 'final_air/pal_v6.png')
    track = json.loads((archive / 'back_track.json').read_text(encoding='utf-8'))
    records = {r['id']: r for r in track['frames']}
    master = Image.open(archive / 'back_tool.png').convert('RGBA')
    affine = functions(SOURCE / 'final_combo/compose_combo.py', {'affine'}, dict(np=np, Image=Image))['affine']
    refs = source_frames()
    report = dict(parameters=PARAMETERS, methods={}, native_resample={}, source_resolution={},
                  visual_observations=VISUAL_OBSERVATIONS,
                  reference_frames={'idle': 0, 'run': 5},
                  metric_definitions={
                      'effective_colors_entropy': '2^Shannon entropy of opaque RGB frequencies; not a quality score',
                      'dark_boundary_fraction': 'fraction of 4-neighbour inner alpha boundary with Rec601 luma <55; cyan and highlights can legitimately interrupt it',
                      'luma_tiers': 'opaque counts in [0,45),[45,85),[85,125),[125,165),[165,205),[205,256)',
                      'internal_neighbor_delta': 'absolute luma difference over adjacent pixels both one pixel inside silhouette; describes detail plus noise',
                  })
    rows = []
    for method in METHODS:
        frames = dict(refs)
        current = sampler(method)
        for fid in ('rs2', 'st1', 'j3'):
            record = records[fid]
            source = Image.open(archive / 'composed' / f'{fid}.png').convert('RGBA')
            tool = Image.new('RGBA', source.size) if record['hidden'] else affine(
                master, np.array(record['tool_matrix']), track['master']['anchor_px'],
                record['output_anchor_px'], source.size)
            pixel, crop = current['combo_pixel'](source, palette, tool)
            px, py = current['combo_point']((100 * DENSITY, 158 * DENSITY), source.size, crop)
            image = Image.new('RGBA', (200, 175))
            image.alpha_composite(pixel, (round(100 - px), 158 - pixel.height))
            baseline = Image.open(archive / 'pixel' / f'{fid}.png').convert('RGBA')
            assert np.array_equal(np.asarray(image)[..., 3], np.asarray(baseline)[..., 3]), (method, fid)
            if method == 'area':
                assert image.tobytes() == baseline.tobytes(), fid
            frames[fid] = image
        report['methods'][method] = {fid: metric(image) for fid, image in frames.items()}
        rows.append((method, frames))
    panel(rows, out / 'detail-methods.png')
    for fid in ('rs2', 'st1', 'j3'):
        record = records[fid]
        raw = Image.open(archive / 'body/frames' / f'{fid}.png').convert('RGBA')
        factor = record['body_calibration']['factor']
        report['source_resolution'][fid] = dict(
            raw_body_size=list(raw.size), raw_opaque_pixels=int((np.asarray(raw)[..., 3] > 127).sum()),
            upscale_before_sampling=factor, source_pixels_per_output_pixel=DENSITY / factor,
            source=record['source'], source_frame=record['source_frame'])
        scaled = raw.transform((math.ceil(raw.width * factor), math.ceil(raw.height * factor)),
                               Image.Transform.AFFINE, (1 / factor, 0, 0, 0, 1 / factor, 0),
                               resample=Image.Resampling.BICUBIC)
        target = tuple(max(1, round(n * factor / DENSITY)) for n in raw.size)
        direct = np.asarray(raw.resize(target, Image.Resampling.BOX))
        indirect = np.asarray(scaled.resize(target, Image.Resampling.BOX))
        common = (direct[..., 3] >= 128) & (indirect[..., 3] >= 128)
        error = np.abs(direct[..., :3].astype(float) - indirect[..., :3].astype(float))[common]
        report['native_resample'][fid] = dict(
            target_size=list(target), common_opaque_pixels=int(common.sum()),
            direct_vs_bicubic_then_area_rgb_mae=float(error.mean()),
            direct_vs_bicubic_then_area_rgb_p95=float(np.percentile(error, 95)),
            alpha_threshold_changed_pixels=int(np.count_nonzero((direct[..., 3] >= 128) != (indirect[..., 3] >= 128))),
            caveat='Controlled body-only BOX comparison at equal target size; includes BICUBIC filtering and ceil-size/grid phase, excludes head warp, weapon and final alignment.')
    report['source_resolution']['idle'] = dict(source='design/identity/S1_idle_cut.png', raw_body_size=[496, 1305], source_pixels_per_output_pixel=(1306 / 86 * 88 / 120) * .99)
    run = Image.open(SOURCE / 'final_run/derived/run48/frame-5.png')
    report['source_resolution']['run'] = dict(source='final_run/derived/run48/frame-5.png', raw_cell_size=list(run.size), foreground_bbox=list(run.getbbox()), source_pixels_per_output_pixel=(1306 / 86 * 88 / 120) * .35)
    (out / 'detail-metrics.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    for method in METHODS:
        print(method, {fid: round(r['effective_colors_entropy'], 2) for fid, r in report['methods'][method].items()})
    print('native_resample', report['native_resample'])


if __name__ == '__main__':
    if '--final' in sys.argv:
        final_compare()
    else:
        main()
