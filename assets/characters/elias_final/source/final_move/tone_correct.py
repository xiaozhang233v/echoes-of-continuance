"""Offline material tone mapping at the final 120-px palette stage.

Masks are color/spatial samples, not hand-painted semantic segmentation. They
are frozen before correction so the measurement cannot improve by relabeling.
The same rules apply to every pose; native weapon pixels are attached later.
"""
import json
import hashlib
import sys
from functools import lru_cache
from itertools import combinations_with_replacement
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
GAME = ROOT / 'game/assets/characters/elias'
PALETTE = np.array(Image.open(HERE.parent / 'final_air/pal_v6.png').getpalette(), dtype=np.uint8).reshape(-1, 3)
LUMA = np.array([.299, .587, .114])
OUTLINE = (24, 22, 21)
CYAN = (120, 236, 255)
NAMES = {1: '深色衣裤', 2: '皮带和绑腿棕色', 3: '靴子', 4: '围巾浅布', 5: '皮肤'}
NEUTRAL = [7, 12, 14, 17, 19, 20, 21, 22, 25, 27]
BROWN = [5, 6, 8, 9, 10, 11, 13, 15, 16, 18, 23, 24, 26, 28]
RAMPS = {1: NEUTRAL, 2: BROWN, 3: NEUTRAL + BROWN, 4: [0, 2, 3, 4, 5, 6], 5: [1, 2, 4, 5, 8, 9]}
HAIR = {6: '暖棕头发', 7: '中性灰发缕'}
HAIR_RAMPS = {6: BROWN, 7: [3] + NEUTRAL}


@lru_cache(maxsize=1)
def body_ids():
    return {hashlib.sha256(Image.open(p).convert('RGBA').tobytes()).hexdigest(): p.stem
            for p in (HERE / 'tone-before/body').glob('*.png')}


@lru_cache(maxsize=1)
def reference_boxes():
    """Use the existing calibrated head locations in committed atlas cells."""
    manifest = json.loads((GAME / 'manifest.json').read_text(encoding='utf-8'))
    result = {}
    combo = HERE.parent / 'final_combo'
    tracks = {kind: json.loads(path.read_text(encoding='utf-8')) for kind, path in
              [('combo', combo / 'tool_track.json'), ('deflect', combo / 'deflect/compose-report.json')]}
    metadata = {kind: json.loads((HERE.parent / 'out_final_bh120/frames' / f'{kind}_meta.json').read_text(encoding='utf-8'))
                for kind in tracks}
    cyan_origin = None
    for clip in ('idle', 'attack_1', 'attack_2', 'attack_3', 'deflect'):
        record = manifest['clips'][clip]
        w, h = record['frame_size']
        sheet = Image.open(GAME / record['sheet']).convert('RGBA')
        for i, frame in enumerate(record['frames']):
            im = sheet.crop((i * w, 0, (i + 1) * w, h))
            if clip == 'idle':
                yy, xx = np.nonzero(indices(im) == 30)
                upper = yy <= yy.min() + 7
                point = np.array([xx[upper].min(), yy[upper].min()])
                if cyan_origin is None:
                    cyan_origin = point
                dx, dy = point - cyan_origin
                box = np.array([108 + dx, 13 + dy, 129 + dx, 33 + dy])
            else:
                kind, fid = frame['drawing'].split('_', 1)
                track = tracks[kind]
                row = next(r for r in track['frames'] if r['id'] == fid)
                calibration = row['body_calibration']
                match = calibration.get('head_after')
                if match:
                    x, y, width, height = match['box']
                    box = np.array([x, y, x + width, y + height], dtype=float)
                else:
                    # Existing occluded a2 annotation in normalize_combo.py.
                    assert fid == 'a2'
                    box = (np.array([505, 163, 581, 244]) * (2172 / 2048) -
                           np.tile(row['body_crop_origin'], 2)) * calibration['factor']
                offset = np.array(row['body_offset_px']) + [0, (row.get('head_adjustment') or {}).get('dy_px', 0)]
                box += np.tile(offset, 2)
                meta = metadata[kind][frame['drawing']]
                density = track['source_px_per_art_px']
                pad = int(np.ceil(2 * density))
                height = meta['source_size'][1] + pad
                sample_top = height - int(height / density) * density
                origin = np.array(im.getbbox()[:2]) - np.array(meta['crop'][:2]) + 1
                box = (box + np.tile([0, pad - sample_top], 2)) / density + np.tile(origin, 2)
            result[hashlib.sha256(im.tobytes()).hexdigest()] = tuple(int(v) + (-2 if j < 2 else 3)
                                                                  for j, v in enumerate(box))
    return result


def head_box(image, fid=None, exclude=None):
    fid = fid or body_ids().get(hashlib.sha256(image.tobytes()).hexdigest())
    if fid is not None:
        track = json.loads((HERE / 'back_track.json').read_text(encoding='utf-8'))
        row = next(r for r in track['frames'] if r['id'] == fid)
        calibration = json.loads((HERE / 'move_scale.json').read_text(encoding='utf-8'))['frames'][fid]
        x, y, w, h = calibration['head_after']['box']
        factor = calibration['factor']
        # Reproduce the existing grounded placement even during compose_move,
        # which writes its track before adding derived per-frame metadata.
        normalized = Image.open(HERE / 'normalized' / f'{fid}.png').convert('RGBA')
        sole = int(np.nonzero(np.asarray(normalized)[..., 3] > 127)[0].max())
        density = track['source_px_per_art_px']
        offset = [round(100 * density - row['hip'][0] * factor), round(158 * density) - 1 - sole]
        config = json.loads((HERE / 'head_path.json').read_text(encoding='utf-8'))
        change = next((r for r in config['frames'] if r['id'] == fid), None)
        dy = round(np.clip(change['target_center_y_art_px'] - (y + h / 2 + offset[1]) / density,
                           -config['max_dy_art_px'], config['max_dy_art_px']) * density) if change else 0
        # combo_point's y registration, with the body sole fixed at row 157.
        pad = int(np.ceil(2 * density))
        height = track['output_size_px'][1] + pad
        sample_top = height - int(height / density) * density
        crop_bottom = int(np.floor((round(158 * density) - 1 + pad - sample_top) / density)) + 3
        shift_y = (pad - sample_top) / density + 159 - crop_bottom
        box = ((x + offset[0]) / density, (y + offset[1] + dy) / density + shift_y,
               (x + w + offset[0]) / density, (y + h + offset[1] + dy) / density + shift_y)
    else:
        known = reference_boxes().get(hashlib.sha256(image.tobytes()).hexdigest())
        if known:
            return known
        ix = indices(image)
        valid = ix >= 0
        if exclude is not None:
            valid &= ~exclude
        top = np.nonzero(valid)[0].min()
        yy, xx = np.nonzero((ix == 1) & valid & (np.indices(ix.shape)[0] < top + 30))
        assert len(xx), 'No face in reference head region'
        box = (float(np.median(xx)) - 18, top, float(np.median(xx)) + 8, top + 23)
    return tuple(int(v) + (-2 if i < 2 else 3) for i, v in enumerate(box))


