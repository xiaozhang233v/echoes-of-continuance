"""Deterministic, offline fixed-head preview. No writes outside this directory.

Run with output/tools/sprite-gen/.venv/Scripts/python.exe -B; --check is read-only.
Coordinates and manual decisions in edits.json use the native 228x135 canvas.
"""
import argparse
from collections import deque
import hashlib
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
sys.path.insert(0, str(HERE))
import detail_compare as dc

# Extract only the loader, avoiding the previous build scripts' import side effects.
load_frames = dc.functions(HERE / 'fix21/build_fix21.py', {'load_frames'},
                          dict(Image=Image))['load_frames']


def points(mask):
    ys, xs = np.where(mask)
    return [[int(x), int(y)] for x, y in zip(xs, ys)]


def point_mask(shape, coordinates):
    result = np.zeros(shape, dtype=bool)
    for x, y in coordinates:
        result[y, x] = True
    return result


def adjacent(mask):
    p = np.pad(mask, 1)
    return p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]


def connected(mask, seeds, diagonal=False):
    """Flood only the supplied colour class, from its below-box seed pixels."""
    result = seeds & mask
    todo = deque((int(y), int(x)) for y, x in np.argwhere(result))
    h, w = mask.shape
    steps = ((-1, 0), (1, 0), (0, -1), (0, 1))
    if diagonal:
        steps += ((-1, -1), (-1, 1), (1, -1), (1, 1))
    while todo:
        y, x = todo.popleft()
        for dy, dx in steps:
            yy, xx = y + dy, x + dx
            if 0 <= yy < h and 0 <= xx < w and mask[yy, xx] and not result[yy, xx]:
                result[yy, xx] = True
                todo.append((yy, xx))
    return result


def holes(opaque, diagonal=False):
    seeds = np.zeros_like(opaque)
    seeds[[0, -1], :] = True
    seeds[:, [0, -1]] = True
    return ~opaque & ~connected(~opaque, seeds, diagonal)


def box_mask(shape, box):
    x0, y0, x1, y1 = box  # half-open, as in PIL.crop
    result = np.zeros(shape, dtype=bool)
    result[y0:y1, x0:x1] = True
    return result


def shifted(a, dx, dy):
    result = np.roll(a, (dy, dx), axis=(0, 1))
    if dy > 0:
        result[:dy] = 0
    elif dy < 0:
        result[dy:] = 0
    if dx > 0:
        result[:, :dx] = 0
    elif dx < 0:
        result[:, dx:] = 0
    return result


def automatic_front(a, box, palettes):
    """Sample allowed RGB classes below the box, then use 4-connectivity."""
    below = np.indices(a.shape[:2])[0] >= box[3]
    opaque = a[..., 3] > 0
    result = {}
    for name, colors in palettes.items():
        sampled = {tuple(c) for c in a[below & opaque, :3].tolist()}
        colors = [c for c in colors if tuple(c) in sampled]
        same_class = np.zeros(a.shape[:2], dtype=bool)
        for color in colors:
            same_class |= opaque & np.all(a[..., :3] == color, axis=2)
        result[name] = connected(same_class, below & same_class)
    return result


def front_masks(a, box, data, index):
    classes = automatic_front(a, box, data['palettes'])
    manual = data['frames'][str(index)]
    for name, mask in classes.items():
        correction = manual.get(name, {})
        mask |= point_mask(mask.shape, correction.get('include', []))
        mask &= ~point_mask(mask.shape, correction.get('exclude', []))
        assert not np.any(mask & (a[..., 3] == 0)), (index, name, 'transparent front')
    return classes


def registration(arrays, data):
    heads = []
    for i, a in enumerate(arrays):
        mask = point_mask(a.shape[:2], data['frames'][str(i)]['head'])
        head = np.zeros_like(a)
        head[mask] = a[mask]
        # All heads plus the alignment margin fit this fixed crop.
        heads.append(head[20:56, 108:144])
    shifts = sorted(((dx, dy) for dx in range(-3, 4) for dy in range(-3, 4)),
                    key=lambda p: (abs(p[0]) + abs(p[1]), abs(p[0]), abs(p[1]), p))
    costs = np.zeros((48, 48), dtype=int)
    offsets = np.zeros((48, 48, 2), dtype=int)
    for i, head in enumerate(heads):
        variants = np.array([shifted(head, dx, dy) for dx, dy in shifts])
        for j, target in enumerate(heads):
            difference = np.any(variants != target, axis=3).sum(axis=(1, 2))
            best = int(difference.argmin())
            costs[i, j] = difference[best]
            offsets[i, j] = shifts[best]
    reference = int(costs.sum(axis=1).argmin())
    raw = offsets[reference].copy()
    aligned = raw.copy()
    aligned[:, 0] = int(np.median(raw[:, 0]))
    # Simultaneous cyclic removal avoids order-dependent in-place smoothing.
    for _ in range(48):
        y = aligned[:, 1].copy()
        previous, following = np.roll(y, 1), np.roll(y, -1)
        spikes = ((y > previous) & (y > following)) | ((y < previous) & (y < following))
        if not spikes.any():
            break
        aligned[spikes, 1] = np.rint((previous[spikes] + following[spikes]) / 2).astype(int)
    assert np.abs(aligned[:, 1] - np.roll(aligned[:, 1], 1)).max() <= 1
    return reference, raw, aligned, costs.sum(axis=1)


