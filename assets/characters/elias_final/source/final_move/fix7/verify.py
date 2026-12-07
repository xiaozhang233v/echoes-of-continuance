"""Read-only fix7 acceptance; run with sprite-gen Python -B.

Checks saved pixels and timelines, without generating or changing any asset.
Visible weapon pixel counts are informational, never an acceptance threshold.
"""
import hashlib
import json
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent
HERE = OUT.parent
sys.path.insert(0, str(HERE))
import compose_move as compose
import tone_correct as tone

ORDER = ['j1'] + [f'L{i}' for i in range(1, 6)] + [f'D{i}' for i in range(1, 6)] + ['j6']
CLIPS = {'stand_jump': 69, 'run_jump': 69, 'double_jump': 91}
REQUIRED = ('stand_jump.gif', 'run_jump.gif', 'double_jump.gif',
            'double_jump_slow4.gif', 'pose-sheet.png', 'airflow-sheet.png',
            'timing.json', 'back_track.json', 'pose-origin.json',
            'tone-validation.json', 'move_scale.json',
            'session-protected-inputs.json', 'report.md', 'vfx/vfx_elias_double_jump_air.png',
            'vfx/manifest.json')


def read(name, directory=OUT):
    return json.loads((directory / name).read_text(encoding='utf-8'))


def rgba(path):
    return Image.open(path).convert('RGBA')


def equal(actual, expected, context):
    assert np.array_equal(np.asarray(actual), np.asarray(expected)), context


def close(actual, expected, context):
    assert math.isclose(actual, expected, rel_tol=0, abs_tol=1e-9), (context, actual, expected)


def attachment(master, body, labels, at):
    """Recompute connectivity and composition independently of placement search."""
    weapon = Image.new('RGBA', body.size)
    weapon.alpha_composite(master, tuple(at))
    w, b = np.asarray(weapon)[..., 3] > 0, np.asarray(body)[..., 3] > 0
    visible, overlap = w & ~b, w & b
    lower = overlap.copy()
    lower[:at[1] + master.height // 2] = False
    cut = w.copy()
    cut[:at[1] + master.height - 2] = False
    segments = compose.component_count(visible)
    scarf_crosses = bool(np.any(w & (labels == 4))) and compose.component_count(visible | (w & (labels == 4))) == 1
    checks = {
        'weapon_not_clipped': int(w.sum()) == int((np.asarray(master)[..., 3] > 0).sum()),
        'single_weapon_component': compose.component_count(w) == 1,
        'visible_connected_or_scarf_split': segments <= 1 or (segments == 2 and scarf_crosses),
        'overlap_at_least_6': int(overlap.sum()) >= 6,
        'lower_overlap_at_least_6': int(lower.sum()) >= 6,
        'connected_to_body': compose.component_count(w | b) == 1,
        'cut_end_hidden': not np.any(cut & ~b),
    }
    return Image.alpha_composite(weapon, body), checks, int(visible.sum()), segments


def check_d3(record, body, labels, origin):
    assert record['source'] == 'v10/raw/dj_open_body_c2.png' and record['source_frame'] == 2
    raw = np.array(rgba(HERE / record['source']))
    rgb = raw[..., :3].astype(int)
    raw[(np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1] > 60) & (rgb[..., 0] > 100) & (rgb[..., 2] > 100)] = 0
    components = compose.norm.connected_components(Image.fromarray(raw))
    large = sorted([c for c in components if c['area'] > 1000], key=lambda c: c['center_x'])
    crop = rgba(OUT / 'source/D3.png')
    x, y = record['body_crop_origin']
    equal(crop, raw[y:y + crop.height, x:x + crop.width], 'D3 selected raw pixels changed')
    box = large[1]['bbox']
    assert x <= box[0] < box[2] <= x + crop.width and y <= box[1] < box[3] <= y + crop.height, 'D3 is not second source pose'
    calibration = read('move_scale.json')
    data = calibration['frames']['D3']
    assert record['body_calibration'] == data
    normalized = rgba(OUT / 'normalized/D3.png')
    equal(normalized, compose.norm.resize_uniform(crop, data['factor']), 'D3 normalized scale changed')
    matched = compose.norm.head_match(normalized, [v * data['factor'] for v in record['head_roi']],
                                      compose.hp.templates(compose.norm), calibration['reference']['target_scale'])
    error = (matched['scale'] / calibration['reference']['target_scale'] - 1) * 100
    close(data['head_error_pct'], error, 'D3 head scale calculation')
    assert abs(error) <= 2, ('D3 head scale exceeds historical limit', error)
    before = np.asarray(rgba(OUT / 'source/D3-body-pixel.png'))
    after = np.asarray(body)
    equal(before[..., 3], after[..., 3], 'D3 correction changed body alpha')
    equal(before[labels == 0], after[labels == 0], 'D3 unlabelled body pixels changed')
    audit = read('tone-validation.json')
    target = read('tone-validation.json', HERE / 'fix6')['target']
    assert audit['target'] == target and not audit['mandatory_failures']
    measured = tone.stats(body, labels) | tone.stats(body, labels, tone.HAIR)
    for key, name in (tone.NAMES | {6: tone.HAIR[6]}).items():
        for metric in (('p10', 'median') if key < 6 else ('p10', 'median', 'p90', 'mean')):
            assert abs(measured[name][metric] - target[name][metric]) <= 4 + 1e-9, ('D3', name, metric)
    scarf = tone.distribution_errors(measured, target)[tone.NAMES[4]]
    assert scarf['palette_max'] <= .01 and abs(scarf['blue_red']) <= 1.5, 'D3 scarf tone'
    assert measured[tone.NAMES[1]]['std'] <= 16.5, 'D3 dark clothing variance'
    hip = [(record['hip'][i] * data['factor'] + record['body_offset_px'][i]) / compose.DENSITY for i in (0, 1)]
    assert np.allclose(origin['frames']['D3']['hip_art_px'], hip, rtol=0, atol=1e-9)
    close(origin['frames']['D3']['lift_px'], hip[1] - origin['reference_hip_art_y'], 'D3 pose lift')
    print(f'D3: source pose 2; head error={error:+.4f}%; historical tone limits passed')