def hair_labels(image, exclude=None, fid=None, box=None):
    """One crown-connected rule for every pose, frozen on pre-correction pixels."""
    ix = indices(image)
    left, top, right, bottom = box or head_box(image, fid, exclude)
    yy, xx = np.indices(ix.shape)
    region = (xx >= left) & (xx < right) & (yy >= top) & (yy < bottom)
    if exclude is not None:
        region &= ~exclude
    peach = (ix == 1) & region
    if not peach.any():
        return np.zeros(ix.shape, dtype=np.uint8)
    face_top = int(np.nonzero(peach)[0].min())
    # The rightmost peach run is the forehead (the left run can be an ear).
    forehead = np.nonzero(peach[face_top])[0]
    splits = np.flatnonzero(np.diff(forehead) > 1)
    face_left = int(forehead[splits[-1] + 1] if len(splits) else forehead[0])
    skin = grow(peach, 2) & np.isin(ix, RAMPS[5])
    face = (yy >= face_top) & (xx >= face_left)
    # Shared light colors only enter above the forehead, never the scarf below.
    light_cloth = np.isin(ix, [3, 5, 6]) & (yy >= face_top)
    # Follow the scarf's sloping edge behind the face, not an entire row:
    # a horizontal cutoff would omit the lowest nape pixels in tilted poses.
    light = region & np.isin(ix, [0, 2, 3, 4, 5, 6]) & (xx < face_left)
    broad = light[:, :-3] & light[:, 1:-2] & light[:, 2:-1] & light[:, 3:]
    scarf_edge = -1
    for row in range(face_top + 5, min(bottom, ix.shape[0])):
        ends = np.nonzero(broad[row])[0] + 3
        if len(ends):
            scarf_edge = max(scarf_edge, int(ends.max()))
        region[row, :scarf_edge + 1] = False
    allowed = region & np.isin(ix, HAIR_RAMPS[6] + HAIR_RAMPS[7]) & ~skin & ~face & ~light_cloth
    labels = np.zeros(ix.shape, dtype=np.uint8)
    if not allowed.any():
        return labels
    crown = np.nonzero(allowed)[0].min()
    reached = allowed & (yy <= crown + 2)
    while True:
        p = np.pad(reached, 1)
        expanded = np.logical_or.reduce([p[dy:dy + ix.shape[0], dx:dx + ix.shape[1]]
                                        for dy in range(3) for dx in range(3)]) & allowed
        if np.array_equal(expanded, reached):
            break
        reached = expanded
    for key, ramp in HAIR_RAMPS.items():
        labels[reached & np.isin(ix, ramp)] = key
    return labels


def indices(image):
    a = np.asarray(image.convert('RGBA'))
    result = np.full(a.shape[:2], -1, dtype=np.int16)
    for i, color in enumerate(PALETTE):
        result[np.all(a[..., :3] == color, axis=-1)] = i
    result[np.all(a[..., :3] == OUTLINE, axis=-1)] = 29
    result[np.all(a[..., :3] == CYAN, axis=-1)] = 30
    result[a[..., 3] == 0] = -1
    assert np.all(result[a[..., 3] > 0] >= 0), 'Color outside existing palette'
    return result


def grow(mask, iterations=1):
    for _ in range(iterations):
        p = np.pad(mask, 1)
        mask = np.logical_or.reduce([p[1:-1, 1:-1], p[:-2, 1:-1],
                                     p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]])
    return mask


def materials(image, exclude=None, fid=None):
    """Shared color groups, excluding hair, outline, cyan and weapon support.

    Boots: lowest 16 px of the body (foot/sole sample, not all raised boots).
    Scarf: light warm colors in the upper half; same-color shoulder cloth can
    enter this sample. Brown excludes peach neighborhoods and the hair band.
    These deliberately conservative proxies are also shown in the mask sheet.
    """
    ix = indices(image)
    valid = (ix >= 0) & (ix < 29)
    if exclude is not None:
        valid &= ~exclude
    y, _ = np.indices(ix.shape)
    ys = np.nonzero(valid)[0]
    top, bottom = int(ys.min()), int(ys.max()) + 1
    peach = (ix == 1) & valid
    face_top = int(np.nonzero(peach)[0].min()) if peach.any() else top + 8
    below_hair = y >= face_top + 7
    labels = np.zeros(ix.shape, dtype=np.uint8)
    labels[valid & below_hair & np.isin(ix, NEUTRAL)] = 1
    labels[valid & below_hair & np.isin(ix, BROWN)] = 2
    boots = valid & (y >= bottom - 16) & np.isin(ix, NEUTRAL + BROWN)
    labels[boots] = 3
    skin = valid & grow(peach, 2) & np.isin(ix, RAMPS[5])
    scarf = valid & (y >= face_top + 5) & (y < top + (bottom - top) * .5)
    scarf &= np.isin(ix, RAMPS[4]) & ~skin
    labels[scarf] = 4
    labels[skin] = 5
    hair = hair_labels(image, exclude, fid)
    labels[hair > 0] = hair[hair > 0]
    return labels


def stats(image, labels, names=NAMES):
    ix = indices(image)
    lum = np.asarray(image)[..., :3] @ LUMA
    result = {}
    for key, name in names.items():
        mask = labels == key
        assert mask.any(), (name, 'empty material sample')
        p10, median, p90 = np.percentile(lum[mask], [10, 50, 90])
        ids, counts = np.unique(ix[mask], return_counts=True)
        result[name] = dict(n=int(mask.sum()), p10=float(p10), median=float(median), p90=float(p90),
                            palette={str(i): int(n) for i, n in zip(ids, counts)},
                            mean=float(lum[mask].mean()), std=float(lum[mask].std()),
                            blue_red=float((np.asarray(image)[..., 2].astype(float) -
                                            np.asarray(image)[..., 0])[mask].mean()))
    return result