def union_head_box(arrays, data, offsets):
    """Union the old heads and upper-tool pixels in reference coordinates +1 px."""
    shape = arrays[0].shape[:2]
    union = np.zeros(shape, dtype=bool)
    for i, (a, (dx, dy)) in enumerate(zip(arrays, offsets)):
        dx, dy = int(dx), int(dy)
        old_box = [data['box'][0] + dx, data['box'][1] + dy,
                   data['box'][2] + dx, data['box'][3] + dy]
        classes = front_masks(a, old_box, data, i)
        old_block = (a[..., 3] > 0) & box_mask(shape, old_box)
        old_block &= ~(classes['scarf'] | classes['arm'])
        head = point_mask(shape, data['frames'][str(i)]['head'])
        union |= shifted(old_block | head, -dx, -dy)
    ys, xs = np.where(union)
    return [int(xs.min()) - 1, int(ys.min()) - 1,
            int(xs.max()) + 2, int(ys.max()) + 2]


def seam_fill(result, old, reference, region, front, block):
    """Apply 2a before 2b, propagating restored pixels until a fixed point."""
    filled_reference = np.zeros(region.shape, dtype=bool)
    filled_original = np.zeros(region.shape, dtype=bool)
    iterations = 0
    while True:
        candidates = region & (result[..., 3] == 0) & (old[..., 3] > 0)
        take_reference = candidates & (reference[..., 3] > 0)
        result[take_reference] = reference[take_reference]
        filled_reference |= take_reference
        block |= take_reference
        take_original = candidates & ~take_reference & adjacent(front | block)
        result[take_original] = old[take_original]
        filled_original |= take_original
        block |= take_original
        if not (take_reference.any() or take_original.any()):
            break
        iterations += 1
    return filled_reference, filled_original, iterations


def compose(arrays, data, reference, offsets):
    box = union_head_box(arrays, data, offsets)
    shape = arrays[0].shape[:2]
    reference_head = point_mask(shape, data['frames'][str(reference)]['head'])
    outputs, records = [], []
    for i, (a, (dx, dy)) in enumerate(zip(arrays, offsets)):
        dx, dy = int(dx), int(dy)
        moved_box = [box[0] + dx, box[1] + dy, box[2] + dx, box[3] + dy]
        initial_bottom = moved_box[3]
        extension = dict(requested=i in (1, 2, 35, 36, 37, 42, 43),
                         from_bottom=initial_bottom, to_bottom=initial_bottom,
                         reason='no_exposed_break_after_union_and_fill')
        while True:
            aligned_box = [moved_box[0] - dx, moved_box[1] - dy,
                           moved_box[2] - dx, moved_box[3] - dy]
            inside = box_mask(shape, aligned_box)
            reference_classes = front_masks(arrays[reference], aligned_box, data, reference)
            reference_front = reference_classes['scarf'] | reference_classes['arm']
            template = np.zeros_like(arrays[reference])
            template[inside & ~reference_front] = arrays[reference][inside & ~reference_front]
            region = box_mask(shape, moved_box)
            classes = front_masks(a, moved_box, data, i)
            all_front = classes['scarf'] | classes['arm']
            front = region & all_front
            source_head = point_mask(shape, data['frames'][str(i)]['head'])
            assert not np.any(source_head & front), (i, 'Head/front labels overlap')
            pasted = shifted(template, dx, dy)
            result = a.copy()
            result[region] = pasted[region]
            result[front] = a[front]
            block = (pasted[..., 3] > 0) & ~front
            filled_reference, filled_original, iterations = seam_fill(
                result, a, shifted(arrays[reference], dx, dy), region, all_front, block)
            rec = dict(box=moved_box.copy(), region=region, classes=classes,
                       front=front, template=pasted, block=block,
                       seam_reference=filled_reference, seam_original=filled_original,
                       seam_iterations=iterations, tool_extension=extension)
            _, edges = seam_steps(result, rec, shifted(reference_head, dx, dy))
            if not extension['requested'] or not any(e['unmatched_exposed_edge'] for e in edges):
                break
            # Only the seven named frames may extend down to the scarf covering
            # the exposed tool columns. Never silently enlarge every frame.
            tool_x = np.where(block[moved_box[3] - 1, :116])[0]
            targets = []
            for x in tool_x:
                below = np.where(classes['scarf'][moved_box[3]:, x])[0]
                if len(below):
                    targets.append(moved_box[3] + int(below[0]) + 1)
            if moved_box[3] != initial_bottom or not targets:
                extension['reason'] = 'unresolved_exposed_break'
                break
            moved_box[3] = max(targets)
            extension.update(to_bottom=moved_box[3], reason='extended_behind_scarf')
        for fill in data['frames'][str(i)].get('pixel_fills', []):
            x, y = fill['xy']
            sx, sy = fill['donor_xy']
            assert result[y, x, 3] == 0 and region[y, x] and not front[y, x]
            assert arrays[reference][y - dy, x - dx, 3] == 0
            assert abs(sx - x) + abs(sy - y) == 1 and block[sy, sx] and not front[sy, sx]
            assert result[sy, sx, 3] > 0 and result[sy, sx].tolist() == fill['rgba']
            result[y, x] = fill['rgba']
            block[y, x] = True
        outputs.append(result)
        records.append(rec)
    return outputs, records


