"""Build the v11 weapon preview offline; retain failed poses for review only.

Run with the repository's output/tools/sprite-gen/.venv/Scripts/python.exe.
Exit 1 after writing review artifacts if any mandatory geometric check fails.
"""
import hashlib
import json
import sys
from collections import deque
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
sys.path.insert(0, str(HERE))

import numpy as np
from PIL import Image, ImageDraw
import tone_correct as t
from compose_move import component_count

IDS = ['j1', 'L1', 'L2', 'L3', 'L4', 'L5', 'D1', 'D2', 'D3', 'D4', 'D5', 'j6']
OFFSET = (-21, -8)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def label8(mask):
    """scipy.ndimage.label(mask, ones((3,3))) semantics, without SciPy.

    Row-major seeds preserve its label ordering and first-largest tie behavior.
    """
    labels = np.zeros(mask.shape, dtype=np.int32)
    count = 0
    height, width = mask.shape
    for y, x in zip(*np.nonzero(mask)):
        if labels[y, x]:
            continue
        count += 1
        pending = deque([(int(y), int(x))])
        labels[y, x] = count
        while pending:
            cy, cx = pending.popleft()
            for yy in range(max(0, cy - 1), min(height, cy + 2)):
                for xx in range(max(0, cx - 1), min(width, cx + 2)):
                    if mask[yy, xx] and not labels[yy, xx]:
                        labels[yy, xx] = count
                        pending.append((yy, xx))
    return labels, count


def nape(img):
    """Exact head-window/palette/centroid rule from nape_reference.py."""
    a = np.asarray(img)
    op = a[..., 3] > 0
    ix = t.indices(img)
    pe = ix == 1
    ys, xs = np.nonzero(pe)
    top = np.nonzero(op)[0].min()
    k = ys < top + 40
    fx, fy = int(xs[k].max()), int(ys[k].min())
    win = np.zeros_like(op)
    win[max(top - 2, 0):fy + 22, fx - 34:fx + 2] = True
    dark = win & np.isin(ix, t.HAIR_RAMPS[6] + t.HAIR_RAMPS[7]) & (ix != 1)
    labels, count = label8(dark)
    assert count, 'No hair component in reference head window'
    sizes = [dark[labels == i].sum() for i in range(1, count + 1)]
    hair = labels == int(np.argmax(sizes)) + 1
    hy, hx = np.nonzero(hair)
    return float(hx.mean()), float(hy.mean()), int(hx.min()), int(hy.max())


def recover_body(frame, master, old_at):
    """Delete only identical master pixels, as in nape_reference.py."""
    a = np.array(frame)
    height, width = master.shape[:2]
    x, y = old_at
    sub = a[y:y + height, x:x + width]
    same = np.all(sub == master, axis=-1) & (master[..., 3] > 0)
    sub[same] = 0
    a[y:y + height, x:x + width] = sub
    return a, int(same.sum())


