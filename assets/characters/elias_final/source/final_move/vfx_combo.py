"""Offline fix3 effects. Run with sprite-gen Python -B after build_fix3.py.

Only writes fix3/vfx and the requested attack preview images.
Every stroke is sampled from the real grip/angle/scale track at native pixels.
"""
import hashlib
import json
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
SOURCE = HERE.parent
ROOT = HERE.parents[4]
GAME = ROOT / 'game/assets/characters/elias'
OUT = HERE / 'fix3/vfx'
WHITE = (235, 250, 255, 255)
CYAN = (120, 236, 255, 255)
DARK = (40, 122, 140, 255)
BONE, DUST, DUST_LIGHT = (234, 227, 210, 255), (176, 166, 148, 255), (124, 116, 102, 255)
SIZE, ORIGIN = (640, 440), np.array([250., 280.])
ATTACKS = ('attack_1', 'attack_2', 'attack_3')
SWINGS = {'attack_1': {'a3', 'a4', 'a5'},
          'attack_2': {'b3', 'b4', 'b5'},
          'attack_3': {'c3', 'c4'}}


def read(path):
    return json.loads(path.read_text(encoding='utf-8'))


def write(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')


def xy(point):
    return tuple(np.rint(np.asarray(point) + ORIGIN).astype(int))


def unit(vector):
    return vector / max(float(np.linalg.norm(vector)), 1e-8)


def tool_points(track, alignment):
    """The exact pix_rows.down sample origin, then registration, then pivot."""
    master = track['master']
    image = np.asarray(Image.open(SOURCE / 'final_combo' / master['path']).convert('RGBA'))
    yy, xx = np.nonzero(image[..., 3] > 127)
    tip = np.array([float(xx.max()), float(np.median(yy[xx == xx.max()]))])
    hub, grip = np.array(master['hub_center_px']), np.array(master['grip'])
    density = track['source_px_per_art_px']
    pad = math.ceil(2 * density)
    height = track['output_size_px'][1] + pad
    crop_top = height - int(height / density) * density
    sampler = np.array([1., (pad - crop_top) / density + 1])
    rows = {}
    for record in track['frames']:
        fid = record['id']
        angle = math.radians(record['angle'])
        rotate = np.array([[math.cos(angle), -math.sin(angle)], [math.sin(angle), math.cos(angle)]])
        scale = master['shared_scale'] * np.array([record['length_scale'], record['width_scale']])
        matrix = rotate @ np.diag(scale)
        assert np.allclose(matrix, record['tool_matrix']), fid
        offset = np.array(alignment['frames']['combo_' + fid]['composed_offset'])
        shift = sampler + offset + [alignment['pad_x'], 0] - alignment['pivot']
        grip_out = np.array(record['output_grip_px']) / density + shift
        point = lambda p: grip_out + matrix @ (p - grip) / density
        rows[fid] = dict(grip=grip_out, tip=point(tip), hub=point(hub),
                         mid=point((tip + hub) / 2), angle=record['angle'],
                         scale=scale / density, layer=record['layer'])
    return rows, dict(tip=tip.tolist(), hub=hub.tolist(), grip=grip.tolist(),
                      sampler_offset=sampler.tolist(), density=density)


def segment(previous, current, master, old_x, new_x):
    """Rigid tool transform interpolation, not an authored ellipse/circle."""
    delta = (current['angle'] - previous['angle'] + 180) % 360 - 180
    count = max(8, int(abs(delta)) + 1)
    tips, hubs, mids = [], [], []
    tip, hub, grip = (np.array(master[key]) for key in ('tip', 'hub', 'grip'))
    for u in np.linspace(0, 1, count):
        angle = math.radians(previous['angle'] + delta * u)
        rotation = np.array([[math.cos(angle), -math.sin(angle)], [math.sin(angle), math.cos(angle)]])
        scale = previous['scale'] * (1-u) + current['scale'] * u
        matrix = rotation @ np.diag(scale)
        center = previous['grip'] * (1-u) + current['grip'] * u + [old_x * (1-u) + new_x * u, 0]
        tips.append(center + matrix @ (tip-grip))
        hubs.append(center + matrix @ (hub-grip))
        mids.append(center + matrix @ ((tip+hub)/2-grip))
    assert np.allclose(tips[-1], current['tip'] + [new_x, 0])
    return dict(tips=np.array(tips), hubs=np.array(hubs), mids=np.array(mids))


def seeded(*parts):
    # Python's hash() varies between processes; the displayed frame is part of this seed.
    return random.Random(hashlib.sha256(':'.join(map(str, parts)).encode('utf-8')).digest())


def nearest(point, path):
    vectors = np.diff(path, axis=0)
    u = np.clip(np.sum((point-path[:-1])*vectors, axis=1) /
                np.maximum(np.sum(vectors*vectors, axis=1), 1e-8), 0, 1)
    candidates = path[:-1] + vectors*u[:, None]
    return candidates[np.argmin(np.sum((candidates-point)**2, axis=1))]


def jagged(path, rng, anchors=2):
    """Four midpoint-displacement levels, pinned to the real path within 7 px."""
    path = np.asarray(path, dtype=float)
    points = path[np.rint(np.linspace(0, len(path)-1, anchors)).astype(int)]
    for _ in range(4):
        divided = []
        for a, b in zip(points, points[1:]):
            delta = b-a
            midpoint = (a+b)/2 + np.array([-delta[1], delta[0]])*rng.uniform(-.28, .28)
            closest = nearest(midpoint, path)
            offset = midpoint-closest
            # Leave room for integer rounding (at most sqrt(.5) px).
            midpoint = closest + offset*min(1., 6./max(float(np.linalg.norm(offset)), 1e-8))
            divided.extend((a, midpoint))
        points = np.array([*divided, points[-1]])
    points = np.rint(points).astype(int)
    points = points[np.r_[True, np.any(np.diff(points, axis=0), axis=1)]]
    assert all(np.linalg.norm(p-nearest(p, path)) <= 7 for p in points)
    assert np.array_equal(points[[0, -1]], np.rint(path[[0, -1]]).astype(int))
    return points


def fade_segments(points, age, rng):
    count = len(points)-1
    kept = count if age == 0 else max(1, round(count/(2**age)))
    return [points[i:i+2] for i in sorted(rng.sample(range(count), kept))] if count else []


def weapon_arcs(path, age, root_x, rng):
    strokes = []
    for key in ('tips', 'mids'):
        reference = path[key]-[root_x, 0]
        arc = jagged(reference, rng, rng.randint(3, 5))
        strokes.extend((part, age, key == 'tips') for part in fade_segments(arc, age, rng))
        for _ in range(rng.randint(1, 2)):
            index = rng.randint(len(arc)//4, max(len(arc)//4, 3*len(arc)//4))
            start = arc[index]
            sample = int(np.argmin(np.linalg.norm(reference-start, axis=1)))
            outward = unit(path[key][sample]-path['hubs'][sample])
            tangent = np.array([-outward[1], outward[0]])
            # Reserve a pixel for rounding so the raster endpoints stay inside 8–16 px.
            end = start + unit(outward + tangent*rng.uniform(-.65, .65))*rng.uniform(9, 15)
            fork = jagged([start, end], rng)
            assert 8 <= np.linalg.norm(fork[-1]-fork[0]) <= 16
            strokes.extend((part, age, False) for part in fade_segments(fork, age, rng))
    return strokes


def draw_arcs(layer, strokes):
    draw = ImageDraw.Draw(layer)
    # Paint all outer strokes before any cores, including at crossings.
    for color in (DARK, CYAN, WHITE):
        for points, age, core in strokes:
            widths = ({DARK: 5 if core else 3, CYAN: 3 if core else 1,
                       WHITE: 1 if core else 0} if age == 0 else
                      {CYAN: 1} if age == 1 else {DARK: 1})
            if widths.get(color):
                draw.line([xy(p) for p in points], fill=color, width=widths[color])


def dust_cloud(draw, x, radius, h):
    # Same stepped silhouette and pixels as fix3's takeoff/landing dust.
    points = [(-radius, -1), (-radius, -h+2), (-radius+2, -h+2),
              (-radius+2, -h), (1, -h), (1, -h+1),
              (radius-1, -h+1), (radius-1, -2), (radius, -2), (radius, -1)]
    draw.polygon([xy(np.array([x, 0])+p) for p in points], fill=DUST)
    draw.polygon([xy([x-radius+1, -2]), xy([x-radius+2, -h+1]),
                  xy([x, -h+1]), xy([x+radius-2, -3]), xy([x+radius-2, -2])], fill=BONE)
    draw.line([xy([x-radius+2, -h+1]), xy([x, -h+1])], fill=DUST_LIGHT, width=1)


def ground_arcs(point, age, rng):
    strokes = []
    if age == 0:
        strokes.append((jagged([point, [point[0], 0]], rng), 0, True))
    for side in (-1, 1):
        for offset in (0, 17):
            x = np.linspace(point[0]+side*offset, point[0]+side*(offset+23), 4)
            path = np.column_stack((x, [-rng.randint(2, 10) for _ in x]))
            arc = jagged(path, rng, 4)
            margin = int(age == 0)  # Include the fresh stroke's 1 px outer color in the height limit.
            arc[:, 1] = np.clip(arc[:, 1], -10+margin, -2-margin)
            strokes.append((arc, age, False))
    return strokes


def head_boxes(track, alignment, master):
    """Existing head calibration, mapped through the same native registration as the tool."""
    boxes = {}
    for row in track['frames']:
        match = row['body_calibration'].get('head_after')
        if not match:
            continue  # a2's occluded annotation is unnecessary: its VFX is empty.
        x, y, w, h = match['box']
        offset = np.array(row['body_offset_px']) + [0, (row.get('head_adjustment') or {}).get('dy_px', 0)]
        shift = (np.array(master['sampler_offset']) + alignment['frames']['combo_'+row['id']]['composed_offset']
                 + [alignment['pad_x'], 0] - alignment['pivot'] + ORIGIN)
        box = ((np.array([x, y, x+w, y+h]) + np.tile(offset, 2))/track['source_px_per_art_px']
               + np.tile(shift, 2))
        boxes[row['id']] = (np.rint(box).astype(int) + [-2, -2, 2, 2]).tolist()
    return boxes


def attack_frames(name, clip, rows, master, heads):
    fronts, backs, active_paths = [], [], []
    ids = [f['drawing'].removeprefix('combo_') for f in clip['frames']]
    roots = np.cumsum([f['dx'] for f in clip['frames']])
    hit = next(i for i, f in enumerate(clip['frames']) if f['phase'] == 'active')
    for i, fid in enumerate(ids):
        front, back = Image.new('RGBA', SIZE), Image.new('RGBA', SIZE)
        strokes = []
        if fid in SWINGS[name]:
            assert i > 0
            path = segment(rows[ids[i-1]], rows[fid], master, roots[i-1], roots[i])
            active_paths.append((i, path))
        for born, path in active_paths:
            age = i-born
            if age < 3:
                strokes.extend(weapon_arcs(path, age, roots[i], seeded(name, i, born)))
        if clip['frames'][i]['phase'] == 'active':
            strokes.append((jagged([rows[fid]['hub'], rows[fid]['tip']], seeded(name, i, 'blade')), 0, True))
        if name == 'attack_3' and 0 <= i-hit < 3:
            age = i-hit
            point = rows['c4']['tip'] + [roots[hit]-roots[i], 0]
            p = np.array([point[0], 0.])
            draw = ImageDraw.Draw(front)
            if age < 2:
                strokes.extend(ground_arcs(point, age, seeded(name, i, 'ground')))
            for side in (-1, 1):
                draw.line([xy(p+[side*3, 0]), xy(p+[side*5, 2]), xy(p+[side*9, 3])], fill=DARK, width=1)
            for side in (-1, 1):
                dust_cloud(ImageDraw.Draw(back), point[0]+side*(10+age*5), 8-age*2, 6-age)
        draw_arcs(front, strokes)
        if fid in heads:
            # Occlude only VFX behind the head; never move a path or touch character pixels.
            front.paste((0, 0, 0, 0), heads[fid])
            assert front.crop(heads[fid]).getbbox() is None, (name, fid, 'head covered')
        fronts.append(front)
        backs.append(back)
    return {'front': fronts, **({'back': backs} if name == 'attack_3' else {})}


def dust_frames(meta):
    result = []
    for age in range(len(meta['frame_ticks'])):
        image = Image.new('RGBA', SIZE)
        draw = ImageDraw.Draw(image)
        if age < 4:
            for index, side in enumerate((-1, -1, 1, 1)):
                outer = index % 2
                x = side * (6 + outer * 9 + age * (3 + outer))
                radius = max(1, 6 - age - outer)
                h = max(2, 6 - age - outer)
                dust_cloud(draw, x, radius, h)
        result.append(image)
    return {'back': result}


def save_clip(name, layers, old_meta):
    boxes = [im.getbbox() for frames in layers.values() for im in frames if im.getbbox()]
    bounds = (min(b[0] for b in boxes)-1, min(b[1] for b in boxes)-1,
              max(b[2] for b in boxes)+1, max(b[3] for b in boxes)+1)
    assert 0 < bounds[0] < bounds[2] < SIZE[0] and 0 < bounds[1] < bounds[3] < SIZE[1], bounds
    w, h = bounds[2]-bounds[0], bounds[3]-bounds[1]
    meta = {k: old_meta[k] for k in ('frame_ticks', 'ticks', 'tail_frames')}
    meta.update(frame_size=[w, h], pivot=(ORIGIN - bounds[:2]).astype(int).tolist())
    for which, frames in layers.items():
        strip = Image.new('RGBA', (w*len(frames), h))
        for i, im in enumerate(frames):
            strip.paste(im.crop(bounds), (w*i, 0))
        filename = f'vfx_elias_{name}_{which}.png'
        strip.save(OUT / filename)
        meta[which] = 'vfx/' + filename
    return meta


def check(manifest, original):
    result = {}
    for name, meta in manifest['clips'].items():
        assert sum(meta['frame_ticks']) == meta['ticks']
        info = {}
        for layer in ('front', 'back'):
            if layer not in meta:
                continue
            image = Image.open(HERE / 'fix3' / meta[layer]).convert('RGBA')
            w, h = meta['frame_size']
            assert image.size == (w*len(meta['frame_ticks']), h)
            a = np.array(image)
            assert set(np.unique(a[..., 3])) <= {0, 255}, (name, 'soft alpha')
            colors = set(map(tuple, a[a[..., 3] > 0]))
            allowed = {WHITE, CYAN, DARK} if layer == 'front' else {BONE, DUST, DUST_LIGHT}
            assert colors <= allowed, (name, colors-allowed)
            count = [int(np.count_nonzero(a[:, i*w:(i+1)*w, 3])) for i in range(len(meta['frame_ticks']))]
            if name.startswith('jump_'):
                assert all(v == 0 for v in count[4:]), (name, 'dust must disappear by fifth frame')
            elif layer == 'front':
                ids = [f['drawing'].removeprefix('combo_') for f in original['clips'][name]['frames']]
                births = [i for i, fid in enumerate(ids) if fid in SWINGS[name]]
                for i, fid in enumerate(ids):
                    assert bool(count[i]) == any(0 <= i-born < 3 for born in births), (name, fid)
                    frame = a[:, i*w:(i+1)*w]
                    colors_here = set(map(tuple, frame[frame[..., 3] > 0]))
                    if i > max(births):
                        assert WHITE not in colors_here, (name, fid, 'white after swing')
                    if i == max(births)+2:
                        assert colors_here <= {DARK}, (name, fid, 'terminal decay')
            info[layer] = dict(opaque_pixels=count, colors=[list(map(int, c)) for c in sorted(colors)])
        result[name] = info
    return result


def hit_deviations(original, rows, alignment):
    hits, distances = [], []
    for name in ATTACKS:
        clip, tick = original['clips'][name], 0
        for frame in clip['frames']:
            drawing = frame['drawing']
            tip = rows[drawing.removeprefix('combo_')]['tip']
            image = np.array(Image.open(HERE / 'fix3/frames' / (drawing + '.png')).convert('RGBA'))
            yy, xx = np.nonzero(image[..., 3])
            p = tip + alignment['pivot']
            gap = float(np.sqrt(np.min((xx-p[0])**2 + (yy-p[1])**2)))
            assert gap <= 2, (drawing, 'track tip misses raster', gap)
            distances.append(dict(drawing=drawing, tip_to_nearest_opaque_pixel=gap))
            for event in clip['events']:
                if event['type'] == 'hit' and event['tick'] <= tick < event['tick'] + event['ticks']:
                    delta = tip - event['point']
                    hits.append(dict(clip=name, drawing=drawing, tick=tick, tip=tip.tolist(),
                                     hit_point=event['point'], tip_minus_hit=delta.tolist(),
                                     distance=float(np.linalg.norm(delta))))
            tick += frame['ticks']
    return dict(hits=hits, tip_raster_distances=distances)


def previews(original, alignment):
    # Reuse the existing renderer/encoder, not previews(): that also rewrites alignment checks.
    import build_fix3 as preview
    vfx, effects = preview.load_vfx()
    frames, ticks = [], []
    x = 0.
    for name in (None, *ATTACKS, None):
        if name is None:
            frame = preview.render('idle_armed', alignment, original, vfx, effects, root_x=x, label='idle_armed')
            frames.extend([frame]*12)
            ticks.extend([dict(drawing='idle_armed', root_x=x)]*12)
            continue
        clip = original['clips'][name]
        elapsed = 0
        for i, item in enumerate(clip['frames']):
            for _ in range(item['ticks']):
                if elapsed >= clip.get('chain_from', clip['ticks']):
                    break
                x += item['dx']/item['ticks']
                frames.append(preview.render(item['drawing'], alignment, original, vfx, effects,
                                             name, i, x, name+' '+item['drawing']))
                ticks.append(dict(clip=name, drawing=item['drawing'], root_x=x, clip_tick=elapsed))
                elapsed += 1
    # Compare every original tick/dx/drawing, without changing its saved metadata.
    assert ticks == read(HERE / 'fix3/preview-check.json')['ticks']
    assert len(frames) == 110 and math.isclose(x, 36, abs_tol=1e-8)
    files = [preview.save_gif('combo_fixed', frames, 1), preview.save_gif('combo_fixed_slow4', frames, 4)]
    solo, x = [], 0.
    for i, item in enumerate(original['clips']['attack_1']['frames']):
        for _ in range(item['ticks']):
            x += item['dx']/item['ticks']
            solo.append(preview.render(item['drawing'], alignment, original, vfx, effects,
                                       'attack_1', i, x, item['drawing']))
    files.append(preview.save_gif('attack_1_slow8', solo, 8))
    sheet = Image.new('RGB', (4*760, 6*390), preview.BG)
    closeup = Image.new('RGB', (3*380*4, 195*4), preview.BG)
    for row, name in enumerate(ATTACKS):
        for i, item in enumerate(original['clips'][name]['frames']):
            frame = preview.render(item['drawing'], alignment, original, vfx, effects,
                                   name, i, label=name+' '+item['drawing'])
            sheet.paste(frame, ((i%4)*760, (row*2+i//4)*390))
            if item['drawing'] in ('combo_a4', 'combo_b4', 'combo_c4'):
                closeup.paste(frame.resize((1520, 780), Image.Resampling.NEAREST), (row*1520, 0))
    sheet.save(HERE / 'fix3/vfx-sheet.png')
    closeup.save(HERE / 'fix3/arc-closeup.png')
    return files


def frame_hashes():
    return {p.name: hashlib.sha256(p.read_bytes()).hexdigest()
            for p in sorted((HERE / 'fix3/frames').iterdir()) if p.is_file()}


def main():
    before = frame_hashes()
    OUT.mkdir(parents=True, exist_ok=True)
    original = read(GAME / 'manifest.json')
    alignment = read(HERE / 'fix3/alignment.json')
    track = read(SOURCE / 'final_combo/tool_track.json')
    rows, master = tool_points(track, alignment)
    heads = head_boxes(track, alignment, master)
    manifest = {'clips': {}}
    for name in ATTACKS:
        clip = original['clips'][name]
        layers = attack_frames(name, clip, rows, master, heads)
        manifest['clips'][name] = save_clip(name, layers, clip['vfx'])
    for name in ('jump_takeoff', 'jump_land'):
        meta = original['clips'][name]['vfx']
        manifest['clips'][name] = save_clip(name, dust_frames(meta), meta)
    for name, meta in manifest['clips'].items():
        assert meta['frame_ticks'] == original['clips'][name]['vfx']['frame_ticks']
        assert meta['ticks'] == original['clips'][name]['vfx']['ticks']
    write(OUT / 'manifest.json', manifest)
    write(OUT / 'track-points.json', dict(coordinate_space='native pixels relative to character pivot; dx excluded',
          master=master, frames={fid: {key: row[key].tolist() for key in ('grip', 'tip', 'hub', 'mid')} for fid, row in rows.items()}))
    write(OUT / 'hit-deviations.json', hit_deviations(original, rows, alignment))
    checks = check(manifest, original)
    checks['design'] = dict(arc_births={name: sorted(ids) for name, ids in SWINGS.items()},
                           midpoint_levels=4, roughness=.28, anchors=[3, 5], max_path_deviation_px=7,
                           forks_per_arc=[1, 2], fork_length_px=[8, 16], arc_life_frames=3,
                           retained_segments=[1, .5, .25], ground_arc_frames=['c4', 'c5'],
                           ground_arcs=4, ground_extent_px=40, ground_height_px=[2, 10],
                           impact_dust_clouds=2, dust_visible_frames=4,
                           dust_third_color='#7C7466', seed='SHA-256 of clip, displayed frame, birth / kind',
                           c4_tip_y=float(rows['c4']['tip'][1]))
    checks['previews'] = previews(original, alignment)
    checks['head_clearance_boxes_on_vfx_canvas'] = heads
    assert frame_hashes() == before, 'fix3/frames changed'
    checks['frames_sha256'] = before
    write(OUT / 'checks.json', checks)
    print('fix3 arcs: 5 clips; palette, binary alpha, frame visibility, timing, GIF decoding and source hashes passed')


if __name__ == '__main__':
    main()
