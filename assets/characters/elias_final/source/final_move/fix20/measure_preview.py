"""Pixel measurements for fix20; selection seeds never become measurements."""
import json
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
sys.path.insert(0, str(HERE / 'fix19'))
import check_tracks as tracks

np, Image, ImageDraw = tracks.np, tracks.Image, tracks.ImageDraw
from PIL import ImageFont


def head(im):
    """Same alpha-top and top-sixteen-row centroid definition as fix18.head."""
    alpha = np.asarray(im)[..., 3] > 0
    top = int(np.nonzero(alpha)[0].min())
    return dict(y=top, x=float(np.nonzero(alpha[top:top + 16])[1].mean()))


def knee_samples(im, seeds, absent):
    measured, candidates = tracks.choose_knees(im, seeds, absent)
    slots = [j for j, seed in enumerate(seeds) if seed is not None]
    if 0 < len(candidates) < len(slots):
        # fix19's all-or-nothing assignment discarded a visible pad when only
        # its partner was dark. Keep the unambiguous actual component subset.
        pairs = sorted((math.dist(seeds[j], c['point']), j, k)
                       for j in slots for k, c in enumerate(candidates))
        used_slots, used_candidates = set(), set()
        for distance, j, k in pairs:
            if distance <= 7 and j not in used_slots and k not in used_candidates:
                measured[j] = dict(candidates[k], state='visible')
                used_slots.add(j)
                used_candidates.add(k)
    return measured, candidates


def distances(rows, step=1, limits=(8., 10.)):
    result = []
    for kind, limit in zip(('knees', 'hands'), limits):
        for i in range(0, len(rows), step):
            j = (i + step) % len(rows)
            for slot in range(2):
                a, b = rows[i][kind][slot], rows[j][kind][slot]
                if a['point'] is None or b['point'] is None:
                    continue
                distance = math.dist(a['point'], b['point'])
                result.append(dict(kind=kind, track=slot, from_frame=i + 1,
                                   to_frame=j + 1, from_tick=rows[i]['tick'],
                                   to_tick=rows[j]['tick'], distance=distance,
                                   limit=limit, passed=distance <= limit))
    return result


def foot_samples(im, seeds):
    """Measure sole pixels, without substituting source seeds for observations."""
    alpha = np.asarray(im)[..., 3] > 0
    yy, xx = np.indices(alpha.shape)
    bottom = int(np.nonzero(alpha)[0].max())
    low = alpha & (yy >= bottom - 1)
    gy, gx = np.nonzero(low)
    global_sole = dict(point=[float(gx.mean()), float(bottom)], pixels=len(gx),
                       method='x centroid of lowest two opaque rows; y is lowest opaque row')
    feet = []
    for seed in seeds:
        if seed is None:
            feet.append(dict(point=None, state='unknown', reason='no visible source foot seed'))
            continue
        sx, sy = seed
        region = (abs(xx - sx) <= 11) & (abs(yy - sy) <= 8)
        mask = alpha & region
        ys, xs = np.nonzero(mask)
        if len(xs) < 3:
            feet.append(dict(point=None, state='unknown', reason='fewer than three opaque boot pixels in local region'))
            continue
        sole_y = int(ys.max())
        pixels = mask & (yy >= sole_y - 1)
        fy, fx = np.nonzero(pixels)
        # A window that truncates a continuing leg is not a measured sole.
        next_row = sole_y + 1
        clipped = (next_row < alpha.shape[0] and next_row > sy + 8 and
                   bool(np.any(alpha[next_row] & (abs(xx[next_row] - sx) <= 11))))
        if clipped:
            feet.append(dict(point=None, state='unknown', reason='local window ends inside continuing silhouette'))
            continue
        feet.append(dict(point=[float(fx.mean()), float(sole_y)], state='visible',
                         pixels=len(fx), roi=[sx-11, sy-8, sx+12, sy+9],
                         method='lowest two opaque rows in reviewed foot window',
                         distance_above_lowest_sole_px=bottom-sole_y))
    return feet, global_sole