def measure(body_mask, master_mask, cut_mask, at, connections=False):
    height, width = master_mask.shape
    x, y = at
    assert 0 <= x <= body_mask.shape[1] - width
    assert 0 <= y <= body_mask.shape[0] - height
    covered = body_mask[y:y + height, x:x + width]
    result = dict(visible_pixels=int((master_mask & ~covered).sum()),
                  exposed_cut_end_pixels=int((cut_mask & ~covered).sum()),
                  overlap_pixels=int((master_mask & covered).sum()),
                  tool_pixels=int(master_mask.sum()))
    if connections:
        weapon = np.zeros_like(body_mask)
        weapon[y:y + height, x:x + width] = master_mask
        result['lower_half_overlap_pixels'] = int((master_mask & covered)[height // 2:].sum())
        result['attachment_checks'] = dict(
            weapon_not_clipped=int(weapon.sum()) == result['tool_pixels'],
            single_weapon_component=component_count(master_mask) == 1,
            single_visible_component=component_count(master_mask & ~covered) == 1,
            overlap_at_least_6=result['overlap_pixels'] >= 6,
            lower_overlap_at_least_6=result['lower_half_overlap_pixels'] >= 6,
            connected_to_body=component_count(weapon | body_mask) == 1,
            cut_end_hidden=result['exposed_cut_end_pixels'] == 0)
    return result


def valid(visibility, minimum):
    return (visibility['visible_pixels'] >= minimum and visibility['exposed_cut_end_pixels'] == 0
            and all(visibility.get('attachment_checks', {}).values()))


def candidate_key(row):
    dx, dy = row['adjustment_px']
    return dx * dx + dy * dy, abs(dx) + abs(dy), dx, dy


def candidates(body_mask, master_mask, cut_mask, base, limit, connections=False):
    return [dict(top_left=[base[0] + dx, base[1] + dy], adjustment_px=[dx, dy],
                 visibility=measure(body_mask, master_mask, cut_mask, (base[0] + dx, base[1] + dy), connections))
            for dx in range(-limit, limit + 1) for dy in range(-limit, limit + 1)]


def pose_sheet(images, records):
    scale, columns, padding = 3, 6, 8
    boxes, anchors = [], {}
    for row in records:
        fid = row['id']
        ax, ay = [round(v) for v in row['hair_centroid_px']]
        anchors[fid] = (ax, ay)
        left, top, right, bottom = images[fid].getbbox()
        boxes.append((left - ax, top - ay, right - ax, bottom - ay))
    extent = [min(b[0] for b in boxes) - padding, min(b[1] for b in boxes) - padding,
              max(b[2] for b in boxes) + padding, max(b[3] for b in boxes) + padding]
    width, height = extent[2] - extent[0], extent[3] - extent[1]
    label_height, gap = 28, 6
    cell_width, cell_height = width * scale + gap, height * scale + label_height + gap
    sheet = Image.new('RGB', (columns * cell_width, 2 * cell_height), (38, 42, 50))
    draw = ImageDraw.Draw(sheet)
    meta = dict(alignment='round(head-hair-centroid)', scale=scale, columns=columns, rows=2,
                resampling='nearest', cell_size_px=[cell_width, cell_height],
                canvas_size_px=list(sheet.size), source_extent_relative_to_rounded_centroid=extent,
                fractional_centroid_error_limit_px=0.5, frames=[])
    for i, row in enumerate(records):
        fid = row['id']
        ax, ay = anchors[fid]
        crop_box = (ax + extent[0], ay + extent[1], ax + extent[2], ay + extent[3])
        full_box = images[fid].getbbox()
        assert crop_box[0] <= full_box[0] and crop_box[1] <= full_box[1]
        assert crop_box[2] >= full_box[2] and crop_box[3] >= full_box[3], (fid, 'Pose cropped')
        crop = images[fid].crop(crop_box).resize((width * scale, height * scale), Image.Resampling.NEAREST)
        px, py = i % columns * cell_width, i // columns * cell_height
        sheet.paste(crop, (px, py + label_height), crop)
        failure = row['acceptance'] != 'PASSED'
        ink = (255, 139, 118) if failure else (238, 238, 238)
        label = f"{fid}  visible {row['visibility']['visible_pixels']}  d{tuple(row['local_adjustment_px'])}"
        if failure:
            label += f"  FAILED: cut {row['visibility']['exposed_cut_end_pixels']}"
        draw.text((px + 4, py + 7), label, fill=ink)
        draw.rectangle((px, py, px + cell_width - gap, py + cell_height - gap), outline=ink if failure else (69, 73, 82))
        meta['frames'].append(dict(id=fid, crop_origin_px=list(crop_box[:2]),
                                   centroid_in_cell_px=[-extent[0] * scale, -extent[1] * scale + label_height],
                                   displayed_centroid_error_px=[row['hair_centroid_px'][0] - ax,
                                                               row['hair_centroid_px'][1] - ay],
                                   complete_pose_visible=True, acceptance=row['acceptance']))
    sheet.save(OUT / 'pose-sheet.png')
    return meta


def build():
    # A diagonal must join; a disconnected equal-sized component keeps its later label.
    labels, count = label8(np.array([[1, 0, 0, 1], [0, 1, 0, 1]], dtype=bool))
    assert count == 2 and labels.tolist() == [[1, 0, 0, 2], [0, 1, 0, 2]]
    master_path = HERE / 'back_tool_pixel.png'
    master_image = Image.open(master_path).convert('RGBA')
    master = np.asarray(master_image)
    master_mask = master[..., 3] > 0
    cut_mask = np.zeros_like(master_mask)
    cut_rows = np.nonzero(master_mask.any(1))[0][-2:]
    cut_mask[cut_rows, :] = True
    cut_mask &= master_mask
    prior_path = HERE / 'fix7/back_track.json'
    prior = json.loads(prior_path.read_text(encoding='utf-8'))
    positions = prior.get('back_tool_positions') or {r['id']: r['pixel_tool']['top_left'] for r in prior['frames'] if r}
    protected = {master_path: sha(master_path.read_bytes()), prior_path: sha(prior_path.read_bytes())}
    records, images, failures = [], {}, []
    (OUT / 'frames').mkdir(parents=True, exist_ok=True)
    for fid in IDS:
        source = HERE / 'fix7/frames' / f'{fid}.png'
        protected[source] = sha(source.read_bytes())
        frame = Image.open(source).convert('RGBA')
        body, removed_count = recover_body(frame, master, positions[fid])
        body_image = Image.fromarray(body)
        body_mask = body[..., 3] > 0
        centroid = nape(body_image)[:2]
        base = [round(centroid[i] + OFFSET[i]) for i in range(2)]
        limit, minimum = (6, 60) if fid == 'j1' else (8 if fid == 'D2' else 3, 70)
        baseline = measure(body_mask, master_mask, cut_mask, base, connections=fid == 'D2')
        trials = candidates(body_mask, master_mask, cut_mask, base, limit, connections=fid == 'D2')
        eligible = sorted((r for r in trials if valid(r['visibility'], minimum)), key=candidate_key)
        selected = eligible[0] if eligible else dict(top_left=base, adjustment_px=[0, 0], visibility=baseline)
        at, adjustment, visibility = selected['top_left'], selected['adjustment_px'], selected['visibility']
        assert all(abs(v) <= limit for v in adjustment)
        if valid(baseline, minimum):
            assert at == base, (fid, 'Valid baseline moved')
        if eligible:
            assert all(candidate_key(selected) <= candidate_key(r) for r in eligible)
        layer = Image.new('RGBA', body_image.size)
        layer.alpha_composite(master_image, at)
        output = Image.alpha_composite(layer, body_image)
        output_data = np.asarray(output)
        assert np.array_equal(output_data[body_mask], body[body_mask]), (fid, 'Body pixels changed')
        expected = np.array(layer)
        expected[body_mask] = body[body_mask]
        assert np.array_equal(output_data, expected), (fid, 'Unexpected composite pixels')
        output_path = OUT / 'frames' / f'{fid}.png'
        if fid == 'D2' or not output_path.exists():
            output.save(output_path)
        assert np.array_equal(np.asarray(Image.open(output_path).convert('RGBA')), output_data)
        relative = [at[i] - centroid[i] for i in range(2)]
        tests = dict(body_pixels_unchanged=True, master_pixels_unmodified=True, no_rotation_or_scaling=True,
                     within_allowed_adjustment=True, baseline_kept_if_valid=True,
                     nearest_valid_candidate=bool(eligible), visible_minimum=visibility['visible_pixels'] >= minimum,
                     cut_end_hidden=visibility['exposed_cut_end_pixels'] == 0, saved_rgba_roundtrip=True)
        tests.update(visibility.get('attachment_checks', {}))
        row = dict(id=fid, source=f'fix7/frames/{fid}.png', source_png_sha256=protected[source],
                   body_recovery='remove matching RGBA master pixels at previous position',
                   old_weapon_top_left=positions[fid], removed_matching_pixels=removed_count,
                   body_pixel_sha256=sha(body.tobytes()), hair_centroid_px=list(centroid),
                   fixed_offset_px=list(OFFSET), initial_top_left=base, baseline_visibility=baseline,
                   local_adjustment_px=adjustment, allowed_adjustment_px=limit, minimum_visible_pixels=minimum,
                   relative_offset_px=relative, nominal_offset_error_px=[relative[i] - OFFSET[i] for i in range(2)],
                   placement_rule='fixed_hair_centroid_offset' if at == base else 'nearest_valid_local_exception',
                   pixel_tool=dict(top_left=at, angle_degrees=0, scale=1, layer='behind'),
                   visibility=visibility, output_rgba_sha256=sha(output.tobytes()), tests=tests,
                   acceptance='PASSED' if valid(visibility, minimum) else 'FAILED',
                   valid_candidates_within_bounds=len(eligible))
        if not eligible:
            row['placement_rule'] = 'unresolved_fixed_baseline_for_review_only'
            row['candidate_evidence'] = sorted(trials, key=lambda r: (r['visibility']['exposed_cut_end_pixels'], candidate_key(r)))
            # Diagnostic only: never use these candidates to place a preview weapon.
            outer = candidates(body_mask, master_mask, cut_mask, base, 12, connections=fid == 'D2')
            outside = sorted((r for r in outer if valid(r['visibility'], minimum)), key=candidate_key)
            row['outside_bound_diagnostic_only'] = dict(search_radius_px=12, applied=False,
                                                       nearest_valid=outside[0] if outside else None)
            failures.append(dict(id=fid, check='cut_end_hidden', expected=0,
                                 actual=visibility['exposed_cut_end_pixels'],
                                 allowed_candidates=len(trials), valid_candidates=0))
        records.append(row)
        images[fid] = output
        print(f"{fid}: base={base} actual={at} delta={adjustment} visible={visibility['visible_pixels']} cut={visibility['exposed_cut_end_pixels']} {row['acceptance']}")
    spread = np.ptp([r['relative_offset_px'] for r in records if r['id'] != 'j1'], axis=0).tolist()
    regular_spread = np.ptp([r['relative_offset_px'] for r in records if r['id'] not in ('j1', 'D2')], axis=0).tolist()
    assert max(regular_spread) <= 3, ('Regular relative-offset spread exceeded', regular_spread)
    for path, expected_hash in protected.items():
        assert sha(path.read_bytes()) == expected_hash, (str(path), 'Input changed')
    track = dict(version='move-jump-v11', acceptance='FAILED' if failures else 'PASSED',
                 review_only=True, source_px_per_art_px=prior['source_px_per_art_px'],
                 pixel_size=prior['pixel_size'], pixel_pivot=prior['pixel_pivot'],
                 master=dict(path='../back_tool_pixel.png', sha256=protected[master_path],
                             opaque_pixels=int(master_mask.sum()), cut_rows=cut_rows.tolist(),
                             cut_pixels_xy=[[int(x), int(y)] for y, x in np.argwhere(cut_mask)],
                             angle_degrees=0, scale=1),
                 hair_anchor_algorithm='nape_reference.py exact window, palette mask, largest 8-connected component',
                 connected_component_backend='stdlib deque; row-major scipy label-equivalent ordering',
                 rounding='Python round, same as nape_reference.py',
                 selection_order=['squared_distance_from_rounded_baseline', 'manhattan_distance', 'dx', 'dy'],
                 fixed_offset_px=list(OFFSET), non_j1_relative_offset_spread_px=spread,
                 regular_relative_offset_spread_px=regular_spread,
                 relative_offset_spread_excluded_frames=['j1', 'D2'],
                 mandatory_failures=failures, frames=records,
                 back_tool_positions={r['id']: r['pixel_tool']['top_left'] for r in records},
                 pose_sheet=pose_sheet(images, records),
                 tests=dict(connectivity_diagonal_and_label_order=True, input_hashes_unchanged=True,
                            all_body_pixels_unchanged=True, all_positions_within_bounds=True,
                            regular_relative_offset_spread_within_3px=True,
                            all_mandatory_geometry_passed=not failures))
    (OUT / 'back_track.json').write_text(json.dumps(track, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    assert not failures, f'Review artifacts saved; mandatory geometry FAILED: {failures}'


if __name__ == '__main__':
    build()