def seam_steps(a, record, head):
    """Compare exposed tool contour endpoints across the two box edges.

    Scarf-covered endpoints are explicitly omitted. The head mask prevents the
    face from being mistaken for the tool. The upper tool is left of x116.
    """
    x0, y0, x1, y1 = record['box']
    front = record['classes']['scarf'] | record['classes']['arm']
    yy, xx = np.indices(a.shape[:2])
    tool = (a[..., 3] > 0) & ~front & ~head & (xx < 116)
    rows = []
    for edge, v0, v1, f0, f1 in (
        ('bottom', tool[y1 - 1], tool[y1], front[y1 - 1], front[y1]),
        ('left', tool[:, x0], tool[:, x0 - 1], front[:, x0], front[:, x0 - 1]),
    ):
        lo, hi = (max(0, x0 - 3), 116) if edge == 'bottom' else (y0, y1)
        spans = [np.where(v[lo:hi])[0] + lo for v in (v0, v1)]
        endpoints = [[int(s.min()), int(s.max())] if len(s) else None for s in spans]
        steps = []
        unmatched = False
        if all(len(s) for s in spans):
            for n, direction in ((0, -1), (1, 1)):
                p, q = endpoints[0][n], endpoints[1][n]
                # Foreground occlusion ends a visible interval, not the tool.
                if not f0[max(0, min(len(f0) - 1, p + direction))] and not f1[max(0, min(len(f1) - 1, q + direction))]:
                    steps.append(abs(p - q))
        elif any(len(s) for s in spans):
            side = 0 if len(spans[0]) else 1
            lo_span, hi_span = endpoints[side]
            opposite_front = (f0, f1)[1 - side]
            unmatched = not opposite_front[max(0, lo_span - 1):hi_span + 2].any()
        rows.append(dict(edge=edge, endpoints=endpoints, measured_steps=steps,
                         max_step=max(steps, default=0),
                         unmatched_exposed_edge=bool(unmatched),
                         status=('unmatched_exposed_edge' if unmatched else
                                 'exposed' if steps else 'occluded_or_no_crossing')))
    # A missing exposed side has no measurable step; never report it as zero.
    maximum = None if any(r['unmatched_exposed_edge'] for r in rows) else max(r['max_step'] for r in rows)
    return maximum, rows