def check_frames(track, origin):
    records = {r['id']: r for r in track['frames']}
    assert len(track['frames']) == 12 and set(records) == set(ORDER)
    assert {p.stem for p in (OUT / 'frames').glob('*.png')} == set(ORDER)
    assert not track['mandatory_failures']
    fixed = np.asarray(track['fixed_offset_px'])
    assert fixed.shape == (2,) and np.all(np.abs(fixed - [-21.1, 2.1]) <= 8 + 1e-9), fixed
    master = rgba(HERE / 'back_tool_pixel.png')
    assert hashlib.sha256((HERE / 'back_tool_pixel.png').read_bytes()).hexdigest() == track['master']['sha256']
    old_origins = read('pose-origin.json', HERE / 'fix6')
    close(origin['reference_hip_art_y'], old_origins['reference_hip_art_y'], 'Fixed pose baseline')
    drawings, bodies, masks, relative, direct_passes = {}, {}, {}, [], 0
    for fid in ORDER:
        r = records[fid]
        body, labels = rgba(HERE / r['body_path']), np.asarray(Image.open(HERE / r['labels_path']))
        final = rgba(OUT / 'frames' / f'{fid}.png')
        assert body.size == final.size == (200, 175) and final.getbbox()[3] == 158, fid
        assert set(np.unique(np.asarray(body)[..., 3])) == {0, 255}, (fid, 'Nonbinary body alpha')
        if fid in ('j1', 'j6'):
            source = rgba(HERE / 'tone-before/body' / f'{fid}.png')
            old = rgba(HERE / 'fix4/frames' / f'{fid}.png')
            expected = np.array(old)
            expected[np.asarray(source)[..., 3] == 0] = 0
            equal(body, expected, (fid, 'Existing body pixels changed'))
            equal(labels, tone.materials(source, fid=fid), (fid, 'Frozen material labels changed'))
            previous = Image.new('RGBA', body.size)
            previous.alpha_composite(master, {'j1': (101, 70), 'j6': (102, 72)}[fid])
            equal(Image.alpha_composite(previous, body), old, (fid, 'Old composed body provenance'))
        elif fid != 'D3':
            version = 'fix6' if fid.startswith('L') else 'fix4'
            equal(body, rgba(HERE / version / 'source' / f'{fid}-body-corrected.png'), (fid, 'Reused body pixels changed'))
            equal(labels, Image.open(HERE / version / 'source' / f'{fid}-material-labels.png'), (fid, 'Frozen material labels changed'))
        if fid != 'D3' and fid in old_origins['frames']:
            assert origin['frames'][fid] == old_origins['frames'][fid], (fid, 'Reused pose origin changed')
        ys, xs = np.nonzero(labels >= 6)
        assert len(xs), (fid, 'Missing hair')
        centroid = np.array([xs.mean(), ys.mean()])
        assert np.allclose(r['hair_centroid_px'], centroid, rtol=0, atol=1e-9), fid
        base = np.rint(centroid + fixed).astype(int).tolist()
        assert r['initial_top_left'] == base, (fid, 'Initial anchor differs from fixed offset')
        tool = r['pixel_tool']
        assert tool and tool['angle_degrees'] == 0 and tool['scale'] == 1, fid
        at = tool['top_left']
        assert len(at) == 2 and all(isinstance(v, int) for v in at), fid
        adjustment = np.asarray(at) - base
        equal(r['local_adjustment_px'], adjustment, (fid, 'Wrong local adjustment metadata'))
        assert np.max(np.abs(adjustment)) <= 2, (fid, 'Local adjustment exceeds 2 px')
        _, base_checks, _, _ = attachment(master, body, labels, base)
        direct_passes += all(base_checks.values())
        assert not all(base_checks.values()) or at == base, (fid, 'Passing base moved')
        expected, checks, visible, segments = attachment(master, body, labels, at)
        assert all(checks.values()), (fid, [key for key, value in checks.items() if not value])
        equal(final, expected, (fid, 'Body or unchanged weapon pixels differ'))
        assert r['visibility']['visible_pixels'] == visible and r['visibility']['visible_components'] == segments, fid
        assert not r['visibility']['failures'], (fid, 'Placement reports failed checks')
        assert track['back_tool_positions'][fid] == at, fid
        relative.append(np.asarray(at) - centroid)
        drawings[fid], bodies[fid], masks[fid] = final, body, labels
        print(f'{fid}: offset={(np.asarray(at)-centroid).round(4).tolist()}, adjustment={adjustment.tolist()}, visible={visible} (report only), parts={segments}')
    spread = np.ptp(relative, axis=0)
    assert np.all(spread <= 2 + 1e-9), ('Weapon/centroid drift exceeds 2 px', spread.tolist())
    print(f'Weapon centroid-relative range: x={spread[0]:.6f}px, y={spread[1]:.6f}px')
    search = track['search']
    candidates = search['candidates']
    assert search['step_px'] == 1 and search['radius_px'] == 8 and search['candidate_count'] == len(candidates) == 289
    offsets = {tuple(round(v, 1) for v in candidate['offset_px']) for candidate in candidates}
    assert offsets == {(round(-21.1 + x, 1), round(2.1 + y, 1)) for x in range(-8, 9) for y in range(-8, 9)}, 'Fixed-offset search grid incomplete'
    assert direct_passes == search['maximum_direct_passes'] == max(candidate['passed'] for candidate in candidates)
    assert all(0 <= candidate['passed'] <= 12 for candidate in candidates)
    # Twelve direct passes attain the mathematical upper bound; only a lower
    # score needs the slower full search repeated independently.
    if direct_passes < 12:
        for candidate in candidates:
            passed = 0
            for fid in ORDER:
                base = np.rint(np.asarray(records[fid]['hair_centroid_px']) + candidate['offset_px']).astype(int).tolist()
                passed += all(attachment(master, bodies[fid], masks[fid], base)[1].values())
            assert passed == candidate['passed'], ('Search candidate score', candidate)
    print(f'Fixed-offset search: {direct_passes}/12 direct passes, maximum verified')
    check_d3(records['D3'], bodies['D3'], masks['D3'], origin)
    return drawings


