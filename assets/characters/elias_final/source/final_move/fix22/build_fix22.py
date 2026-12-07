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
    stage_a = '## Stage A results\n' + previous.split('## Stage A results\n', 1)[1].split('\n## ', 1)[0]
    failed = [name for name, passed in result['tests'].items() if not passed]
    rows = result['frames']
    lines = ['# fix22: offline fixed-head run preview', '',
             'Date: 2026-11-22. Based on root `CODEX_TASK_run-head-fix2-2026-11-22.md` and its two inherited task files.', '',
             '**Filled 4 transparent pixels as required for integration. Other accepted strict failures are recorded without relaxing checks.**' if failed else '**Offline preview and all per-pixel checks passed.**', '',
             stage_a.rstrip(), '', '## Stage B results', '',
             'Paths below are relative to `assets/characters/elias_final/source/final_move/fix22/`.', '',
             f"- Reference head: `run48_{result['reference_frame']}`. Compare 48×48 pairs using integer translations within ±3 px and count differing RGBA pixels. The lowest total score selects the medoid. All scores are in `verification.json`.",
             '- The semantic head outline was checked against original pixels and the overview and saved explicitly in `edits.json`. It excludes the tool, scarf and fist. Assignment of the jaw shadow is a manual boundary decision.',
             '- Horizontal translation uses the median registration dx. Vertical translation removes isolated single-frame spikes synchronously, including the 47→0 loop. Original and final per-frame offsets are in the following table and `verification.json`.',
             f"- Original box `{result['previous_box']}`. Remove offsets from the 48 old head silhouettes and the non-foreground upper tool inside the original box, take their union and expand by 1 px on each side to obtain half-open union box `{result['box']}`. Canvas 228×135 and pivot `[114,133]` remain unchanged.",
             '- Foreground samples scarf and glove/sleeve color classes below each frame\'s box, then expands upward through four-connected pixels of the same class. Per-frame include/exclude lists in `edits.json` correct mistaken classifications of shared colors. Foreground always retains the frame\'s original RGBA.',
             '- Clear non-foreground pixels in the box, paste the reference block and restore the current foreground. All RGBA outside the box is unchanged, protecting legs, knee pads, feet and the lower tool.',
             '- For pixels inside the box that are transparent in output but opaque in fix21, run 2a first (take reference color if the original reference is opaque), then 2b (take original fix21 color if adjacent to foreground or the new block). Add filled pixels to the new block and repeat until stable. Filled pixels remain non-foreground without reclassification to pass checks.',
             f"- 2a filled {sum(len(r['seam_reference_pixels']) for r in rows)} points and 2b filled {sum(len(r['seam_original_pixels']) for r in rows)}. Per-frame repair sources and iteration counts are in `verification.json`.",
             '- All manually adjusted classification frame numbers:' + ', '.join(str(i) for i in range(48) if any(data['frames'][str(i)].get(c, {}).get(k) for c in ('scarf', 'arm') for k in ('include', 'exclude'))) + '. No generative drawing.', '',
             '## Acceptance results', '', '| Check | Result |', '|---|---|']
    labels = {
        '48_frames_228x135': '48 frames, 228×135',
        'non_front_identical': 'Actual non-foreground inside the box matches across frames after offset removal (including transparent RGBA and filled pixels)',
        'front_original_rgba': 'Foreground retains original per-frame RGBA',
        'outside_box_original_rgba': 'Outside the box, RGBA matches fix21 pixel for pixel',
        'no_original_head_outside_box': '0 original head pixels outside the union box',
        'no_original_head_outside_new_head': 'No original head RGBA remnants outside the fixed reference head',
        'no_new_enclosed_transparency_8': 'No newly enclosed transparent pixels (eight-connected)',
        'no_new_enclosed_transparency_4': 'No newly enclosed transparent pixels (separate four-connected test)',
        'no_head_scarf_gap': 'No transparent pixel four-connected to both the head block and foreground (scarf or arm)',
        'head_top_range_26_28': 'Measured head top within y26–28',
        'cyclic_top_step_at_most_1': 'Neighboring head tops in the loop differ by ≤1 px',
        'head_centroid_spread_at_most_0_5': 'Visible head x-centroid span ≤0.5 px',
        'top16_centroid_spread_at_most_0_5': 'Independent top 16 rows x-centroid span ≤0.5 px',
        'tool_seam_step_at_most_1': 'Maximum tool seam step ≤1 px',
        'no_unmatched_exposed_tool_edge': 'No one-sided tool break unexplained by occlusion',
    }
    lines += [f"| {labels.get(name, name)} | {'Passed' if passed else 'Failed'} |" for name, passed in result['tests'].items()]
    lines += ['', f"Actual head top range {min(r['head_top_y'] for r in rows)}–{max(r['head_top_y'] for r in rows)}; visible head x-centroid span {np.ptp([r['head_centroid_x'] for r in rows]):.6f} px; top 16 rows span {np.ptp([r['top16_centroid_x'] for r in rows]):.6f} px.", '',
              'Holes are compared as coordinate sets so totals cannot cancel differences. Existing lower holes in fix21 are preserved. Four- and eight-connected results are both recorded. The gap check uses the specified four-neighbor definition, including seams outside the box and pre-existing gaps.', '',
              'Tool step measurements compare exposed endpoints in adjacent rows at the bottom and adjacent columns at the left of the box. Scarf-covered endpoints are marked occluded so body width is not mistaken for tool width. Endpoint coordinates and the status of each side are in `verification.json`.', '',
              '| Frame | Original dx,dy | Final dx,dy | Foreground (scarf/arm) | Head top y | Max tool step | New holes 8/4 | Gaps |',
              '|---|---|---|---:|---:|---:|---:|---:|']
    for r in rows:
        seam = 'Break, cannot measure' if r['tool_seam_step'] is None else str(r['tool_seam_step'])
        lines.append(f"| {r['frame']} | {r['raw_offset']} | {r['offset']} | {r['front_pixels']} ({r['scarf_pixels']}/{r['arm_pixels']}) | {r['head_top_y']} | {seam} | {len(r['new_holes8'])}/{len(r['new_holes4'])} | {len(r['gaps'])} |")
    lines += ['', '## Conflicts and failed checks this pass', '',
              f"There are {sum(len(r['original_head_outside_box']) for r in rows)} old head pixels outside the union box. Outside the fixed reference head, {sum(len(r['original_head_remaining_outside_new']) for r in rows)} pixels still match original head RGBA,"
              f"including {sum(len(r['original_head_restored_by_seam']) for r in rows)} confirmed old head pixels copied back by 2b. Source tracing prevents reference scarf pixels coincidentally matching old head colors from being counted as copied old head.",
              'For each coordinate after offset removal, compare actual RGBA across frames against the first non-foreground output at that coordinate. Seam repairs are included.', '',
              '**Conflict 1: 2b must restore old hair tips four-connected to the new head, while the corresponding reference points are transparent.**', '',
              '| Frame | Output coordinate | Reference coordinate | fix21 RGBA | Reference RGBA | fix22 RGBA |',
              '|---|---|---|---|---|---|']
    for e in result['conflict_examples']:
        lines.append(f"| {e['frame']} | {e['xy']} | {e['reference_xy']} | {e['original_rgba']} | {e['reference_rgba']} | {e['output_rgba']} |")
    lines += ['', 'These points are outside the foreground and directly adjacent to the original reference head block, independently of multistep propagation. 2b cannot be arbitrarily prevented from restoring them, and they cannot be excluded from the consistency check.',
              'Frames with non-foreground differences across frames:' + ', '.join(str(r['frame']) for r in rows if r['non_front_mismatch']) + '.',
              'Frames where 2b restored old head pixels:' + ', '.join(str(r['frame']) for r in rows if r['original_head_restored_by_seam']) + '.', '',
              '**Original conflict 2: these transparent fix21 pixels previously could not be filled. The integration task now explicitly authorizes only these 4 repairs. Results follow.**']
    for r in rows:
        if r['new_holes4']:
            lines.append(f"- Frame {r['frame']}: {r['new_holes4']}.")
    lines += ['', f"New eight-connected holes: {sum(len(r['new_holes8']) for r in rows)}. New four-connected holes: {sum(len(r['new_holes4']) for r in rows)}. Checking only eight neighbors is insufficient.", '',
              f"**Conflict 3: {sum(len(r['gaps']) for r in rows)} strict four-connected gap pixels remain across {sum(bool(r['gaps']) for r in rows)} frames.**",
              'Frame numbers:' + ', '.join(str(r['frame']) for r in rows if r['gaps']) + '.',
              'For example, reference frame 31 pixel `(129,47)` was originally transparent but is four-connected to both head and scarf. Requiring zero such gaps conflicts with filling only points originally opaque in fix21.',
              'The actual head centroid includes old head pixels restored by 2b. Both its span and the retained independent top 16-row centroid span exceed 0.5 px, as reported above. The measurements include restored hair tips outside the reference head mask and retain all existing checks.', '',
              '## Specified tool frames', '',
              '| Frame | Union box bottom (half-open) | Final box bottom | Treatment | Maximum step |',
              '|---|---:|---:|---|---:|']
    for r in rows:
        e = r['tool_extension']
        if e['requested']:
            action = {'no_exposed_break_after_union_and_fill': 'No break; no extension needed',
                      'extended_behind_scarf': 'Extended to the scarf occlusion',
                      'unresolved_exposed_break': 'Break remains; rules retained'}[e['reason']]
            lines.append(f"| {r['frame']} | {e['from_bottom']} | {e['to_bottom']} | {action} | {r['tool_seam_step']} |")
    lines += ['', f"New manual pixels this pass: {sum(len(f.get('pixel_fills', [])) for f in data['frames'].values())}. Existing classification table in `edits.json` is unchanged.", '',
              '## Seam repairs and remnants per frame', '',
              '| Frame | 2a/2b repairs | Iterations | Non-foreground differences | Old head outside box | Original head RGBA outside fixed head | 2b old head subset |',
              '|---|---:|---:|---:|---:|---:|---:|']
    for r in rows:
        lines.append(f"| {r['frame']} | {len(r['seam_reference_pixels'])}/{len(r['seam_original_pixels'])} | {r['seam_iterations']} | {r['non_front_mismatch']} | {len(r['original_head_outside_box'])} | {len(r['original_head_remaining_outside_new'])} | {len(r['original_head_restored_by_seam'])} |")
    interrupted = [r['frame'] for r in rows if r['tool_seam_step'] is None]
    if interrupted:
        lines += ['- Tool seam exception frames:' + ', '.join(map(str, interrupted)) + '. One side of the box bottom contains the tool while the other is transparent and unoccluded by the current scarf. There are no corresponding contour endpoints to pair. This is a break and cannot pass as a 0 px step.']
    leftovers = [r['frame'] for r in rows if r['original_head_outside_box']]
    if leftovers:
        lines += ['- Additional scope check: frames with original hair-tip/head-top pixels outside the nominal box: ' + ', '.join(map(str, leftovers)) + '; the required original RGBA outside the box preserves these pixels. Matching within the box does not establish an identical whole-head outline. See coordinates in `original_head_outside_box`.']
    if failed:
        lines += ['', 'Failed items:' + ', '.join(labels.get(name, name) for name in failed) + '.',
                  'All affected frame numbers, pixel coordinates and seam endpoints are retained in `verification.json`. `--check` returns nonzero for these failures. Preview generation alone does not establish acceptance.']
    else:
        lines += ['', 'All listed checks passed.']
    lines += ['', '## Previews and reproduction', '',
              '- `frames/`: 48 complete RGBA PNGs.',
              '- `run_compare.gif`: fix21 left, fix22 right, nearest neighbor ×4, ticks 1, 3…47 sampled, 24 frames alternating 30/40 ms, 840 ms total without extra hold on the final frame.',
              '- `run_compare_slow4.gif`: same images, duration ×4, 3360 ms total.',
              '- `head_compare.gif`: 48-frame head comparison, nearest neighbor ×6, 100 ms/frame, 4800 ms total.',
              '- `contact.png`: 48 full canvases, nearest neighbor ×3, numbered on gray.',
              '- `seam_check.png`: x98–146, y20–64 inclusive, nearest neighbor ×8 on #FF00FF magenta. Each of 48 frames has fix21 above and fix22 below, both numbered. 4 columns × 12 rows, 1568×9120.',
              '- Historical visual review (before repairs): inspecting all 48 frames row by row found enclosed transparent pixels on frames 4/7/11/40. Integration authorized only these 4 repairs. The lead accepted the remaining preview behavior. See this pass\'s QA report for post-repair review.',
              '- Reused fix21\'s loading function and fix16\'s lossless palette encoding. The original fix16 function adds a fixed 500 ms pause, so this script retains its encoder but sets the task timing explicitly.',
              '- Decoded each GIF frame to check dimensions, RGB, timing and looping. contact and seam_check were checked pixel by pixel.', '',
              'Run from the repository root:', '', '```powershell',
              '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix22/build_fix22.py',
              '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix22/build_fix22.py --check', '```', '',
              '`--check` is read-only and recalculates the reference, registration, occlusion and full PNG/GIF acceptance checks. Input SHA-256 hashes are fixed in `edits.json`. Old verification results are not used as evidence of passing.', '',
              'This script generates offline previews only. The Stage A table retains the preceding stage\'s results. Camera implementation is unchanged. For this pass\'s rerun tests and game integration see `production/qa/elias-move-2026-11-22.md`.', '',
              '## 2026-11-22 four-pixel repair before integration', '',
              'Under `CODEX_TASK_run-head-integration-2026-11-22.md` apply only `pixel_fills` in `edits.json`. Classification, offsets, timing and all other frame pixels remain unchanged.', '',
              '| Frame | Repair point | Reference-31 coordinate | Four-neighbor head sample | RGBA |',
              '|---|---|---|---|---|']
    for i, entry in data['frames'].items():
        for fill in entry.get('pixel_fills', []):
            lines.append(f"| {i} | {fill['xy']} | {fill['reference_xy']} | {fill['donor_xy']} | {fill['rgba']} |")
    lines += ['', 'After offset removal all four points correspond to transparent `[129,47]` in reference 31. Following the rule, they use the opaque outline color `[24,22,21,255]` from the right four-connected head neighbor. Generation asserts that the sample belongs to the head outside the foreground.',
              'Both four- and eight-connected checks must show no new enclosed transparent pixels relative to fix21. Non-foreground differences and old head remnants from restoring seam pixels, the roughly 0.509 px centroid span and strict gap counts are failures the lead accepted after previewing them. Original assertions still return nonzero. No further changes to these issues.', '']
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