def measurements(arrays, outputs, records, data, reference, raw, offsets, scores):
    rows = []
    original_head = point_mask(arrays[0].shape[:2], data['frames'][str(reference)]['head'])
    # Compare actual de-offset non-front pixels, including transparent RGBA.
    # Seam fills remain non-front; never exempt them to obtain a passing result.
    canonical = np.zeros_like(arrays[0])
    seen = np.zeros(arrays[0].shape[:2], dtype=bool)
    aligned = []
    for new, rec, (dx, dy) in zip(outputs, records, offsets):
        image = shifted(new, -int(dx), -int(dy))
        eligible = shifted(rec['region'] & ~rec['front'], -int(dx), -int(dy))
        canonical[eligible & ~seen] = image[eligible & ~seen]
        seen |= eligible
        aligned.append((image, eligible))
    for i, (old, new, rec) in enumerate(zip(arrays, outputs, records)):
        region, front = rec['region'], rec['front']
        opaque = new[..., 3] > 0
        top = int(np.where(opaque)[0].min())
        old_head = point_mask(old.shape[:2], data['frames'][str(i)]['head'])
        head = (shifted(original_head, *map(int, offsets[i]))
                | (old_head & rec['seam_original'])) & ~front & opaque
        visible_block = rec['block'] & ~front & opaque
        scarf = rec['classes']['scarf']
        gap = ~opaque & adjacent(visible_block) & adjacent(scarf | rec['classes']['arm'])
        old_holes8, new_holes8 = holes(old[..., 3] > 0, True), holes(opaque, True)
        old_holes4, new_holes4 = holes(old[..., 3] > 0), holes(opaque)
        seam, detail = seam_steps(new, rec, head)
        rows.append(dict(frame=i, raw_offset=raw[i].tolist(), offset=offsets[i].tolist(),
                         box=rec['box'], front_pixels=int(front.sum()),
                         scarf_pixels=int((front & scarf).sum()),
                         arm_pixels=int((front & rec['classes']['arm']).sum()),
                         head_top_y=top, head_centroid_x=float(np.where(head)[1].mean()),
                         top16_centroid_x=float(np.where(opaque[top:top + 16])[1].mean()),
                         non_front_mismatch=int(np.any(aligned[i][0] != canonical, axis=2)[aligned[i][1]].sum()),
                         non_front_difference_positions=points(shifted(
                             np.any(aligned[i][0] != canonical, axis=2) & aligned[i][1],
                             *map(int, offsets[i]))),
                         front_mismatch=int(np.any(new != old, axis=2)[front].sum()),
                         outside_mismatch=int(np.any(new != old, axis=2)[~region].sum()),
                         old_holes8=points(old_holes8), new_holes8=points(new_holes8 & ~old_holes8),
                         new_holes4=points(new_holes4 & ~old_holes4), gaps=points(gap),
                         original_head_outside_box=points(old_head & ~region),
                         original_head_remaining_outside_new=points(
                             old_head & ~shifted(original_head, *map(int, offsets[i]))
                             & ~front & opaque & np.all(new == old, axis=2)),
                         original_head_restored_by_seam=points(
                             old_head & rec['seam_original']
                             & ~shifted(original_head, *map(int, offsets[i]))),
                         seam_reference_pixels=points(rec['seam_reference']),
                         seam_original_pixels=points(rec['seam_original']),
                         seam_iterations=rec['seam_iterations'],
                         tool_extension=rec['tool_extension'],
                         tool_seam_step=seam, tool_seam_edges=detail))
    tops = np.array([r['head_top_y'] for r in rows])
    tests = {
        '48_frames_228x135': len(outputs) == 48 and all(a.shape == (135, 228, 4) for a in outputs),
        'non_front_identical': all(r['non_front_mismatch'] == 0 for r in rows),
        'front_original_rgba': all(r['front_mismatch'] == 0 for r in rows),
        'outside_box_original_rgba': all(r['outside_mismatch'] == 0 for r in rows),
        'no_original_head_outside_box': all(not r['original_head_outside_box'] for r in rows),
        'no_original_head_outside_new_head': all(not r['original_head_remaining_outside_new'] for r in rows),
        'no_new_enclosed_transparency_8': all(not r['new_holes8'] for r in rows),
        'no_new_enclosed_transparency_4': all(not r['new_holes4'] for r in rows),
        'no_head_scarf_gap': all(not r['gaps'] for r in rows),
        'head_top_range_26_28': bool(np.all((tops >= 26) & (tops <= 28))),
        'cyclic_top_step_at_most_1': bool(np.abs(tops - np.roll(tops, 1)).max() <= 1),
        'head_centroid_spread_at_most_0_5': float(np.ptp([r['head_centroid_x'] for r in rows])) <= 0.5,
        'top16_centroid_spread_at_most_0_5': float(np.ptp([r['top16_centroid_x'] for r in rows])) <= 0.5,
        'tool_seam_step_at_most_1': all(r['tool_seam_step'] is not None and r['tool_seam_step'] <= 1 for r in rows),
        'no_unmatched_exposed_tool_edge': all(not e['unmatched_exposed_edge'] for r in rows for e in r['tool_seam_edges']),
    }
    examples = []
    for i, x, y in ((4, 125, 27), (35, 138, 32), (40, 126, 26)):
        dx, dy = map(int, offsets[i])
        examples.append(dict(frame=i, xy=[x, y], reference_xy=[x - dx, y - dy],
                             original_rgba=arrays[i][y, x].tolist(),
                             reference_rgba=arrays[reference][y - dy, x - dx].tolist(),
                             output_rgba=outputs[i][y, x].tolist(),
                             front=bool(records[i]['front'][y, x]),
                             restored_by_rule_2b=bool(records[i]['seam_original'][y, x])))
    return dict(reference_frame=reference, medoid_scores=scores.tolist(),
                box=union_head_box(arrays, data, offsets), previous_box=data['box'],
                pivot=[114, 133], tests=tests, frames=rows, conflict_examples=examples)


BG = (55, 55, 55)
TEXT = (235, 235, 235)
HEAD_CROP = (90, 23, 145, 55)
SEAM_CROP = (98, 20, 147, 65)  # Inclusive task coordinates x98..146, y20..64.