def support_motion(rows, expected=18.42):
    """Report geometry only; neither the guide nor ground registration proves contact."""
    slides = []
    # The source review could identify the supporting boot in these groups.
    # R15/R16 change anatomy ambiguously; guide-flight R8 is not assumed airborne.
    for start, end in ((0, 6), (8, 13)):
        for i in range(start, end):
            a, b = rows[i], rows[i + 1]
            pa, pb = a['support_foot']['point'], b['support_foot']['point']
            if pa is None or pb is None:
                continue
            backward = pa[0] - pb[0]
            slides.append(dict(from_frame=a['id'], to_frame=b['id'], ticks=3,
                               backward_art_px=backward, expected_art_px=expected,
                               difference_art_px=backward-expected,
                               world_forward_slip_art_px=expected-backward,
                               ratio=backward/expected, report_only=True))
    return dict(rows=slides, expected_art_px_per_3_ticks=expected, report_only=True,
                mean_backward_art_px=(sum(r['backward_art_px'] for r in slides)/len(slides) if slides else None),
                note='R1–R7 and R9–R14 only. Actual lowest boot pixels; R15/R16 side identity ambiguous. Guide flight is not proof of source flight. All poses are ground-registered, so sole y alone does not identify a new contact.')


def analyze(new, state, old=None):
    assert len(new) == 16
    rows = []
    for i, im in enumerate(new):
        fid = f'R{i + 1}'
        record = state['frames'][fid]
        marks = record['landmarks_art']
        absent = set(record.get('knee_occluded', marks.get('knee_occluded', [])))
        seeds = [None if j in absent else p for j, p in enumerate(marks['knees'])]
        knees, candidates = knee_samples(im, seeds, absent)
        hands = tracks.hand_samples(im, marks['hands'])
        for slot in record.get('hand_occluded', marks.get('hand_occluded', [])):
            hands[slot] = dict(point=None, state='occluded',
                               reason='source review marks the fist occluded; unmeasurable, not a pass')
        feet, sole = foot_samples(im, marks.get('feet', [None, None]))
        source = record.get('source_landmarks', {})
        guide_leg = source.get('guide_support_leg')
        support = dict(point=None, state='unknown', guide_leg=guide_leg,
                       reason='guide has no support leg or source leg identity is ambiguous')
        if i <= 6 or 8 <= i <= 13:
            slot = 0 if i <= 6 else 1
            measured_foot = feet[slot]
            if (measured_foot['point'] is not None and
                    measured_foot.get('distance_above_lowest_sole_px', 99) <= 2 and
                    abs(measured_foot['point'][0] - sole['point'][0]) <= 10):
                support = dict(sole, state='visible', guide_leg=guide_leg, slot=slot,
                               identity='reviewed supporting boot; global low-row centroid')
            else:
                support = dict(point=None, state='unknown', guide_leg=guide_leg,
                               reason='reviewed foot does not coincide reliably with the lowest boot')
        rows.append(dict(id=fid, frame=i + 1, tick=i * 3, knees=knees, hands=hands,
                         knee_candidates=candidates, knee_seeds=seeds,
                         hand_seeds=marks['hands'], head=head(im),
                         feet=feet, support_foot=support, lowest_source_sole_native=source.get('lowest_alpha_sole'),
                         lowest_final_sole=sole, guide_support_leg=guide_leg,
                         foot_note='Guide support is metadata, not inferred actual contact; see support report.',
                         identity_caveat=record.get('identity_caveat',
                             state.get('identity_caveat', 'Identity follows reviewed source landmarks.'))))
    measured = distances(rows)
    unknown = {kind: sum(p['state'] == 'unknown' for r in rows for p in r[kind])
               for kind in ('knees', 'hands')}
    occluded = {kind: sum(p['state'] == 'occluded' for r in rows for p in r[kind])
                for kind in ('knees', 'hands')}
    failures = [dict(reason='adjacent_displacement', **r) for r in measured if not r['passed']]
    for kind, count in unknown.items():
        if count:
            failures.append(dict(reason='unresolved_measurement', kind=kind, observations=count))
    if occluded['hands']:
        failures.append(dict(reason='hands_not_fully_observable', kind='hands',
                             observations=occluded['hands']))
    target = state['target']
    target_y = np.asarray(target['y'], dtype=float)
    assert len(target_y) == 48
    tick_heads = [r['head'] for r in rows for _ in range(3)]
    xs = np.asarray([r['x'] for r in tick_heads])
    ys = np.asarray([r['y'] for r in tick_heads])
    head_result = dict(rows=tick_heads, target_y=target_y.tolist(),
                       y_target_max=float(np.max(np.abs(ys - target_y))),
                       x_range=float(np.ptp(xs)),
                       x_mean_error_max=float(np.max(np.abs(xs - target['mean_x']))),
                       adjacent_y_max=float(np.max(np.abs(np.diff(np.r_[ys, ys[0]])))),
                       adjacent_x_max=float(np.max(np.abs(np.diff(np.r_[xs, xs[0]])))))
    for key, limit in [('y_target_max', .5), ('x_range', 1.)]:
        if head_result[key] > limit + 1e-9:
            failures.append(dict(reason='head', metric=key, value=head_result[key], limit=limit))
    result = dict(rows=rows, distances=measured, failures=failures,
                  unknown_by_kind=unknown, occluded_by_kind=occluded,
                  maxima={k: max((r['distance'] for r in measured if r['kind'] == k), default=None)
                          for k in ('knees', 'hands')}, head=head_result,
                  support_motion=support_motion(rows),
                  accepted=not failures,
                  method=dict(knees='Fixed Y>145, RGB spread<75, 4-connected components, y=73..108; source seeds select actual pixels.',
                              hands='Warm glove pixels in reviewed 9x9 windows; a local visible pixel centroid, not the whole fist silhouette.',
                              head='fix18 alpha top and x centroid of all opaque pixels in the top sixteen rows, including visible weapon.',
                              identity='Slots follow supplied near/far landmarks across crossing. No interpolation or seed-as-measurement.',
                              coverage='Occluded knees are excluded. Unknown knees and unobservable hands are reported as incomplete.',
                              cadence='NEW: adjacent 3-tick poses, including R16 to R1. NOW equal-cadence comparison samples ticks 0,3,...45.'))
    if old is not None:
        assert len(old) == 48
        original = tracks.analyze(old, variant='now')
        for i, r in enumerate(original['rows']):
            r['tick'] = i
            r['head'] = head(old[i])
        original['three_tick_distances'] = distances(original['rows'], step=3)
        original['three_tick_maxima'] = {
            k: max((r['distance'] for r in original['three_tick_distances'] if r['kind'] == k), default=None)
            for k in ('knees', 'hands')}
        result['NOW'] = original
    return result