def exact_histogram(image, mask, target_colors):
    """Rank original pixels by luma, valid 3x3 mean, y, x; sample idle ranks."""
    ix = indices(image)
    valid = (ix >= 0) & (ix < 29)
    lum = PALETTE[np.where(valid, ix, 0)] @ LUMA
    height, width = ix.shape
    values = np.pad(np.where(valid, lum, 0.), 1)
    counts = np.pad(valid.astype(int), 1)
    total = sum(values[dy:dy + height, dx:dx + width] for dy in range(3) for dx in range(3))
    count = sum(counts[dy:dy + height, dx:dx + width] for dy in range(3) for dx in range(3))
    neighborhood = np.divide(total, count, out=np.zeros_like(total), where=count > 0)
    yy, xx = np.nonzero(mask)
    order = np.lexsort((xx, yy, neighborhood[mask], lum[mask]))
    target_colors = target_colors[np.argsort(target_colors @ LUMA, kind='stable')]
    colors = np.empty((len(yy), 3), dtype=np.uint8)
    colors[order] = target_colors[np.arange(len(yy)) * len(target_colors) // len(yy)]
    return colors


def isolated_pixels(image):
    """Original audit metric: opaque center/four neighbors, all luma gaps >30."""
    a = np.asarray(image)
    lum = a[..., :3] @ LUMA
    selected = a[1:-1, 1:-1, 3] > 0
    for region in ((slice(None, -2), slice(1, -1)), (slice(2, None), slice(1, -1)),
                   (slice(1, -1), slice(None, -2)), (slice(1, -1), slice(2, None))):
        selected &= (a[region][..., 3] > 0) & (np.abs(lum[region] - lum[1:-1, 1:-1]) > 30)
    return int(selected.sum())


def polish_metrics(image, labels):
    measured = stats(image, labels, {1: NAMES[1], 4: NAMES[4]})
    return dict(dark={k: measured[NAMES[1]][k] for k in ('mean', 'std', 'blue_red')},
                scarf={k: measured[NAMES[4]][k] for k in ('mean', 'std', 'blue_red')},
                isolated=isolated_pixels(image))


def polish_baseline(prior, path, labels):
    """Freeze the actual v2 output once; reruns retain this task-start baseline."""
    if 'v3_baseline' in prior:
        return prior['v3_baseline']
    image = Image.open(path).convert('RGBA')
    rgba_sha = hashlib.sha256(image.tobytes()).hexdigest()
    if 'output_sha256' in prior:
        assert hashlib.sha256(path.read_bytes()).hexdigest() == prior['output_sha256'], 'Attack baseline changed'
    else:
        assert rgba_sha == prior['rgba_sha256'], 'Move baseline changed'
    return dict(metrics=polish_metrics(image, labels), distribution_errors=prior['distribution_errors'],
                rgba_sha256=rgba_sha,
                non_dark_sha256=hashlib.sha256(np.asarray(image)[labels != 1].tobytes()).hexdigest())


def dark_cap_failures(fid, image, labels, baseline):
    assert hashlib.sha256(np.asarray(image)[labels != 1].tobytes()).hexdigest() == baseline['non_dark_sha256'], (fid, 'Pixels outside dark clothing changed')
    measured = polish_metrics(image, labels)
    failures = []
    if measured['dark']['std'] > 16.5 + 1e-9:
        failures.append((fid, NAMES[1], 'std', measured['dark']['std']))
    if measured['isolated'] > baseline['metrics']['isolated']:
        failures.append((fid, 'isolated', 'increase', measured['isolated'] - baseline['metrics']['isolated']))
    return failures


def distribution_errors(after, target):
    result = {}
    for key in (1, 4):
        name = NAMES[key]
        source, goal = after[name], target[name]
        colors = source['palette'].keys() | goal['palette'].keys()
        result[name] = dict(palette_max=max(abs(source['palette'].get(c, 0) / source['n'] -
                                                goal['palette'].get(c, 0) / goal['n']) for c in colors),
                            blue_red=source['blue_red'] - goal['blue_red'])
    return result


def face_mask(image, labels, fid=None, exclude=None):
    """Existing skin/face classification plus unclassified facial features.

    A rectangular face fill would also freeze scarf folds in tilted poses.
    Skin outside this head ROI is independently protected by correct().
    """
    ix = indices(image)
    left, top, right, bottom = head_box(image, fid, exclude)
    yy, xx = np.indices(ix.shape)
    region = (xx >= left) & (xx < right) & (yy >= top) & (yy < bottom)
    face = region & np.isin(labels, [0, 5])
    peach = region & (ix == 1)
    # Move bodies have calibrated, unobstructed face ROIs. Attack/transition
    # windows can contain a raised hand or scarf; retain their existing guard.
    if fid is not None and peach.any():
        face_top = int(np.nonzero(peach)[0].min())
        forehead = np.nonzero(peach[face_top])[0]
        splits = np.flatnonzero(np.diff(forehead) > 1)
        face_left = int(forehead[splits[-1] + 1] if len(splits) else forehead[0])
        allowed = region & (xx >= face_left) & (yy >= face_top) & (ix >= 0) & (ix < 29) & (labels < 6)
        if exclude is not None:
            allowed &= ~exclude
        reached = peach & allowed
        while True:
            grown = grow(reached) & allowed
            if np.array_equal(grown, reached):
                break
            reached = grown
        # Reach enclosed chin shadows beyond the two-pixel peach halo; outline
        # and the forehead-facing boundary prevent spilling into the rear scarf.
        face |= reached
    if exclude is not None:
        face &= ~exclude
    return face


def cdf_mapping(source, target, ramp, required_quantiles=('p10', 'median', 'p90')):
    """Discrete monotone optimal transport using every CDF interval.

    Each source palette color is indivisible. Quantile/mean tolerances constrain
    the full-distribution fit; no pixel splitting, noise, or spatial filtering.
    """
    order = lambda items: sorted(items, key=lambda i: PALETTE[int(i)] @ LUMA)
    src = np.array([int(i) for i in order(source['palette'])])
    dst = np.array([int(i) for i in order(target['palette'])])
    ramp = np.array(order(ramp), dtype=int)
    counts = np.array([source['palette'][str(i)] for i in src])
    scdf = np.r_[0., np.cumsum(counts) / counts.sum()]
    tcdf = np.r_[0., np.cumsum([target['palette'][str(i)] for i in dst]) / target['n']]
    overlap = np.maximum(0., np.minimum(scdf[1:, None], tcdf[None, 1:]) -
                         np.maximum(scdf[:-1, None], tcdf[None, :-1]))
    values = PALETTE[ramp] @ LUMA
    cost = np.sum(overlap[:, :, None] * ((PALETTE[dst] @ LUMA)[None, :, None] - values) ** 2, axis=1)
    positions = np.cumsum(counts)
    checks = []
    for q, key in zip((.1, .5, .9), ('p10', 'median', 'p90')):
        if key not in required_quantiles:
            continue
        rank = (counts.sum() - 1) * q
        lo, hi = int(np.floor(rank)), int(np.ceil(rank))
        checks.append((np.searchsorted(positions, lo, side='right'),
                       np.searchsorted(positions, hi, side='right'), rank - lo, target[key]))

    if list(ramp) == order(HAIR_RAMPS[7]):
        # Gray samples have few distinct colors: enumerate every monotone
        # palette mapping, proving whether all four limits are attainable.
        candidates = np.array(list(combinations_with_replacement(range(len(ramp)), len(src))))
        mapped = values[candidates]
        measured = np.column_stack([mapped[:, lo] * (1 - fraction) + mapped[:, hi] * fraction
                                    for lo, hi, fraction, _ in checks] +
                                   [mapped @ counts / counts.sum()])
        errors = np.abs(measured - [target[k] for k in ('p10', 'median', 'p90', 'mean')])
        feasible = (errors <= 4 + 1e-9).all(axis=1)
        transport = cost[np.arange(len(src)), candidates].sum(axis=1)
        chosen = ramp[candidates[np.where(feasible, transport, np.inf).argmin()
                                 if feasible.any() else transport.argmin()]]
        return {int(i): int(j) for i, j in zip(src, chosen)}, dict(source_cdf=scdf.tolist(),
                target_cdf=tcdf.tolist(), source_palette=src.tolist(), target_palette=dst.tolist(),
                feasible_mappings=int(feasible.sum()), mappings_checked=len(candidates),
                minimum_possible_max_error=float(errors.max(axis=1).min()))

    def solve(penalty=0., constrained=True):
        previous = np.full(len(ramp), np.inf)
        paths = [None] * len(ramp)
        for i in range(len(src)):
            current = np.full(len(ramp), np.inf)
            new_paths = [None] * len(ramp)
            for j, value in enumerate(values):
                for k in (range(j + 1) if i else [j]):
                    if i and not np.isfinite(previous[k]):
                        continue
                    if constrained and any(hi == i and abs((values[k] * (1 - fraction) + value * fraction
                                                            if lo < hi else value) - expected) > 4 + 1e-9
                                           for lo, hi, fraction, expected in checks):
                        continue
                    score = (previous[k] if i else 0.) + cost[i, j] + penalty * value * counts[i] / counts.sum()
                    if score < current[j]:
                        current[j] = score
                        new_paths[j] = (paths[k] if i else []) + [j]
            previous, paths = current, new_paths
        path = paths[int(previous.argmin())]
        return None if path is None else ramp[path]

    chosen = solve()
    if chosen is None:
        chosen = solve(constrained=False)
    elif abs(np.average(PALETTE[chosen] @ LUMA, weights=counts) - target['mean']) > 4:
        low, high = -1024., 1024.
        candidates = [chosen]
        for _ in range(32):
            middle = (low + high) / 2
            candidate = solve(middle)
            candidates.append(candidate)
            if np.average(PALETTE[candidate] @ LUMA, weights=counts) > target['mean']:
                low = middle
            else:
                high = middle
        feasible = [c for c in candidates if abs(np.average(PALETTE[c] @ LUMA, weights=counts) - target['mean']) <= 4]
        if feasible:
            chosen = min(feasible, key=lambda c: sum(cost[i, np.where(ramp == v)[0][0]] for i, v in enumerate(c)))
    return {int(i): int(j) for i, j in zip(src, chosen)}, dict(source_cdf=scdf.tolist(),
            target_cdf=tcdf.tolist(), source_palette=src.tolist(), target_palette=dst.tolist())


def idle_reference():
    manifest = json.loads((GAME / 'manifest.json').read_text(encoding='utf-8'))
    clip = manifest['clips']['idle']
    w, h = clip['frame_size']
    idle = Image.open(GAME / clip['sheet']).convert('RGBA').crop((0, 0, w, h))
    mask = np.zeros((h, w), dtype=bool)
    stencil = json.loads((HERE / 'back_tool_pixel_mask.json').read_text(encoding='utf-8'))
    for y, (left, right) in stencil['mask_rows'].items():
        mask[int(y), left:right + 1] = True
    return idle, materials(idle, mask)


def correct(image, fid=None, exclude=None, hand_mask=None, polish=True, skip_dark=False):
    labels = materials(image, exclude=exclude, fid=fid)
    if hand_mask is not None:
        # A foreground fist can overlap the head window; its leather is not hair.
        ix = indices(image)
        hand = hand_mask & ~exclude if exclude is not None else hand_mask
        labels[hand] = 0
        labels[hand & np.isin(ix, NEUTRAL)] = 1
        labels[hand & np.isin(ix, BROWN)] = 2
        labels[hand & grow(ix == 1, 2) & np.isin(ix, RAMPS[5])] = 5
    idle, target_labels = idle_reference()
    target = stats(idle, target_labels)
    before = stats(image, labels)
    a = np.array(image)
    lum = a[..., :3] @ LUMA
    mappings = {}
    ix = indices(image)
    for key, name in NAMES.items():
        mask = labels == key
        if key == 1 and skip_dark:
            mappings[name] = dict(method='unchanged_source', source_pixels=int(mask.sum()))
            continue
        if polish and key in (1, 4):
            a[mask, :3] = exact_histogram(image, mask, np.asarray(idle)[target_labels == key, :3])
            mappings[name] = dict(method='exact_histogram', sort_keys=['luma', 'neighborhood_mean', 'y', 'x'],
                                  source_pixels=int(mask.sum()), target_pixels=target[name]['n'])
            if key == 1:
                capped = mask & ((a[..., :3] @ LUMA) > lum - 6)
                neutral = PALETTE[NEUTRAL]
                a[capped, :3] = neutral[np.abs(lum[capped, None] - 12 - neutral @ LUMA).argmin(-1)]
                mappings[name]['brightness_cap'] = dict(trigger='n > s - 6', target='nearest NEUTRAL to s - 12',
                                                        pixels=int(capped.sum()))
            continue
        src = np.array([before[name][k] for k in ('p10', 'median', 'p90')])
        dst = np.array([target[name][k] for k in ('p10', 'median', 'p90')])
        # Piecewise monotone curve; no spatial filtering, painting or dithering.
        # Quantized frames can have P50 == P90 (e.g. rs2). A single input
        # color cannot map to both: prioritize the required median, then P10.
        knots = {0.: 0., 255.: 255.}
        for i in (2, 0, 1):
            knots[src[i]] = dst[i]
        xp = sorted(knots)
        desired = np.interp(lum[mask], xp, [knots[x] for x in xp])
        ramp_ids = np.array(RAMPS[key])
        ramp = PALETTE[ramp_ids]
        ramp_luma = ramp @ LUMA
        # Keep chroma as a tie breaker; boots retain their neutral/leather family.
        color_error = ((a[mask, :3].astype(float)[:, None] - ramp[None]) ** 2).sum(-1)
        error = np.abs(desired[:, None] - ramp_luma[None]) + color_error * 1e-7
        if key == 3:
            warm = np.isin(indices(image)[mask], BROWN)
            error[warm[:, None] != np.isin(ramp_ids, BROWN)[None]] = np.inf
        a[mask, :3] = ramp[error.argmin(-1)]
        mappings[name] = dict(source_quantiles=src.tolist(), target_quantiles=dst.tolist())
        # Occluded attack cloth/skin can put quantiles between discrete colors. The
        # existing interpolation then quantization can miss an attainable P10.
        # Reuse our existing monotone CDF fit only for these excluded-tool calls;
        # the move-body path and its pixels remain byte-for-byte unchanged.
        if exclude is not None and key in (4, 5) and np.max(np.abs(
                np.percentile(a[mask, :3] @ LUMA, [10, 50]) - dst[:2])) > 4:
            goal = dict(target[name])
            goal['mean'] = sum((PALETTE[int(i)] @ LUMA) * n for i, n in goal['palette'].items()) / goal['n']
            mapping, cdf = cdf_mapping(before[name], goal, RAMPS[key])
            ix = indices(image)
            for old, new in mapping.items():
                a[mask & (ix == old), :3] = PALETTE[new]
            mappings[name]['quantization_fallback'] = cdf | dict(mapping=mapping)
    hair_before = stats(image, labels, HAIR)
    hair_target = stats(idle, target_labels, HAIR)
    ix = indices(image)
    for key, name in HAIR.items():
        mapping, cdf = cdf_mapping(hair_before[name], hair_target[name], HAIR_RAMPS[key])
        for old, new in mapping.items():
            a[(labels == key) & (ix == old), :3] = PALETTE[new]
        mappings[name] = cdf | dict(mapping=mapping)
    # Only cloth/scarf may split identical source colors across target ranks.
    for key in (*NAMES, *HAIR):
        if polish and key in (1, 4):
            continue
        for color in np.unique(ix[labels == key]):
            assert len(np.unique(a[(labels == key) & (ix == color), :3], axis=0)) == 1, 'Palette color split outside cloth/scarf'
    corrected = Image.fromarray(a)
    polish_record = None
    if polish:
        # The legacy path is the reproducible pre-polish baseline, including skin.
        previous, _, _ = correct(image, fid, exclude, hand_mask, polish=False)
        face = face_mask(image, labels, fid, exclude)
        # Face protection takes precedence over approximate material proxies.
        # Keep the frozen statistics masks; don't improve metrics by relabeling.
        a[face] = np.asarray(previous)[face]
        corrected = Image.fromarray(a)
        protected = ~np.isin(labels, [1, 2, 3, 4]) | face
        assert np.array_equal(np.asarray(previous)[protected], np.asarray(corrected)[protected]), 'Protected face/hair/skin changed'
        polish_record = dict(before=polish_metrics(previous, labels), after=polish_metrics(corrected, labels),
                             face_guard_material_pixels=int((face & np.isin(labels, [1, 2, 3, 4])).sum()))
        a = np.asarray(corrected)
    assert np.array_equal(a[..., 3], np.asarray(image)[..., 3])
    assert np.array_equal(a[labels == 0], np.asarray(image)[labels == 0])
    indices(corrected)
    return corrected, labels, dict(before=before, after=stats(corrected, labels), curves=mappings,
                                  hair_before=hair_before, hair_after=stats(corrected, labels, HAIR), polish=polish_record)


def apply_body(image, fid):
    """Called after body palette sampling, BEFORE native weapon composition."""
    archive = HERE / 'tone-before/body'
    archive.mkdir(exist_ok=True)
    path = archive / f'{fid}.png'
    if path.exists():
        assert Image.open(path).convert('RGBA').tobytes() == image.tobytes(), 'Source body changed'
    else:
        image.save(path)
    corrected, _, _ = correct(image, fid)
    return corrected


def hair_sheets():
    idle, labels = idle_reference()
    rows = [('idle0', idle, idle, labels, head_box(idle))]
    for path in sorted((HERE / 'tone-before/body').glob('*.png')):
        source = Image.open(path).convert('RGBA')
        current = Image.open(HERE / 'pixel' / path.name).convert('RGBA')
        rows.append((path.stem, source, current, materials(source, fid=path.stem), head_box(source, path.stem)))
    mask_sheet = Image.new('RGB', (1792, 1056), (37, 42, 48))
    compare = Image.new('RGB', (1008, 1256), (37, 42, 48))
    md, cd = ImageDraw.Draw(mask_sheet), ImageDraw.Draw(compare)
    md.text((10, 8), '6x / orange = warm hair; blue = neutral strands / frozen source masks', fill='white')
    cd.text((10, 8), '6x / idle + all 15 corrected heads / last row: previous st1', fill='white')

    def paste(canvas, view, box, x, y):
        cx = (box[0] + box[2]) // 2
        crop = view.crop((cx - 18, box[1] - 2, cx + 18, box[1] + 34))
        zoom = crop.resize((216, 216), Image.Resampling.NEAREST)
        canvas.paste(zoom, (x, y), zoom)

    for i, (fid, source, current, labels, box) in enumerate(rows):
        a = np.array(source)
        a[labels == 6, :3] = (255, 100, 30)
        a[labels == 7, :3] = (110, 180, 255)
        x, y = i % 4 * 448, i // 4 * 256 + 32
        md.text((x + 8, y + 8), fid + ' / source + mask', fill='white')
        paste(mask_sheet, source, box, x, y + 28)
        paste(mask_sheet, Image.fromarray(a), box, x + 220, y + 28)
        x, y = i % 4 * 252, i // 4 * 244 + 32
        cd.text((x + 8, y + 8), fid, fill='white')
        paste(compare, current, box, x + 18, y + 28)
    st1 = next(row for row in rows if row[0] == 'st1')
    for i, (title, im, box) in enumerate([
            ('idle0 reference', idle, head_box(idle)),
            ('st1 previous tone', Image.open(HERE / 'tone-before/hair/st1.png').convert('RGBA'), st1[4]),
            ('st1 hair corrected', st1[2], st1[4])]):
        cd.text((i * 252 + 8, 1016), title, fill='white')
        paste(compare, im, box, i * 252 + 18, 1036)
    mask_sheet.save(HERE / 'hair-mask-check.png')
    compare.save(HERE / 'hair-compare.png')


def hair_report(check=False):
    """Extend the existing report/verification workflow without another script."""
    import subprocess
    import tone_report as report
    import tone_references as references

    data = report.measure()
    baseline = json.loads((HERE / 'tone-before/hair/baseline.json').read_text(encoding='utf-8'))
    assert subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT).decode().strip() == baseline['head']
    assert subprocess.check_output(['git', 'branch', '--show-current'], cwd=ROOT).decode().strip() == baseline['branch']
    for name, sha in baseline['tracked_outside'].items():
        assert report.digest(ROOT / name) == sha, ('outside scope changed', name)
    assert {p.relative_to(ROOT).as_posix(): report.digest(p) for p in (ROOT / 'game').rglob('*') if p.is_file()} == baseline['game']
    assert {p.name: report.digest(p) for p in (HERE / 'tone-before/hair').glob('*.png')} == baseline['pixels']
    refs = references.load_references()
    ref_stats = {fid: stats(im, hair_labels(im, excluded), HAIR)
                 for fid, (im, excluded) in refs.items() if not fid.startswith('run_')}
    target = ref_stats['idle_00']
    assert all(value == target for fid, value in ref_stats.items() if fid.startswith('idle_'))
    keys = ('p10', 'median', 'p90', 'mean')
    frames, exceptions = {}, []
    for fid, record in data['new_frames'].items():
        body = Image.open(HERE / 'tone-before/body' / f'{fid}.png').convert('RGBA')
        previous = Image.open(HERE / 'tone-before/hair' / f'{fid}.png').convert('RGBA')
        current = Image.open(HERE / 'pixel' / f'{fid}.png').convert('RGBA')
        labels = materials(body, fid=fid)
        a, b = np.asarray(previous), np.asarray(current)
        changed = np.any(a != b, axis=-1)
        assert np.array_equal(a[..., 3], b[..., 3]), (fid, 'previous alpha')
        assert not np.any(changed & ~np.isin(labels, [1, 2, 6, 7])), (fid, 'change outside hair/cloth')
        before, after = stats(previous, labels, HAIR), stats(current, labels, HAIR)
        previous_materials = stats(previous, labels)
        src_ix, dst_ix = indices(body), indices(current)
        errors = {}
        for key, name in HAIR.items():
            for old in np.unique(src_ix[labels == key]):
                outputs = np.unique(dst_ix[(labels == key) & (src_ix == old)])
                assert len(outputs) == 1 and outputs[0] in HAIR_RAMPS[key], (fid, 'hair color splitting/family')
            errors[name] = {k: after[name][k] - target[name][k] for k in keys}
            if max(abs(v) for v in errors[name].values()) > 4 + 1e-9:
                assert key == 7 and record['curves'][name]['feasible_mappings'] == 0, (fid, 'avoidable hair failure')
                exceptions.append(fid)
        frames[fid] = dict(before=before, after=after, errors=errors,
                           changed_hair_pixels=int((changed & (labels >= 6)).sum()),
                           changed_cloth_pixels=int((changed & np.isin(labels, [1, 2])).sum()),
                           changed_other_pixels=0, previous_sha256=report.digest(HERE / 'tone-before/hair' / f'{fid}.png'),
                           previous_material_errors={name: {k: previous_materials[name][k] - data['target'][name][k]
                                                            for k in ('p10', 'median')} for name in NAMES.values()},
                           gray_search=record['curves'][HAIR[7]])
    maxima = {name: {k: max(abs(row['after'][name][k] - data['target'][name][k])
                            for row in data['new_frames'].values()) for k in ('p10', 'median')}
              for name in NAMES.values()}
    cloth_changes = {fid: row for fid, row in frames.items() if row['changed_cloth_pixels']}
    hair = dict(target=target, frames=frames, references=ref_stats, gray_exceptions=exceptions,
                material_max_errors=maxima, idle_frames_identical=12,
                previous_baseline='tone-before/hair/', changed_other_pixels=0,
                clothing_only_target_change_requirement_met=not cloth_changes)
    data['hair'] = hair
    if check:
        saved = json.loads((HERE / 'tone-validation.json').read_text(encoding='utf-8'))
        assert saved['hair'] == json.loads(json.dumps(hair)), 'Saved hair report is stale'
        assert Image.open(HERE / 'hair-mask-check.png').size == (1792, 1056)
        assert Image.open(HERE / 'hair-compare.png').size == (1008, 1256)
    else:
        report.mask_sheet()
        report.write_report(data)
        hair_sheets()
        cloth_note = '；'.join(f"{fid}：{row['changed_cloth_pixels']} 像素，旧输出在新棕色样本中的中位数偏差 "
                              f"{row['previous_material_errors'][NAMES[2]]['median']:+.3f}"
                              for fid, row in cloth_changes.items())
        lines = ['# 头发色调对齐 idle — 2026-11-04', '',
                 '## 结果与限制', '',
                 '- 暖棕头发 15/15 帧的 P10、中位数、P90、均值均在 idle0 的 ±4 内。',
                 f'- 灰色发缕 {15 - len(exceptions)}/15 帧四项均达标；其余为小样本离散色阶例外：`' + '、'.join(exceptions) + '`。下表给出实际偏差；没有将例外视为通过。',
                 '- idle 全 12 帧在排除背后工具并平移对齐后，两组头发的样本数、完整颜色直方图和全部亮度统计完全相同。',
                 '- 上一版指本任务开始时的输出，固定归档在 `tone-before/hair/`；`tone-before/body/` 是两轮校色共同使用的原始身体。',
                 '- 范围偏差：除头发外重算的棕色衣物为 ' + cloth_note + '。重新取样后 idle 五类目标分位数实际未变（样本量已重算）；这些变化来自移除后脑头发后的源样本分位数变化。保留旧衣物会使原五类 ±4 验收失败，因而沿用原算法重算。此项不满足任务字面上“衣物只因目标值变化而改变”的限制，未将其伪称为目标变化。',
                 '- 形状、alpha、描边、青色灯带、可见武器和 GIF 时序保持不变。`game/`、分支和 HEAD 未变；未提交、未推送。', '',
                 '## 掩膜与完整 CDF', '',
                 '新帧从既有 head_after、缩放、身体偏移和 head_path 定位头部；idle 使用既有 (108,13,129,33) 头部范围，其他已提交动作使用现有头部标定和采样坐标。头顶种子在窗口内做八邻域连通填充；皮肤及邻域、额头下方的眼眉区域、描边、青色和围巾浅色阻断填充。头顶浅色只允许在额头以上；沿后方浅围巾的逐行边缘截断，保留倾斜姿势中的后颈发梢，同时避免进入肩布。暖棕/中性灰使用同一套规则分类，标签优先于其他材质，掩膜固定在修前像素上。', '',
                 '头发映射的目标函数积分覆盖源/目标直方图的每个 CDF 区间（完整分位函数的平方距离），不是三个分位点插值。每个源调色板颜色作为不可拆分的质量，只映射到同族的一个已有颜色；不抖动、不滤波。灰发枚举所有单调映射，证明哪些帧可同时满足四项 ±4。不可达时保留完整 CDF 最优解并报告偏差；没有移动像素或修改掩膜来凑数字。原有五类的三分位映射方法保持不变。', '',
                 '## 头发逐帧数字', '',
                 '亮度为 0.299R + 0.587G + 0.114B，范围 0–255；每组数字顺序均为 P10 / 中位数 / P90 / 均值。修前是上一版已保存图像。', '',
                 '| 帧 | 组 | 像素 | 修前 | 修后 | 修后减 idle0 |', '|---|---|---:|---|---|---|']
        fmt = lambda row: ' / '.join(f'{row[k]:.3f}' for k in keys)
        for name in HAIR.values():
            lines.append(f"| idle0 | {name} | {target[name]['n']} | — | {fmt(target[name])} | 0 / 0 / 0 / 0 |")
        for fid, row in frames.items():
            for name in HAIR.values():
                lines.append(f"| {fid} | {name} | {row['after'][name]['n']} | {fmt(row['before'][name])} | {fmt(row['after'][name])} | {fmt(row['errors'][name])} |")
        lines += ['', '## 灰发不可达性与仍不理想的帧', '',
                  '小样本中同一颜色占比过大时，无法同时保留 idle 的暗部、中间色和少量亮点。下表枚举了本帧所有同族单调映射；“最小最大偏差”是任何映射能达到的最好四指标上界，当前采用的完整 CDF 最优解不一定最小化这个上界。', '',
                  '| 帧 | 灰发像素 | 枚举映射 | 四项达标映射 | 最小最大偏差 |', '|---|---:|---:|---:|---:|']
        for fid, row in frames.items():
            g = row['gray_search']
            lines.append(f"| {fid} | {row['after'][HAIR[7]]['n']} | {g['mappings_checked']} | {g['feasible_mappings']} | {g['minimum_possible_max_error']:.3f} |")
        lines += ['', '## 原五类最大偏差', '', '| 材质 | P10 | 中位数 |', '|---|---:|---:|']
        for name, row in maxima.items():
            lines.append(f"| {name} | {row['p10']:.3f} | {row['median']:.3f} |")
        lines += ['', '## 相对上一版的像素改动', '', '| 帧 | 头发 | 重算棕色衣物 | 其他 |', '|---|---:|---:|---:|']
        for fid, row in frames.items():
            lines.append(f"| {fid} | {row['changed_hair_pixels']} | {row['changed_cloth_pixels']} | 0 |")
        lines += ['', '## 已提交攻击与弹开：只读统计', '',
                  '工具覆盖先由现有渲染/采样坐标排除；被工具遮住的部分不计。a2 的头部部分遮挡，采用既有 ROI；t4、弹开 d2 的工具支持也与头部相交，统计属于保守的可见样本。未修改这些图像。每个片段保留重复收尾帧。', '',
                  '| 帧 | 组 | 像素 | P10 / 中位数 / P90 / 均值 | 相对 idle0 |', '|---|---|---:|---|---|']
        for fid, row in ref_stats.items():
            if fid.startswith('idle_'):
                continue
            for name in HAIR.values():
                delta = {k: row[name][k] - target[name][k] for k in keys}
                lines.append(f"| {fid} | {name} | {row[name]['n']} | {fmt(row[name])} | {fmt(delta)} |")
        lines += ['', '## 复现与验证', '',
                  '依次运行 `compose_move.py`、`detail_compare.py --final`、`make_move_previews.py`、`tone_correct.py --hair-report`。使用仓库的 `output/tools/sprite-gen/.venv/Scripts/python.exe -B`，全程离线。',
                  '`tone_correct.py --hair-check` 复验已保存像素、两类头发、原五类、全部六个 GIF 解码与时序、基线哈希和输出报告；`tone_correct.py --check-before` 保留原始五类负例检查。', '',
                  '旧校色基线中的 compaction-log 哈希在本任务开始前已过期；只将这一项更新为本任务开始时冻结的快照，原哈希保留在 `tone-before/baseline.json` 的 `hair_task_baseline_refresh` 中。未改动该日志或任何范围外文件。', '',
                  '以下为同一轮重新计算的原五类完整报告；头发由上文独立统计，已从这些样本移出。', '', '---', '']
        path = HERE / 'tone-report.md'
        path.write_text('\n'.join(lines) + path.read_text(encoding='utf-8'), encoding='utf-8')
    print(json.dumps(dict(warm_pass=15, gray_pass=15 - len(exceptions), gray_exceptions=exceptions,
                          material_max_error=max(max(v.values()) for v in maxima.values()),
                          changed_other_pixels=0, clothing_only_target_change_requirement_met=not cloth_changes,
                          idle_identical=12, gifs_verified=6), ensure_ascii=True))