def check_airflow():
    spec = read('vfx/manifest.json')
    assert spec['frame_size'] == [120, 60] and spec['frame_ticks'] == [3] * 7
    assert spec['pivot_meaning'] == 'foot-origin' and spec['spawn_pose'] == 'D2'
    assert spec['spawn_tick'] == 0 and spec['world_locked'] is True
    assert len(spec['pivot']) == 2 and all(isinstance(n, int) for n in spec['pivot'])
    strip = rgba(OUT / 'vfx' / spec['file'])
    assert strip.size == (840, 60)
    a = np.asarray(strip)
    assert set(np.unique(a[..., 3])) == {0, 255}, 'Airflow semitransparent alpha'
    palette = {(230, 236, 238), (201, 204, 206), (142, 151, 156)}
    assert {tuple(c) for c in np.unique(a[a[..., 3] > 0, :3], axis=0)} == palette, 'Airflow palette'
    frames = [strip.crop((i * 120, 0, (i + 1) * 120, 60)) for i in range(7)]
    pixels = [int(np.count_nonzero(np.asarray(frame)[..., 3])) for frame in frames]
    assert pixels[-1] == 0 and all(n > 0 for n in pixels[:-1]), 'Airflow vanish sequence'
    assert pixels[1] > pixels[0] and all(a > b for a, b in zip(pixels[1:], pixels[2:])), 'Airflow expansion/fade sequence'
    assert spec['checks']['opaque_pixels'] == pixels
    with Image.open(OUT / 'airflow-sheet.png') as sheet:
        assert sheet.size == (3360, 272)
        for i, frame in enumerate(frames):
            enlarged = np.asarray(frame.resize((480, 240), Image.Resampling.NEAREST))
            mask = enlarged[..., 3] > 0
            mask[spec['pivot'][1] * 4, spec['pivot'][0] * 4 - 4:spec['pivot'][0] * 4 + 5] = False
            panel = np.asarray(sheet.crop((i * 480, 32, (i + 1) * 480, 272)).convert('RGB'))
            equal(panel[mask], enlarged[..., :3][mask], ('Airflow sheet pixels', i))
    return spec, frames