def seam_check_image(old, new):
    width = (SEAM_CROP[2] - SEAM_CROP[0]) * 8
    height = (SEAM_CROP[3] - SEAM_CROP[1]) * 8
    cell_height = 2 * (height + 20)
    canvas = Image.new('RGB', (4 * width, 12 * cell_height), (255, 0, 255))
    draw = ImageDraw.Draw(canvas)
    draw.fontmode = '1'
    for i in range(48):
        x, y = (i % 4) * width, (i // 4) * cell_height
        for side, (frames, label) in enumerate(((old, 'fix21'), (new, 'fix22'))):
            top = y + side * (height + 20)
            draw.rectangle((x, top, x + width - 1, top + 19), fill=BG)
            draw.text((x + 5, top + 4), f'{label} / frame {i:02}', fill=TEXT)
            im = frames[i].crop(SEAM_CROP).resize((width, height), Image.Resampling.NEAREST)
            canvas.paste(im, (x, top + 20), im)
    return canvas


def preview_images(old, new):
    """Return native nearest-neighbour previews and the all-frame contact sheet."""
    def pair(index, scale, crop=None):
        a, b = old[index], new[index]
        if crop is not None:
            a, b = a.crop(crop), b.crop(crop)
        w, h = a.size
        canvas = Image.new('RGB', (w * scale * 2, h * scale + 20), BG)
        draw = ImageDraw.Draw(canvas)
        draw.fontmode = '1'
        for side, (im, name) in enumerate(((a, 'fix21'), (b, 'fix22'))):
            im = im.resize((w * scale, h * scale), Image.Resampling.NEAREST)
            canvas.paste(im, (side * w * scale, 20), im)
            draw.text((side * w * scale + 5, 4), f'{name} / {index:02}', fill=TEXT)
        return canvas

    sampled = list(range(1, 48, 2))
    run = [pair(i, 4) for i in sampled]
    head = [pair(i, 6, HEAD_CROP) for i in range(48)]
    w, h = old[0].size
    cell_w, cell_h = w * 3, h * 3 + 20
    contact = Image.new('RGB', (8 * cell_w, 6 * cell_h), BG)
    draw = ImageDraw.Draw(contact)
    draw.fontmode = '1'
    for i, im in enumerate(new):
        x, y = (i % 8) * cell_w, (i // 8) * cell_h
        scaled = im.resize((w * 3, h * 3), Image.Resampling.NEAREST)
        contact.paste(scaled, (x, y + 20), scaled)
        draw.text((x + 5, y + 4), f'run48_{i}', fill=TEXT)
    delays = [30 if i % 2 == 0 else 40 for i in range(24)]
    return {
        'run_compare.gif': (run, delays),
        'run_compare_slow4.gif': (run, [t * 4 for t in delays]),
        'head_compare.gif': (head, [100] * 48),
    }, contact


def save_exact_gif(path, frames, delays):
    """fix16.save_pair's exact palette codec, with caller-specified loop delays."""
    colors = sorted({color for frame in frames for _, color in frame.getcolors(256)})
    assert len(colors) <= 256, 'Preview palette exceeds GIF capacity'
    palette = [v for c in colors for v in c] + [0] * (768 - len(colors) * 3)
    lookup = np.zeros(1 << 24, dtype=np.uint8)
    for i, (r, g, b) in enumerate(colors):
        lookup[(r << 16) | (g << 8) | b] = i
    encoded = []
    for frame in frames:
        rgb = np.asarray(frame, dtype=np.uint32)
        indices = lookup[(rgb[..., 0] << 16) | (rgb[..., 1] << 8) | rgb[..., 2]]
        p = Image.fromarray(indices)
        p.putpalette(palette)
        assert p.convert('RGB').tobytes() == frame.tobytes()
        encoded.append(p)
    encoded[0].save(path, save_all=True, append_images=encoded[1:],
                    duration=delays, loop=0, optimize=False, disposal=2)


def check_previews(old, new, output_dir):
    expected, contact = preview_images(old, new)
    rows = []
    for name, (frames, delays) in expected.items():
        with Image.open(Path(output_dir) / name) as gif:
            assert gif.n_frames == len(frames), (name, gif.n_frames, len(frames))
            assert gif.info['loop'] == 0, name
            for i, frame in enumerate(frames):
                gif.seek(i)
                assert gif.info['duration'] == delays[i], (name, i, gif.info['duration'])
                assert gif.size == frame.size, (name, i, gif.size)
                assert gif.convert('RGB').tobytes() == frame.tobytes(), (name, i)
        rows.append(dict(file=name, frames=len(frames), durations_ms=delays,
                         total_ms=sum(delays), size=list(frames[0].size)))
    with Image.open(Path(output_dir) / 'contact.png') as actual:
        assert actual.size == contact.size
        assert actual.convert('RGB').tobytes() == contact.tobytes()
    seam = seam_check_image(old, new)
    with Image.open(Path(output_dir) / 'seam_check.png') as actual:
        assert actual.size == seam.size
        assert actual.convert('RGB').tobytes() == seam.tobytes()
    rows.append(dict(file='seam_check.png', frames=48, size=list(seam.size),
                     crop_inclusive=[98, 20, 146, 64], scale=8,
                     background='#FF00FF', order='fix21_above_fix22'))
    return rows


def previews(old, new, output_dir):
    output_dir = Path(output_dir)
    expected, contact = preview_images(old, new)
    for name, (frames, delays) in expected.items():
        save_exact_gif(output_dir / name, frames, delays)
    contact.save(output_dir / 'contact.png')
    seam_check_image(old, new).save(output_dir / 'seam_check.png')
    return check_previews(old, new, output_dir)


def write_report(result, data):
    previous = (OUT / 'report.md').read_text(encoding='utf-8')
    stage_a = '## Stage A 结果\n' + previous.split('## Stage A 结果\n', 1)[1].split('\n## ', 1)[0]
    failed = [name for name, passed in result['tests'].items() if not passed]
    rows = result['frames']
    lines = ['# fix22：固定跑步头部离线预览', '',
             '日期：2026-11-22。依据根目录 `CODEX_TASK_run-head-fix2-2026-11-22.md` 及其继承的两份任务文件。', '',
             '**已按接入任务补齐 4 个透明点；其余已接受的严格检查失败照实保留，没有放宽检查。**' if failed else '**离线预览及所有逐像素检查通过。**', '',
             stage_a.rstrip(), '', '## Stage B 结果', '',
             '以下路径均相对 `assets/characters/elias_final/source/final_move/fix22/`。', '',
             f"- 参考头：`run48_{result['reference_frame']}`。48×48 配对，在 ±3 px 整数平移内计 RGBA 不同像素数；总分最小者为 medoid。全部得分在 `verification.json`。",
             '- 头部语义轮廓经原始像素与总览核对，显式保存在 `edits.json`；轮廓排除了工具、围巾和拳头，下颌阴影的归属是人工边界判断。',
             '- 横移统一采用配准 dx 的中位数；纵移同步去除单帧尖峰，含 47→0 循环。逐帧原始及最终偏移见下表和 `verification.json`。',
             f"- 原盒 `{result['previous_box']}`。将 48 帧旧头轮廓及原盒内非前景上部工具去偏移取并集，再向四边各扩 1 px，得到半开联合盒 `{result['box']}`；画布 228×135，pivot `[114,133]` 不变。",
             '- 前景先从该帧盒下方采样围巾、手套/袖子颜色类，再按同类四连通向上扩展。共享颜色的误分使用 `edits.json` 中逐帧 include/exclude 像素列表纠正；前景始终取该帧原始 RGBA。',
             '- 清空盒内非前景，粘贴参考块，再恢复本帧前景；盒外完整 RGBA 不变，因此腿、护膝、脚和下方工具均受保护。',
             '- 然后仅对盒内“输出透明、fix21 不透明”的点，先执行 2a（参考原图不透明则取参考色），再执行 2b（邻接前景或新块则取 fix21 原色）。补点加入新块，重复至不变。补点仍属于非前景，没有为了通过检查重新分类。',
             f"- 2a 共补 {sum(len(r['seam_reference_pixels']) for r in rows)} 点，2b 共补 {sum(len(r['seam_original_pixels']) for r in rows)} 点；逐帧补点来源及迭代次数见 `verification.json`。",
             '- 所有手工分类调整帧号：' + ', '.join(str(i) for i in range(48) if any(data['frames'][str(i)].get(c, {}).get(k) for c in ('scarf', 'arm') for k in ('include', 'exclude'))) + '。没有生成式绘图。', '',
             '## 验收结果', '', '| 检查 | 结果 |', '|---|---|']
    labels = {
        '48_frames_228x135': '48 帧，228×135',
        'non_front_identical': '去偏移后实际输出的盒内非前景跨帧一致（含透明 RGBA 和补点）',
        'front_original_rgba': '前景保留各帧原始 RGBA',
        'outside_box_original_rgba': '盒外逐像素 RGBA 与 fix21 一致',
        'no_original_head_outside_box': '联合盒外原头像素为 0',
        'no_original_head_outside_new_head': '固定参考头外没有原头 RGBA 残留',
        'no_new_enclosed_transparency_8': '无新增封闭透明像素（八邻域）',
        'no_new_enclosed_transparency_4': '无新增封闭透明像素（另测四邻域）',
        'no_head_scarf_gap': '无同时四邻接头块和前景（围巾或手臂）的透明像素',
        'head_top_range_26_28': '从输出测量头顶 y26–28',
        'cyclic_top_step_at_most_1': '循环相邻头顶差 ≤1 px',
        'head_centroid_spread_at_most_0_5': '可见头部 x 质心跨度 ≤0.5 px',
        'top16_centroid_spread_at_most_0_5': '独立顶部 16 行 x 质心跨度 ≤0.5 px',
        'tool_seam_step_at_most_1': '工具接缝最大阶差 ≤1 px',
        'no_unmatched_exposed_tool_edge': '工具没有未经遮挡解释的单侧断口',
    }
    lines += [f"| {labels.get(name, name)} | {'通过' if passed else '未通过'} |" for name, passed in result['tests'].items()]
    lines += ['', f"实际头顶范围 {min(r['head_top_y'] for r in rows)}–{max(r['head_top_y'] for r in rows)}；可见头部 x 质心跨度 {np.ptp([r['head_centroid_x'] for r in rows]):.6f} px；顶部 16 行跨度 {np.ptp([r['top16_centroid_x'] for r in rows]):.6f} px。", '',
              '孔洞按坐标集合比较，不能以总数抵销；保留 fix21 原有下方孔洞。四邻域与八邻域均记录。缺口使用任务明确的四邻接定义，包含盒外接缝，不排除原有缺口。', '',
              '工具阶差比较盒底相邻行及盒左相邻列的露出轮廓端点；围巾挡住的端点标为遮挡，不把身体宽度误当工具。端点坐标及每边状态保存在 `verification.json`。', '',
              '| 帧 | 原始 dx,dy | 最终 dx,dy | 前景(围巾/手臂) | 头顶 y | 工具最大阶差 | 新孔 8/4 | 缺口 |',
              '|---|---|---|---:|---:|---:|---:|---:|']
    for r in rows:
        seam = '断口，无法测量' if r['tool_seam_step'] is None else str(r['tool_seam_step'])
        lines.append(f"| {r['frame']} | {r['raw_offset']} | {r['offset']} | {r['front_pixels']} ({r['scarf_pixels']}/{r['arm_pixels']}) | {r['head_top_y']} | {seam} | {len(r['new_holes8'])}/{len(r['new_holes4'])} | {len(r['gaps'])} |")
    lines += ['', '## 本轮规则冲突与未通过项', '',
              f"联合盒外旧头为 {sum(len(r['original_head_outside_box']) for r in rows)} 点；固定参考头外仍呈原头 RGBA 的像素共 {sum(len(r['original_head_remaining_outside_new']) for r in rows)} 点，"
              f"其中可确定由 2b 复制回来的旧头为 {sum(len(r['original_head_restored_by_seam']) for r in rows)} 点。后一个来源统计避免将参考围巾与原头恰好同色误认为旧头复制。",
              '非前景一致性以每个去偏移坐标的首个非前景输出为基准，比较其他帧的实际 RGBA；补缝像素也参加比较。', '',
              '**冲突 1：2b 必须恢复与新头四邻接的旧发梢，但参考对应位置透明。**', '',
              '| 帧 | 输出坐标 | 参考坐标 | fix21 RGBA | 参考 RGBA | fix22 RGBA |',
              '|---|---|---|---|---|---|']
    for e in result['conflict_examples']:
        lines.append(f"| {e['frame']} | {e['xy']} | {e['reference_xy']} | {e['original_rgba']} | {e['reference_rgba']} | {e['output_rgba']} |")
    lines += ['', '这些点不是前景，而且直接邻接初始参考头块，所以不依赖多轮传播的解释。不能自行禁止 2b 恢复它们，也不能将其从一致性检查中排除。',
              '非前景跨帧差异帧号：' + ', '.join(str(r['frame']) for r in rows if r['non_front_mismatch']) + '。',
              '2b 恢复旧头的帧号：' + ', '.join(str(r['frame']) for r in rows if r['original_head_restored_by_seam']) + '。', '',
              '**原冲突 2：这些 fix21 透明点原不允许填充；接入任务现明确授权只补 4 点，结果如下。**']
    for r in rows:
        if r['new_holes4']:
            lines.append(f"- 帧 {r['frame']}：{r['new_holes4']}。")
    lines += ['', f"八邻域新增孔为 {sum(len(r['new_holes8']) for r in rows)}；四邻域新增孔为 {sum(len(r['new_holes4']) for r in rows)}，不能只测八邻域。", '',
              f"**冲突 3：严格四邻接缺口仍有 {sum(len(r['gaps']) for r in rows)} 点，分布于 {sum(bool(r['gaps']) for r in rows)} 帧。**",
              '帧号：' + ', '.join(str(r['frame']) for r in rows if r['gaps']) + '。',
              '例如参考帧 31 的 `(129,47)` 原本透明，却同时四邻接头块与围巾；要求所有此类缺口为 0，与只填 fix21 原本不透明的点不能同时满足。',
              '实际头部质心计入 2b 恢复的旧头像素；其跨度与保留的顶部 16 行独立质心跨度均超过 0.5 px，数值见前表。没有仅测参考头掩模而漏算恢复的发梢，也没有删除既有检查。', '',
              '## 指定工具帧处理', '',
              '| 帧 | 联合盒底（半开） | 最终盒底 | 处理 | 最大阶差 |',
              '|---|---:|---:|---|---:|']
    for r in rows:
        e = r['tool_extension']
        if e['requested']:
            action = {'no_exposed_break_after_union_and_fill': '无断口，无需延伸',
                      'extended_behind_scarf': '延伸至围巾遮挡处',
                      'unresolved_exposed_break': '仍有断口，未擅自改规则'}[e['reason']]
            lines.append(f"| {r['frame']} | {e['from_bottom']} | {e['to_bottom']} | {action} | {r['tool_seam_step']} |")
    lines += ['', f"本轮新增手工像素：{sum(len(f.get('pixel_fills', [])) for f in data['frames'].values())} 个；既有 `edits.json` 分类表保持不变。", '',
              '## 补缝与残留逐帧统计', '',
              '| 帧 | 2a/2b 补点 | 迭代数 | 非前景差异 | 盒外旧头 | 固定头外原头 RGBA | 其中 2b 旧头 |',
              '|---|---:|---:|---:|---:|---:|---:|']
    for r in rows:
        lines.append(f"| {r['frame']} | {len(r['seam_reference_pixels'])}/{len(r['seam_original_pixels'])} | {r['seam_iterations']} | {r['non_front_mismatch']} | {len(r['original_head_outside_box'])} | {len(r['original_head_remaining_outside_new'])} | {len(r['original_head_restored_by_seam'])} |")
    interrupted = [r['frame'] for r in rows if r['tool_seam_step'] is None]
    if interrupted:
        lines += ['- 工具接缝例外帧：' + ', '.join(map(str, interrupted)) + '。盒底一侧存在工具而另一侧是未被本帧围巾遮住的透明区域，无法形成可配对的轮廓端点；记为断口，不能把它当作 0 px 台阶通过。']
    leftovers = [r['frame'] for r in rows if r['original_head_outside_box']]
    if leftovers:
        lines += ['- 补充范围检查：名义盒之外仍有原始发梢/头顶像素的帧为 ' + ', '.join(map(str, leftovers)) + '；因盒外必须保持原 RGBA，这些像素没有移除。盒内一致不等于整个头部轮廓已经完全一致，坐标见 `original_head_outside_box`。']
    if failed:
        lines += ['', '未通过项：' + '、'.join(labels.get(name, name) for name in failed) + '。',
                  '具体帧号、像素坐标和接缝端点全部保留在 `verification.json`。`--check` 对这些失败返回非零，不把预览生成等同于验收通过。']
    else:
        lines += ['', '所有列出的检查均已通过。']
    lines += ['', '## 预览及复现', '',
              '- `frames/`：48 个完整 RGBA PNG。',
              '- `run_compare.gif`：左 fix21、右 fix22，最近邻 ×4，采样 tick 1、3…47，24 帧交替 30/40 ms，共 840 ms，无额外末帧停留。',
              '- `run_compare_slow4.gif`：相同画面，时长 ×4，共 3360 ms。',
              '- `head_compare.gif`：48 帧头部对比，最近邻 ×6，100 ms/帧，共 4800 ms。',
              '- `contact.png`：48 帧完整画布，最近邻 ×3，灰底编号。',
              '- `seam_check.png`：x98–146、y20–64（含端点），最近邻 ×8，#FF00FF 洋红底；48 帧各自 fix21 在上、fix22 在下，均有帧号。4 列×12 行，1568×9120。',
              '- 历史视觉复核（补点前）：48 帧逐行查看发现 4/7/11/40 帧封闭透明点；接入任务已批准只修这 4 点，其他预览表现已由主程接受。补后查看记录见本轮 QA 报告。',
              '- 复用 fix21 的加载函数与 fix16 的无损调色板编码方式；fix16 原函数固定添加 500 ms 停顿，因此本脚本保留其编码算法并显式设置任务时序。',
              '- GIF 解码后逐帧核对尺寸、RGB、时序、循环；contact 和 seam_check 也逐像素核对。', '',
              '在仓库根目录执行：', '', '```powershell',
              '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix22/build_fix22.py',
              '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix22/build_fix22.py --check', '```', '',
              '`--check` 只读，重新计算参考帧、配准、遮挡、完整 PNG 与 GIF 验收；输入 SHA-256 固定在 `edits.json`，不读取旧 verification 作为通过依据。', '',
              '本脚本仅制作离线预览；Stage A 表格保留前一阶段结果，镜头实现未改。本轮重新运行的测试及游戏接入记录见 `production/qa/elias-move-2026-11-22.md`。', '',
              '## 2026-11-22 接入前四点补洞', '',
              '依据 `CODEX_TASK_run-head-integration-2026-11-22.md`，只应用 `edits.json` 的 `pixel_fills`；不改分类、偏移、时序或其他帧像素。', '',
              '| 帧 | 补点 | 参考31坐标 | 四邻域头块取色点 | RGBA |',
              '|---|---|---|---|---|']
    for i, entry in data['frames'].items():
        for fill in entry.get('pixel_fills', []):
            lines.append(f"| {i} | {fill['xy']} | {fill['reference_xy']} | {fill['donor_xy']} | {fill['rgba']} |")
    lines += ['', '四点去偏移后均对应参考31的 `[129,47]`，该处透明；因此按规则取右侧四邻域头块的不透明轮廓色 `[24,22,21,255]`。生成时断言取色点属于头块、不是前景。',
              '相对 fix21 无新增封闭透明像素（四邻域及八邻域）必须通过。补缝恢复旧像素导致的非前景差异与旧头残留、约 0.509 px 质心跨度及严格缺口计数，是主程已看过预览并接受的未通过项；仍按原断言返回非零，不再处理。', '']
    (OUT / 'report.md').write_text('\n'.join(lines), encoding='utf-8')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Verify saved files without writing')
    args = parser.parse_args()
    required = [OUT / 'edits.json', OUT / 'report.md', OUT / 'verification.json',
                *(OUT / 'frames' / f'run48_{i}.png' for i in range(48)),
                *(OUT / n for n in ('run_compare.gif', 'run_compare_slow4.gif',
                                    'head_compare.gif', 'contact.png', 'seam_check.png'))]
    if args.check:
        missing = [p.name for p in required if not p.exists()]
        assert not missing, f'Missing outputs: {missing}'
    data = json.loads((OUT / 'edits.json').read_text(encoding='utf-8'))
    for name, expected in data['source_sha256'].items():
        assert hashlib.sha256((HERE / 'fix21/frames' / name).read_bytes()).hexdigest() == expected, name
    old = load_frames(HERE / 'fix21/frames')
    arrays = [np.asarray(im) for im in old]
    reference, raw, offsets, scores = registration(arrays, data)
    expected, records = compose(arrays, data, reference, offsets)
    if args.check:
        new = load_frames(OUT / 'frames')
        outputs = [np.asarray(im) for im in new]
        for i, (a, b) in enumerate(zip(outputs, expected)):
            assert np.array_equal(a, b), (i, 'Saved PNG differs from reproducible composition')
    else:
        (OUT / 'frames').mkdir(exist_ok=True)
        new = [Image.fromarray(a) for a in expected]
        outputs = expected
        for i, im in enumerate(new):
            im.save(OUT / 'frames' / f'run48_{i}.png')
    result = measurements(arrays, outputs, records, data, reference, raw, offsets, scores)
    result['previews'] = check_previews(old, new, OUT) if args.check else previews(old, new, OUT)
    if args.check:
        assert json.loads((OUT / 'verification.json').read_text(encoding='utf-8')) == result, 'Stale verification.json'
    else:
        (OUT / 'verification.json').write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        write_report(result, data)
    print(json.dumps(dict(reference=reference, checks=result['tests']), ensure_ascii=True))
    failed = [name for name, passed in result['tests'].items() if not passed]
    if failed:
        raise SystemExit('FAIL: ' + ', '.join(failed))
    print('PASS: 48 PNG frames, 3 GIF previews, contact/seam sheets and all pixel checks')


if __name__ == '__main__':
    main()