def polish_self_check():
    a = np.zeros((7, 11, 4), dtype=np.uint8)
    mask = np.zeros(a.shape[:2], dtype=bool)
    for y, x in ((1, 1), (1, 5), (1, 9), (5, 1), (5, 5)):
        a[y, x] = [*PALETTE[3], 255]
        mask[y, x] = True
    a[5, 1, :3] = PALETTE[28]  # Primary luminance wins over its bright neighbor.
    a[5, 2] = [*PALETTE[0], 255]
    a[0, 8] = [*PALETTE[28], 255]  # Include diagonal neighbors across materials.
    a[0, 0] = [*OUTLINE, 255]
    a[0, 4] = [*CYAN, 255]
    a[4, 4, :3] = PALETTE[0]  # Transparent RGB must not affect the mean.
    image = Image.fromarray(a)
    target = PALETTE[[28, 28, 6, 3, 3, 0, 0]]
    target = target[np.argsort(target @ LUMA, kind='stable')]
    actual = exact_histogram(image, mask, target)
    assert np.array_equal(actual[[3, 2, 0, 1, 4]], target[np.arange(5) * 7 // 5]), 'Histogram rank/neighbor/tie order'
    assert np.array_equal(actual, exact_histogram(image, mask, target[::-1])), 'Histogram must be deterministic'
    assert np.array_equal(np.asarray(image), a), 'Source image mutated'


def polish_move(check=False):
    """Rebuild from frozen bodies; retain every existing back-tool assertion.

    back_track's other entries are historical annotations and must not be
    rewritten. Current derived hashes/visibility live in tone-validation.json.
    """
    from copy import deepcopy
    import compose_move as compose
    import detail_compare as detail
    import make_move_previews as previews
    import tone_report as report

    polish_self_check()
    track = json.loads((HERE / 'back_track.json').read_text(encoding='utf-8'))
    assert track['back_tool_positions']['j1'] == [101, 70]
    current_track = deepcopy(track)
    master = Image.open(HERE / 'back_tool_pixel.png').convert('RGBA')
    idle, idle_labels = idle_reference()
    target = stats(idle, idle_labels) | stats(idle, idle_labels, HAIR)
    path = HERE / 'tone-validation.json'
    prior = json.loads(path.read_text(encoding='utf-8'))['new_frames']
    frames, failures, previous_images = {}, [], {}
    for row in current_track['frames']:
        fid = row['id']
        source = Image.open(HERE / 'tone-before/body' / f'{fid}.png').convert('RGBA')
        previous, labels, _ = correct(source, fid, polish=False)
        assert hashlib.sha256(previous.tobytes()).hexdigest() == row['body_pixel_sha256'], (fid, 'Historical body reproduction')
        body, labels, record = correct(source, fid)
        a, b = np.asarray(previous), np.asarray(body)
        assert np.array_equal(a[..., 3], b[..., 3]), (fid, 'Body shape/alpha')
        for value in (29, 30):
            old_mask = indices(previous) == value
            assert np.array_equal(old_mask, indices(body) == value), (fid, 'Outline/cyan support')
            assert np.array_equal(a[old_mask], b[old_mask]), (fid, 'Outline/cyan RGBA')
        row['body_pixel_sha256'] = hashlib.sha256(body.tobytes()).hexdigest()
        output = compose.place_back_tool(master, body, row, track['back_tool_positions'][fid])
        # v2 keeps every existing weapon position, including j1 at (101, 70).
        old_at = track['back_tool_positions'][fid]
        old_tool = Image.new('RGBA', source.size); old_tool.alpha_composite(master, tuple(old_at))
        previous_output = Image.alpha_composite(old_tool, previous)
        previous_images[fid] = previous_output
        pa, oa = np.asarray(previous_output), np.asarray(output)
        assert np.array_equal(pa[..., 3], oa[..., 3]), (fid, 'Composed alpha')
        protected = (labels == 0) | (labels >= 5) | face_mask(source, labels, fid)
        assert np.array_equal(pa[protected], oa[protected]), (fid, 'Protected composed pixels')
        baseline = polish_baseline(prior[fid], HERE / 'pixel' / f'{fid}.png', labels)
        record['v3_baseline'] = baseline
        record['previous_polish'] = baseline['metrics']
        record['previous_distribution_errors'] = baseline['distribution_errors']
        failures += dark_cap_failures(fid, output, labels, baseline)
        record['polish']['before'] = polish_metrics(previous_output, labels)
        record['polish']['after'] = polish_metrics(output, labels)
        record['attachment'] = row['visibility']
        record['body_pixel_sha256'] = row['body_pixel_sha256']
        record['previous_rgba_sha256'] = hashlib.sha256(previous_output.tobytes()).hexdigest()
        record['rgba_sha256'] = hashlib.sha256(output.tobytes()).hexdigest()
        record['errors'] = {name: {k: record['after'][name][k] - target[name][k] for k in ('p10', 'median')}
                            for name in NAMES.values()}
        record['hair_errors'] = {name: {k: record['hair_after'][name][k] - target[name][k]
                                      for k in ('p10', 'median', 'p90', 'mean')} for name in HAIR.values()}
        failures += [(fid, name, k, v) for name, errors in (record['errors'] | {HAIR[6]: record['hair_errors'][HAIR[6]]}).items()
                     for k, v in errors.items() if abs(v) > 4 + 1e-9]
        record['distribution_errors'] = distribution_errors(record['after'], target)
        failures += [(fid, name, key, value) for name, errors in record['distribution_errors'].items()
                     for key, value in errors.items() if name == NAMES[4]
                     and abs(value) > (0.01 if key == 'palette_max' else 1.5) + 1e-9]
        if check:
            assert Image.open(HERE / 'pixel' / f'{fid}.png').convert('RGBA').tobytes() == output.tobytes(), (fid, 'Saved frame')
        else:
            output.save(HERE / 'pixel' / f'{fid}.png')
        frames[fid] = record
    if not check:
        # Reuse existing renderers, showing this task's exact preceding st1 pixels.
        refs = detail.source_frames()
        columns = {'idle': refs['idle'], 'st1 after': Image.open(HERE / 'pixel/st1.png').convert('RGBA'),
                   'st1 legacy baseline': previous_images['st1'], 'run': refs['run'],
                   'rs2': Image.open(HERE / 'pixel/rs2.png').convert('RGBA'),
                   'j3': Image.open(HERE / 'pixel/j3.png').convert('RGBA')}
        detail.panel([('exact histogram + dark clothing brightness cap', columns)], HERE / 'detail-compare.png')
        hair_sheets()
        previews.main()
        compose.back_previews(current_track, idle)
    gifs = report.verify_previews()
    data = dict(task='move-polish-v3-2026-11-04',
                target=target, reference=polish_metrics(idle, idle_labels), new_frames=frames,
                gifs=gifs, mandatory_failures=failures,
                metadata_note='back_track keeps historical body hashes; current hashes and all attachment assertions are recorded here.')
    if check:
        assert json.loads(path.read_text(encoding='utf-8')) == json.loads(json.dumps(data)), 'Saved polish measurements stale'
    else:
        path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        write_polish_report(data)
    assert not failures, ('Material/warm-hair acceptance', failures)
    print(json.dumps(dict(move_frames=len(frames), mandatory_failures=failures, gifs_verified=len(gifs)), ensure_ascii=True))


def write_polish_report(data):
    frames, ref = data['new_frames'], data['reference']
    max_error = lambda rows: max(abs(v) for row in rows for values in row.values() for v in values.values())
    lines = ['# 动作帧最终打磨第三版 — 2026-11-04', '',
             '本报告对应当前离线预览，未接入 game。数字修前为本任务开始时磁盘上的第二版输出，逐帧指标及像素哈希冻结在 v3_baseline，重复运行不会覆盖。对比图中的 before/legacy baseline 仍为原三分位校色基线。', '',
             '## 方法与验收边界', '',
             '- 深色衣裤、围巾按当前调色板亮度、3×3 邻域平均亮度、y、x 排序；邻域只计不透明、非描边、非青色像素。目标为 idle0 同材质全部像素按亮度排序，第 i 名取 floor(i×目标数/像素数)。允许同色拆分，不用随机数或抖动。',
             '- 只对深色衣裤在精确匹配后加上限：s 为校色前亮度、n 为匹配后亮度，若 n > s−6，则换成 NEUTRAL 中最接近 s−12 的颜色。深衣标准差须 ≤16.5，不再要求其逐色占比匹配 idle。',
             '- 围巾映射完全保留，逐色占比差须 ≤0.01、蓝减红均值差须 ≤1.5；棕色、靴子、皮肤和两类头发映射保持原算法。脸部保护优先，统计仍用原固定掩膜；五类 P10/中位数及暖棕头发四项须 ≤4。',
             '- 孤立点恢复原审计口径：中心与四邻均不透明，且四个亮度差均严格大于30；统计全图，包括受保护区域。只统计，不执行去点处理；每帧不得高于本任务开始前实测值。',
             '- 身体形状/alpha、描边、青色、头发、皮肤和脸部保护区逐像素不变；保持原脸部与武器排除规则。',
             '- j1 武器左上角保持 (101,70)，全部15帧完整 alpha 与武器保护像素不变。原背武器的连通、重叠、下半部重叠、切口隐藏等断言全部执行。',
             '- `back_track.json` 不写入；当前身体哈希和背武器验收写入 `tone-validation.json`。`--polish-check` 重建并调用原背武器断言函数。', '',
             '## 移动帧结果', '',
             f'- 五类 P10/中位数最大绝对偏差 {max_error(r["errors"] for r in frames.values()):.3f}；暖棕头发四项最大偏差 {max_error({HAIR[6]: r["hair_errors"][HAIR[6]]} for r in frames.values()):.3f}。',
             f'- 深衣标准差最大 {max(r["polish"]["after"]["dark"]["std"] for r in frames.values()):.3f}；孤立点合计 {sum(r["previous_polish"]["isolated"] for r in frames.values())} → {sum(r["polish"]["after"]["isolated"] for r in frames.values())}。',
             f'- 任务引用 st2 上一版孤立点157；按旧脚本统计定义，对本任务开始时文件实测为 {frames["st2"]["previous_polish"]["isolated"]}，本版 {frames["st2"]["polish"]["after"]["isolated"]}。以冻结实测值验收，未将引用值冒充当前基线。',
             f'- idle0 深衣标准差 {ref["dark"]["std"]:.3f}、蓝减红 {ref["dark"]["blue_red"]:.3f}；围巾标准差 {ref["scarf"]["std"]:.3f}、蓝减红 {ref["scarf"]["blue_red"]:.3f}。',
             '- 全部分位数、暖发四项、直方图、映射及灰发偏差保存在 `tone-validation.json`。', '',
             '| 帧 | 深衣标准差 前→后 (后−idle) | 深衣蓝−红 前→后 (后−idle) | 围巾标准差 前→后 (后−idle) | 围巾蓝−红 前→后 (后−idle) | 围巾逐色占比最大差 前→后 | 孤立点 前→后 |',
             '|---|---|---|---|---|---:|---:|']
    for fid, record in frames.items():
        before, after = record['previous_polish'], record['polish']['after']
        cells = [f'{before[group][key]:.3f} → {after[group][key]:.3f} ({after[group][key]-ref[group][key]:+.3f})'
                 for group in ('dark', 'scarf') for key in ('std', 'blue_red')]
        hist = [record[k][NAMES[4]]['palette_max']
                for k in ('previous_distribution_errors', 'distribution_errors')]
        lines.append(f'| {fid} | ' + ' | '.join(cells) + f' | {hist[0]:.5f} → {hist[1]:.5f} | {before["isolated"]} → {after["isolated"]} |')
    lines += ['', '## 未达标与仍不理想之处', '',
              '- 强制验收未达标：' + (str(data['mandatory_failures']) if data['mandatory_failures'] else '无') + '。',
              '- 灰发沿用旧结果，仍有小样本离散色阶偏差。脸部保护像素保持原色，故围巾最终直方图不要求绝对相等，按逐色差0.01验收。', '',
              '## 输出与复验', '',
              '- 已重建15帧、detail/hair/back-tool 对比、jump-backtool 条图、move-sheet 和六个移动 GIF；GIF 逐tick解码核对 RGB、累计时间及4倍慢速。',
              '- 全部非深衣像素相对冻结第二版输出的哈希断言通过，围巾、皮带、口袋等非深衣区域不因本轮上限改变。保留原形状、alpha、描边、青色、脸部、武器和背后武器全部断言。',
              '- 本轮仅做静态图像与 GIF 解码/时序检查，不据此宣称实时播放无闪烁。',
              '- `python -B tone_correct.py --polish` 重建移动输出；`python -B tone_attacks.py` 重建攻击及衔接输出；`python -B tone_correct.py --polish-check` 只读复验移动输出。使用仓库 `output/tools/sprite-gen/.venv/Scripts/python.exe`，脚本均在本目录。',
              '- 不提交、不推送、不切分支；不联网，不使用图像生成服务。', '']
    path = HERE / 'tone-report.md'
    previous = path.read_text(encoding='utf-8')
    marker = '<!-- attack-polish-report:start -->'
    if marker in previous:
        lines.append(marker + previous.split(marker, 1)[1])
    path.write_text('\n'.join(lines), encoding='utf-8')


if __name__ == '__main__':
    if '--polish' in sys.argv or '--polish-check' in sys.argv:
        polish_move('--polish-check' in sys.argv)
        sys.exit(0)
    if '--hair-report' in sys.argv or '--hair-check' in sys.argv:
        hair_report('--hair-check' in sys.argv)
        sys.exit(0)
    idle, labels = idle_reference()
    target = stats(idle, labels)
    failures = []
    paths = sorted((HERE / 'tone-before/body').glob('*.png'))
    assert len(paths) == 15, 'Run compose_move.py to capture the original body samples'
    for path in paths:
        image = Image.open(path).convert('RGBA')
        _, _, record = correct(image)
        for name in NAMES.values():
            for key in ('p10', 'median'):
                value = record['before' if '--check-before' in sys.argv else 'after'][name][key]
                if abs(value - target[name][key]) > 4:
                    failures.append((path.stem, name, key, round(value - target[name][key], 3)))
    print('Material P10/median deviations >4:', len(failures), failures[:12])
    assert not failures, 'Tone acceptance failed'