def check_pose_sheet(drawings, track, timing):
    spec = timing['visual']['pose_sheet']
    assert spec['frame_order'] == ORDER and spec['scale'] == 4 and spec['hair_target_px'] == [100, 40]
    records = {r['id']: r for r in track['frames']}
    assert np.allclose(spec['reference_weapon_offset_px'], track['fixed_offset_px'], rtol=0, atol=1e-9)
    assert spec['guide_x_px'] == round(100 + track['fixed_offset_px'][0])
    with Image.open(OUT / 'pose-sheet.png') as sheet:
        assert sheet.size == (9600, 760)
        for column, fid in enumerate(ORDER):
            centroid = np.asarray(records[fid]['hair_centroid_px'])
            shift = [round(v) for v in np.asarray(spec['hair_target_px']) - centroid]
            assert spec['frames'][fid]['translation_px'] == shift
            assert np.all(np.abs(centroid + shift - spec['hair_target_px']) <= .5)
            left, top, right, bottom = drawings[fid].getbbox()
            assert 0 <= left + shift[0] and right + shift[0] <= 200 and 0 <= top + shift[1] and bottom + shift[1] <= 190, (fid, 'Pose sheet clipped')
            expected = Image.new('RGBA', (200, 190))
            expected.alpha_composite(drawings[fid], tuple(shift))
            expected = np.asarray(expected.resize((800, 760), Image.Resampling.NEAREST))
            mask = expected[..., 3] > 0
            line = spec['guide_x_px'] * 4
            mask[24 * 4:175 * 4, line:line + 4] = False
            panel = np.asarray(sheet.crop((column * 800, 0, (column + 1) * 800, 760)).convert('RGB'))
            equal(panel[mask], expected[..., :3][mask], (fid, 'Pose sheet body pixels changed'))
            assert np.all(panel[24 * 4:175 * 4, line:line + 4] == [108, 143, 154]), (fid, 'Pose sheet guide missing')