def font(size):
    return ImageFont.truetype('C:/Windows/Fonts/msyh.ttc', size)


def plot(result, out=OUT):
    """Line gaps preserve occlusions/unknowns; never join across missing values."""
    out = Path(out)
    bg, grid, fg = '#202630', '#424a59', '#e7edf7'
    colors = ('#6de4c7', '#f5b46e')
    old_rows = result.get('NOW', {}).get('rows', [])
    canvas = Image.new('RGB', (1500, 950), bg)
    draw = ImageDraw.Draw(canvas)
    draw.text((45, 18), 'Knee-pad paths: NOW / NEW (common canvas coordinates)', font=font(25), fill=fg)
    draw.text((45, 62), 'Solid NEW: R1–R16 / 3 ticks each. Light NOW: 48×1 tick. Gaps denote occlusion or unmeasurable points.', font=font(17), fill=fg)
    for slot in range(2):
        for axis in range(2):
            left, top = 90 + axis * 740, 135 + slot * 370
            right, bottom = left + 610, top + 270
            points = [p['point'][axis] for rows in (old_rows, result['rows']) for r in rows
                      if (p := r['knees'][slot])['point'] is not None]
            lo = math.floor(min(points, default=70) / 5) * 5 - 5
            hi = math.ceil(max(points, default=110) / 5) * 5 + 5
            draw.text((left, top - 36), f"Pad {slot + 1} · {'x' if axis == 0 else 'y'} / art px", font=font(20), fill=colors[slot])
            xmap = lambda tick: left + tick / 48 * (right - left)
            ymap = lambda v: bottom - (v - lo) / (hi - lo) * (bottom - top)
            for v in range(lo, hi + 1, 5):
                y = ymap(v)
                draw.line((left, y, right, y), fill=grid)
                draw.text((left - 38, y - 10), str(v), font=font(14), fill=fg)
            for tick in range(0, 49, 6):
                x = xmap(tick)
                draw.line((x, top, x, bottom), fill=grid)
                draw.text((x - 8, bottom + 8), str(tick), font=font(14), fill=fg)
            for rows, color, width in ((old_rows, '#7e8a9e', 1), (result['rows'], colors[slot], 3)):
                if not rows:
                    continue
                previous = None
                for row in rows + [dict(rows[0], tick=48)]:
                    p = row['knees'][slot]['point']
                    if p is None:
                        previous = None
                        continue
                    point = (xmap(row['tick']), ymap(p[axis]))
                    if previous is not None:
                        draw.line((previous, point), fill=color, width=width)
                    if width > 1:
                        draw.ellipse((point[0]-3, point[1]-3, point[0]+3, point[1]+3), fill=color)
                    previous = point
    draw.text((45, 900), 'Coordinates come from actual pad component centroids. Annotations only select components. See the report for limb identity and unmeasurable frames.', font=font(17), fill=fg)
    canvas.save(out / 'knee-track.png')

    canvas = Image.new('RGB', (1500, 860), bg)
    draw = ImageDraw.Draw(canvas)
    draw.text((45, 18), 'Head path: NOW / NEW / continuous target', font=font(26), fill=fg)
    draw.text((45, 62), 'NEW holds each drawing for 3 ticks. y error is checked each tick, including deviations throughout each held pose.', font=font(18), fill=fg)
    h = result['head']
    for axis, top in [('y', 145), ('x', 490)]:
        left, right, bottom = 100, 1440, top + 250
        current = [r[axis] for r in h['rows']]
        before = [r['head'][axis] for r in old_rows]
        target = h['target_y'] if axis == 'y' else []
        values = current + before + target
        lo, hi = math.floor(min(values)) - 1, math.ceil(max(values)) + 1
        xmap = lambda tick: left + tick / 48 * (right - left)
        ymap = lambda v: bottom - (v - lo) / (hi - lo) * (bottom - top)
        draw.text((left, top - 35), f'{axis} / art px', font=font(20), fill=fg)
        for v in range(lo, hi + 1):
            y = ymap(v)
            draw.line((left, y, right, y), fill=grid)
            draw.text((left - 48, y - 10), str(v), font=font(15), fill=fg)
        for tick in range(0, 49, 3):
            x = xmap(tick)
            draw.line((x, top, x, bottom), fill=grid)
            draw.text((x-8, bottom+8), str(tick), font=font(14), fill=fg)
        for vals, color, step in [(before, '#b5bfd0', False), (target, '#f5b46e', False), (current, '#6de4c7', True)]:
            if not vals:
                continue
            points = []
            for i, v in enumerate(vals + vals[:1]):
                if step and i:
                    points.append((xmap(i), ymap(vals[(i-1) % len(vals)])))
                points.append((xmap(i), ymap(v)))
            draw.line(points, fill=color, width=3 if step else 2)
    draw.text((100, 800), f"Gray NOW | Green NEW | Orange target    max y error {h['y_target_max']:.4f} px    x range {h['x_range']:.4f} px", font=font(19), fill=fg)
    canvas.save(out / 'run-head-path.png')


if __name__ == '__main__':
    sys.path.insert(0, str(HERE / 'fix18'))
    import build_fix18 as prior
    state = json.loads((OUT / 'build-state.json').read_text(encoding='utf-8'))
    frames = [Image.open(OUT / 'frames' / f'R{i+1}.png').convert('RGBA') for i in range(16)]
    old = prior.game_run(prior.read(prior.preview.GAME / 'manifest.json'))
    result = analyze(frames, state, old)
    plot(result)
    (OUT / 'measurements.json').write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(json.dumps({k: result[k] for k in ('accepted', 'maxima', 'unknown_by_kind', 'occluded_by_kind', 'failures')}, ensure_ascii=True))