def check_timelines(timing, origin, drawings, vfx, airflow):
    prior = read('timing.json', HERE / 'fix6')
    assert timing['physics'] == prior['physics'] and timing['clip_specifications'] == prior['clip_specifications'], 'Physics or timing specification changed'
    assert set(timing['clips']) == set(CLIPS)
    assert timing['vfx']['manifest'] == vfx
    assert timing['weapon_acceptance_failures'] == [] and timing['review_notes'] == {}, 'Visibility treated as acceptance failure'
    manifest = read('manifest.json', compose.ROOT / 'game/assets/characters/elias')
    clip = manifest['clips']['idle']
    w, h = clip['frame_size']
    idle = rgba(compose.ROOT / 'game/assets/characters/elias' / clip['sheet']).crop((0, 0, w, h))
    pivot = clip.get('pivot', manifest['character_canvas']['pivot'])
    drawings['idle0'] = Image.new('RGBA', (200, 175))
    drawings['idle0'].alpha_composite(idle, (100 - pivot[0], 158 - pivot[1]))
    for name, clip in timing['clips'].items():
        old = prior['clips'][name]
        ticks = clip['ticks']
        assert len(ticks) == CLIPS[name]
        assert {k: v for k, v in clip.items() if k not in ('ticks', 'files')} == {k: v for k, v in old.items() if k not in ('ticks', 'files')}, (name, 'Clip parameters changed')
        for tick, previous in zip(ticks, old['ticks']):
            allowed = {'particle_marker', 'vfx'}
            if tick['id'] == 'D3':
                allowed |= {'pose_lift_px', 'render_height_px'}
            assert {k: v for k, v in tick.items() if k not in allowed} == {k: v for k, v in previous.items() if k not in allowed}, (name, tick['tick'], 'fix6 timeline changed')
            lift = origin['frames'].get(tick['id'], {}).get('lift_px', 0.0)
            close(tick['pose_lift_px'], lift, (name, tick['tick'], 'Pose lift'))
            close(tick['render_height_px'], tick['height_px'] + lift, (name, tick['tick'], 'Render height'))
            assert 'particle_marker' not in tick
        spawn = timing['vfx']['spawns'][name]
        active = [tick for tick in ticks if tick['vfx'] is not None]
        if name == 'double_jump':
            first = next(t for t in ticks if t['id'] == 'D2')
            mask = np.asarray(drawings['D2'])[..., 3] > 0
            sole_y = int(np.nonzero(mask)[0].max())
            xs = np.nonzero(mask[sole_y])[0]
            sole = [(int(xs.min()) + int(xs.max())) / 2, sole_y + 1]
            world = [60 + round(first['slide_x_px']) + sole[0], 172 - round(first['render_height_px']) + sole[1]]
            at = [round(world[i] - vfx['pivot'][i]) for i in (0, 1)]
            assert spawn['spawn_clip_tick'] == first['tick'] and spawn['spawn_air_tick'] == first['air_tick']
            assert spawn['spawn_pose'] == 'D2' and spawn['spawn_pose_tick'] == 1 and spawn['world_locked'] is True
            assert spawn['sole_local_px'] == sole and spawn['world_position_px'] == world and spawn['render_top_left_px'] == at
            assert len(active) == spawn['duration_ticks'] == 21
            for age, tick in enumerate(active):
                effect = tick['vfx']
                assert tick['tick'] == first['tick'] + age and effect['age_ticks'] == age and effect['frame_index'] == age // 3
                assert effect['world_position_px'] == world and effect['render_top_left_px'] == at and effect['spawn_clip_tick'] == first['tick'], 'Airflow followed character'
        else:
            assert spawn is None and active == [], (name, 'Unexpected airflow')
        expected_files = [name + '.gif'] + (['double_jump_slow4.gif'] if name == 'double_jump' else [])
        assert [spec['file'] for spec in clip['files']] == expected_files
        for spec in clip['files']:
            factor = 4 if spec['file'].endswith('_slow4.gif') else 1
            assert spec['speed_divisor'] == factor and spec['tick_count'] == len(ticks)
            durations = [(round((i + 1) * 100 / 60) - round(i * 100 / 60)) * 10 * factor for i in range(len(ticks))]
            with Image.open(OUT / spec['file']) as gif:
                assert gif.n_frames == spec['stored_frames']
                elapsed, index = 0, 0
                for frame_index in range(gif.n_frames):
                    gif.seek(frame_index)
                    actual = gif.convert('RGB')
                    assert list(actual.size) == clip['output_size_px']
                    assert actual.getpixel((44, 662)) == (69, 80, 91), 'Ground line changed'
                    stop = elapsed + gif.info['duration']
                    while elapsed < stop:
                        assert index < len(ticks), (spec['file'], 'GIF has excess duration')
                        tick = ticks[index]
                        content = Image.new('RGBA', tuple(clip['canvas_art_size']))
                        effect = tick['vfx']
                        layers = []
                        if effect:
                            layers.append((airflow[effect['frame_index']], effect['render_top_left_px']))
                        layers.append((drawings[tick['id']], [60 + round(tick['slide_x_px']), 172 - round(tick['render_height_px'])]))
                        for sprite, at in layers:
                            if sprite.getbbox():
                                left, top, right, bottom = sprite.getbbox()
                                assert 0 <= at[0] + left and at[0] + right <= content.width and 0 <= at[1] + top and at[1] + bottom <= content.height, (spec['file'], tick['tick'], 'Body or airflow clipped')
                            content.alpha_composite(sprite, tuple(at))
                        expected = np.asarray(content.resize(actual.size, Image.Resampling.NEAREST))
                        mask = expected[..., 3] > 0
                        equal(np.asarray(actual)[mask], expected[..., :3][mask], (spec['file'], tick['tick'], 'Decoded body, weapon, or airflow pixels changed'))
                        # Below the two header lines, every pixel is either the
                        # fixed background/ground or saved art. This also rejects
                        # a leftover orange marker or old grey particle effect.
                        scene = np.empty((actual.height, actual.width, 3), dtype=np.uint8)
                        scene[:] = (38, 42, 50)
                        scene[662:664, 44:actual.width - 42] = (69, 80, 91)
                        scene[mask] = expected[..., :3][mask]
                        equal(np.asarray(actual)[80:], scene[80:], (spec['file'], tick['tick'], 'Unexpected preview particles or changed background'))
                        elapsed += durations[index]
                        index += 1
                    assert elapsed == stop, (spec['file'], 'GIF duration split a tick')
                assert index == len(ticks) and elapsed == spec['duration_ms'] == sum(durations), (spec['file'], 'GIF duration')
            print(f"{spec['file']}: {index} exact ticks, {elapsed} ms, all saved sprite/VFX pixels preserved and unclipped")
        if len(clip['files']) == 2:
            assert clip['files'][1]['duration_ms'] == 4 * clip['files'][0]['duration_ms']
    assert {path.name for path in OUT.glob('*.gif')} == {name for name in REQUIRED if name.endswith('.gif')}


def main():
    missing = [name for name in REQUIRED if not (OUT / name).is_file()]
    assert not missing, ('Missing fix7 outputs', missing)
    baseline = read('session-protected-inputs.json')
    assert baseline and any(p.startswith('game/') for p in baseline), 'Missing game protection baseline'
    changed = [p for p, digest in baseline.items() if not (compose.ROOT / p).is_file()
               or hashlib.sha256((compose.ROOT / p).read_bytes()).hexdigest() != digest]
    assert not changed, ('Protected inputs changed', changed)
    track, origin = read('back_track.json'), read('pose-origin.json')
    drawings = check_frames(track, origin)
    vfx, frames = check_airflow()
    timing = read('timing.json')
    check_pose_sheet(drawings, track, timing)
    check_timelines(timing, origin, drawings, vfx, frames)
    report = OUT / 'report.md'
    assert any(0x4E00 <= ord(c) <= 0x9FFF for c in report.read_text(encoding='utf-8')), 'Chinese report missing'
    print(f'Integrity passed: {len(baseline)} protected files; 11 unchanged bodies and one new D3; 12 fixed weapon anchors; 7 airflow frames; exact fix6 timelines and all four decoded GIFs. Visual design review remains separate.')


if __name__ == '__main__':
    main()
