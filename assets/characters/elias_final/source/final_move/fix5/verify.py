"""Read-only fix5 acceptance: sprite-gen Python -B fix5/verify.py."""
import contextlib
import hashlib
import io
import json
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent
HERE = OUT.parent
OLD = HERE / 'fix4'
NEW = {f'S{i}' for i in range(1, 7)} | {'D3'}
REUSED = {f'L{i}' for i in range(1, 6)} | {'D1', 'D2', 'D4', 'D5'}
ALL = NEW | REUSED
CLIPS = {'stand_jump': 71, 'stand_double_jump': 93, 'run_double_jump': 91}
sys.path.insert(0, str(HERE))
import compose_move as compose
import tone_correct as tone


def read(name, directory=OUT):
    return json.loads((directory / name).read_text(encoding='utf-8'))


def close(actual, expected, context):
    assert math.isclose(actual, expected, rel_tol=0, abs_tol=1e-9), (context, actual, expected)


def main():
    required = [f'{name}{suffix}.gif' for name in CLIPS for suffix in ('', '_slow4')]
    required += ['pose-sheet.png', 'timing.json', 'back_track.json',
                 'pose-origin.json', 'tone-validation.json', 'move_scale.json',
                 'session-protected-inputs.json']
    missing = [name for name in required if not (OUT / name).is_file()]
    assert not missing, ('Missing fix5 outputs', missing)
    baseline = read('session-protected-inputs.json')
    assert len(baseline) == 3605, ('Protected-file baseline changed', len(baseline))
    changed = [p for p, digest in baseline.items() if not (compose.ROOT / p).is_file()
               or hashlib.sha256((compose.ROOT / p).read_bytes()).hexdigest() != digest]
    assert not changed, ('Protected inputs changed', changed)
    for fid in REUSED | {'j1', 'j6'}:
        assert (OUT / 'frames' / f'{fid}.png').read_bytes() == (OLD / 'frames' / f'{fid}.png').read_bytes(), (fid, 'Reused frame changed')
    assert {p.stem for p in (OUT / 'frames').glob('*.png')} == ALL | {'j1', 'j6'}
    assert {p.stem for p in (OUT / 'normalized').glob('*.png')} == NEW
    expected_sources = {fid + suffix for fid in NEW for suffix in ('', '-body-pixel', '-body-corrected', '-material-labels')}
    assert {p.stem for p in (OUT / 'source').glob('*.png')} == expected_sources
    calibration = read('move_scale.json')
    assert set(calibration['frames']) == NEW
    track, origin, timing = read('back_track.json'), read('pose-origin.json'), read('timing.json')
    audit = read('tone-validation.json')
    records = {r['id']: r for r in track['frames']}
    old_records = {r['id']: r for r in read('back_track.json', OLD)['frames']}
    old_origin = read('pose-origin.json', OLD)
    old_audit = read('tone-validation.json', OLD)
    assert len(track['frames']) == 16 and set(records) == ALL
    assert set(origin['frames']) == ALL and set(audit['frames']) == ALL
    assert track['split']['v6/raw/stand_jump_body_c2.png']['components'] == 6
    assert records['D3']['source'] == 'v6/raw/dj_mid_body_c1.png' and records['D3']['source_frame'] == 2
    for i in range(1, 7):
        r = records[f'S{i}']
        assert r['source'] == 'v6/raw/stand_jump_body_c2.png' and r['source_frame'] == i
    assert not audit['mandatory_failures'] and not track['mandatory_failures']
    assert audit['target'] == old_audit['target']
    master = Image.open(HERE / 'back_tool_pixel.png').convert('RGBA')
    assert hashlib.sha256((HERE / 'back_tool_pixel.png').read_bytes()).hexdigest() == track['master']['sha256']
    drawings, warnings = {}, []
    for fid, r in records.items():
        source = (OUT if fid in NEW else OLD) / 'source'
        before = Image.open(source / f'{fid}-body-pixel.png').convert('RGBA')
        body = Image.open(source / f'{fid}-body-corrected.png').convert('RGBA')
        final = Image.open(OUT / 'frames' / f'{fid}.png').convert('RGBA')
        drawings[fid] = final
        labels = np.asarray(Image.open(source / f'{fid}-material-labels.png'))
        a, b = np.asarray(before), np.asarray(body)
        assert final.size == (200, 175) and final.getbbox()[3] == 158, fid
        assert np.array_equal(a[..., 3], b[..., 3]) and set(np.unique(b[..., 3])) == {0, 255}, fid
        assert np.array_equal(a[labels == 0], b[labels == 0]), (fid, 'Unlabelled body pixels changed')
        measured = tone.stats(body, labels) | tone.stats(body, labels, tone.HAIR)
        for key, name in (tone.NAMES | {6: tone.HAIR[6]}).items():
            for metric in (('p10', 'median') if key < 6 else ('p10', 'median', 'p90', 'mean')):
                assert abs(measured[name][metric] - audit['target'][name][metric]) <= 4 + 1e-9, (fid, name, metric)
        scarf = tone.distribution_errors(measured, audit['target'])[tone.NAMES[4]]
        assert scarf['palette_max'] <= .01 and abs(scarf['blue_red']) <= 1.5, (fid, 'Scarf tone')
        assert measured[tone.NAMES[1]]['std'] <= 16.5, (fid, 'Dark clothing variance')
        assert abs(r['body_calibration']['head_error_pct']) <= 2, (fid, 'Head scale')
        assert r['pixel_tool'] is not None, (fid, 'Missing back weapon')
        checked = dict(r)
        with contextlib.redirect_stdout(io.StringIO()):
            expected = compose.place_back_tool(master, body, checked, r['pixel_tool']['top_left'])
        assert expected.tobytes() == final.tobytes(), (fid, 'Saved composite differs')
        assert checked['visibility'] == r['visibility'] and not checked['visibility']['failures'], fid
        assert track['back_tool_positions'][fid] == r['pixel_tool']['top_left'], fid
        assert r['pixel_tool']['angle_degrees'] == 0 and r['pixel_tool']['scale'] == 1, fid
        if fid in REUSED:
            assert all(r[k] == v for k, v in old_records[fid].items()), (fid, 'Reused metadata changed')
            assert origin['frames'][fid] == old_origin['frames'][fid], (fid, 'Reused origin changed')
            assert audit['frames'][fid] == old_audit['frames'][fid], (fid, 'Reused tone audit changed')
        else:
            assert r['body_calibration'] == calibration['frames'][fid], fid
            error = (r['body_calibration']['head_after']['scale'] / calibration['reference']['target_scale'] - 1) * 100
            close(r['body_calibration']['head_error_pct'], error, (fid, 'Head error calculation'))
            hair_y, hair_x = np.nonzero(labels >= 6)
            centroid = np.array([hair_x.mean(), hair_y.mean()])
            assert np.allclose(r['hair_centroid_px'], centroid, rtol=0, atol=1e-9), fid
            shoulder, hip = np.array(r['shoulder']), np.array(r['hip'])
            angle = float(np.clip(math.degrees(math.atan2(shoulder[0] - hip[0], hip[1] - shoulder[1])), 0, 20))
            close(r['torso_angle_degrees'], angle, (fid, 'Torso lean'))
            theta = math.radians(angle)
            rotated = np.array([[math.cos(theta), -math.sin(theta)], [math.sin(theta), math.cos(theta)]]) @ [-21.1, 2.1]
            base = np.rint(centroid + rotated).astype(int)
            assert r['initial_top_left'] == base.tolist(), (fid, 'Idle hair rule')
            assert 0 <= r['slide_left_px'] <= 4 and max(map(abs, r['local_adjustment_px'])) <= 6, fid
            assert all(max(map(abs, t['adjustment'])) <= 6 for t in r['placement_attempts']), fid
            position = base - [r['slide_left_px'], 0] + r['local_adjustment_px']
            assert position.tolist() == r['pixel_tool']['top_left'], (fid, 'Placement bounds')
            tool = Image.new('RGBA', body.size)
            tool.alpha_composite(master, tuple(r['pixel_tool']['top_left']))
            scarf_occlusion = int(((np.asarray(tool)[..., 3] > 0) & (labels == 4)).sum())
            assert r['scarf_occluded_pixels'] == scarf_occlusion, (fid, 'Scarf occlusion')
            minimum = r['minimum_visible_pixels']
            assert minimum in (50, 100) and (minimum == 100 or scarf_occlusion > 0), (fid, 'Visibility exception')
            assert r['visibility']['visible_pixels'] >= minimum and r['visibility_target_met'], (fid, 'Visible weapon minimum')
            print(f"{fid}: weapon={r['pixel_tool']['top_left']}, visible={r['visibility']['visible_pixels']}, minimum={minimum}, scarf_occluded={scarf_occlusion}")
        hip = [(r['hip'][j] * r['body_calibration']['factor'] + r['body_offset_px'][j]) / track['source_px_per_art_px'] for j in (0, 1)]
        assert np.allclose(origin['frames'][fid]['hip_art_px'], hip, rtol=0, atol=1e-9), fid
        reference = origin['frames']['S2']['hip_art_px'][1] if fid.startswith('S') else old_origin['reference_hip_art_y']
        expected_lift = hip[1] - reference
        if fid in ('S1', 'S6'):
            expected_lift = 0.0
        elif fid == 'L5':
            expected_lift = min(expected_lift, 12.0)
        close(origin['frames'][fid]['lift_px'], expected_lift, (fid, 'Pose origin'))
        previous = audit['frames'][fid]['polish']['before']['isolated']
        isolated = tone.isolated_pixels(body)
        if isolated > previous:
            warnings.append(f'{fid}: isolated pixels {previous} -> {isolated} versus legacy tone baseline')
    manifest = json.loads((compose.ROOT / 'game/assets/characters/elias/manifest.json').read_text(encoding='utf-8'))
    idle_clip = manifest['clips']['idle']
    w, h = idle_clip['frame_size']
    idle = Image.open(compose.ROOT / 'game/assets/characters/elias' / idle_clip['sheet']).convert('RGBA').crop((0, 0, w, h))
    pivot = idle_clip.get('pivot', manifest['character_canvas']['pivot'])
    drawings['idle0'] = Image.new('RGBA', (200, 175))
    drawings['idle0'].alpha_composite(idle, (100 - pivot[0], 158 - pivot[1]))
    for fid in ('j1', 'j6'):
        drawings[fid] = Image.open(OUT / 'frames' / f'{fid}.png').convert('RGBA')
    with Image.open(OUT / 'pose-sheet.png') as sheet:
        assert sheet.size == (9600, 700), sheet.size
        for column, fid in enumerate(['idle0'] + [f'S{i}' for i in range(1, 7)] + [f'D{i}' for i in range(1, 6)]):
            sprite = np.asarray(drawings[fid].resize((800, 700), Image.Resampling.NEAREST))
            mask = sprite[..., 3] > 0
            panel = np.asarray(sheet.crop((column * 800, 0, (column + 1) * 800, 700)).convert('RGB'))
            assert np.array_equal(panel[mask], sprite[..., :3][mask]), (fid, 'Pose-sheet order or pixels differ')
    assert set(timing['clips']) == set(CLIPS)
    for key, value in {'tick_rate': 60, 'gravity_px_s2': 2522.725, 'jump_speed_px_s': 730.44,
                       'double_jump_speed_px_s': 595.51, 'apex_gravity_scale': .5,
                       'apex_hang_speed_px_s': 100, 'fall_long_drop_px': 180}.items():
        close(timing['physics'][key], value, key)
    for name, clip in timing['clips'].items():
        ticks = clip['ticks']
        stand, double = name.startswith('stand'), 'double' in name
        assert len(ticks) == CLIPS[name] and [t['tick'] for t in ticks] == list(range(1, len(ticks) + 1)), name
        assert [t['id'] for t in ticks[:12] + ticks[-12:]] == ['idle0'] * 24, name
        takeoff = [t for t in ticks if t['segment'] == 'jump_takeoff']
        assert [t['id'] for t in takeoff] == (['S1'] * 2 + ['S2'] * 3 if stand else ['j1'] * 2 + ['L1'] * 3), name
        assert [t['tick'] for t in takeoff] == list(range(13, 18)), name
        assert clip['segment_totals']['jump_rise'] == (12 if stand else 10), name
        land = [t for t in ticks if t['segment'] == 'jump_land']
        assert [t['id'] for t in land] == [ 'S6' if stand else 'j6'] * 5 and all(t['height_px'] == 0 for t in land), name
        falls = [t for t in ticks if t['segment'] in ('jump_fall', 'jump_fall_long')]
        assert set(t['id'] for t in falls) == ({'S5'} if stand else {'L4', 'L5'}), name
        if stand:
            assert all(t['height_px'] == 0 and t['vy_px_s'] == 0 and 'air_tick' not in t for t in takeoff[:2]), name
        air = [t for t in ticks if 'air_tick' in t]
        assert air[0]['id'] == ('S2' if stand else 'j1') and air[0]['impulse'] == 'jump', name
        assert [t['air_tick'] for t in air] == list(range(1, len(air) + 1)), name
        assert len(air) == clip['contact_air_tick'] == (63 if double else 41), name
        assert [t['impulse'] for t in air if t['impulse']] == (['jump', 'double_jump'] if double else ['jump']), name
        height, vy, apex, fall_count = 0.0, 0.0, 0.0, 0
        triggered = False
        for tick in air:
            if tick['impulse']:
                assert tick['impulse'] in ('jump', 'double_jump'), name
                vy = -730.44 if tick['impulse'] == 'jump' else -595.51
                triggered = tick['impulse'] == 'double_jump'
            close(tick['pre_gravity_vy_px_s'], vy, (name, tick['tick'], 'Pre-gravity velocity'))
            scale = 0 if tick['air_tick'] == 1 else (.5 if abs(vy) < 100 else 1)
            vy += 2522.725 * scale / 60
            close(tick['integrated_height_px'], height - vy / 60, (name, tick['tick'], 'Unclamped height'))
            height = max(0.0, height - vy / 60)
            close(tick['height_px'], height, (name, tick['tick'], 'Height'))
            close(tick.get('impact_vy_px_s', tick['vy_px_s']), vy, (name, tick['tick'], 'Velocity'))
            assert tick['gravity_scale'] == scale, (name, tick['tick'])
            apex = max(apex, height)
            if height == 0:
                assert tick['segment'] == 'jump_land', (name, tick['tick'])
            elif tick['air_tick'] <= (3 if stand else 5):
                assert tick['segment'] == 'jump_takeoff', (name, tick['tick'])
            elif tick['segment'] != 'double_jump':
                if vy < -100:
                    segment, fid = ('double_jump_rise', 'D5') if triggered else ('jump_rise', 'S3' if stand else 'L2')
                elif vy < 100:
                    segment, fid = ('double_jump_apex', 'D5') if triggered else ('jump_apex', 'S4' if stand else 'L3')
                else:
                    fall_count += 1
                    segment = 'jump_fall_long' if apex - height > 180 else 'jump_fall'
                    fid = 'S5' if stand else ('L4' if fall_count <= 6 and segment == 'jump_fall' else 'L5')
                assert (tick['segment'], tick['id']) == (segment, fid), (name, tick['tick'], 'Velocity state')
        assert height == 0, name
        kick = [t for t in ticks if t['segment'] == 'double_jump']
        if double:
            assert [t['id'] for t in kick] == ['D1'] * 2 + ['D2'] * 3 + ['D3'] * 3 + ['D4'] * 2 + ['D5'] * 2, name
            assert [t['tick'] for t in kick] == list(range(kick[0]['tick'], kick[0]['tick'] + 12)), name
            assert [t for t in ticks if t.get('particle_marker')] == [kick[2]], name
            trigger = next(t for t in air if t['impulse'] == 'double_jump')
            previous = air[trigger['air_tick'] - 2]
            assert previous['vy_px_s'] >= 0 and all(t['vy_px_s'] < 0 for t in air[:trigger['air_tick'] - 2]), name
            assert trigger == kick[0] and clip['double_trigger_after_air_tick'] == previous['air_tick'], name
        else:
            assert not kick and not any(t.get('particle_marker') for t in ticks), name
        speed = 0 if stand else manifest['physics_reference']['run_speed'] / 2
        close(clip['horizontal_speed_px_s'], speed, (name, 'Horizontal speed'))
        canvas = [320, 360] if stand else [720, 360]
        assert clip['canvas_art_size'] == canvas and clip['output_size_px'] == [v * 2 for v in canvas], name
        last_x = 0.0
        for tick in ticks:
            if 'air_tick' in tick:
                last_x = tick['air_tick'] * speed / 60
            close(tick['slide_x_px'], last_x, (name, tick['tick'], 'Horizontal position'))
            lift = origin['frames'].get(tick['id'], {}).get('lift_px', 0.0)
            close(tick['pose_lift_px'], lift, (name, tick['tick'], 'Render lift'))
            close(tick['render_height_px'], tick['height_px'] + lift, (name, tick['tick'], 'Render height'))
        assert len(clip['files']) == 2, name
        for factor, spec in zip((1, 4), clip['files']):
            assert spec['file'] == name + ('_slow4' if factor == 4 else '') + '.gif', name
            assert spec['speed_divisor'] == factor and spec['tick_count'] == len(ticks), name
            durations = [(round((i + 1) * 100 / 60) - round(i * 100 / 60)) * 10 * factor for i in range(len(ticks))]
            with Image.open(OUT / spec['file']) as gif:
                elapsed, tick_index = 0, 0
                assert gif.n_frames == spec['stored_frames'], spec['file']
                for i in range(gif.n_frames):
                    gif.seek(i)
                    frame = gif.convert('RGB')
                    assert list(frame.size) == clip['output_size_px'], spec['file']
                    assert frame.getpixel((44, 662)) == (69, 80, 91), spec['file']
                    stop = elapsed + gif.info['duration']
                    while elapsed < stop:
                        tick = ticks[tick_index]
                        sprite = drawings[tick['id']].resize((400, 350), Image.Resampling.NEAREST)
                        x = 2 * (60 + round(tick['slide_x_px']))
                        y = 2 * (172 - round(tick['render_height_px']))
                        left, top, right, bottom = sprite.getbbox()
                        assert 0 <= x + left and x + right <= frame.width and 0 <= y + top and y + bottom <= frame.height, (name, tick['tick'], 'Sprite clipped')
                        pixels, mask = np.asarray(sprite)[..., :3], np.asarray(sprite)[..., 3] > 0
                        assert np.array_equal(np.asarray(frame.crop((x, y, x + 400, y + 350)))[mask], pixels[mask]), (spec['file'], tick['tick'], 'Rendered sprite differs')
                        elapsed += durations[tick_index]
                        tick_index += 1
                    assert elapsed == stop, (spec['file'], 'GIF duration splits a tick')
                assert tick_index == len(ticks) and elapsed == spec['duration_ms'] == sum(durations), spec['file']
        assert clip['files'][1]['duration_ms'] == 4 * clip['files'][0]['duration_ms'], name
    assert not timing['weapon_acceptance_failures'] and not timing['review_notes']
    assert (OUT / 'report.md').is_file(), 'Missing fix5 output: report.md'
    report = (OUT / 'report.md').read_text(encoding='utf-8')
    assert any(0x4E00 <= ord(char) <= 0x9FFF for char in report), 'Chinese report missing'
    for warning in warnings:
        print('WARNING:', warning)
    print(f'Passed: {len(baseline)} protected files, 11 byte-identical reused images, 16 pose/tone/weapon checks, 3 physics timelines and all 6 decoded GIFs. Visual pose review remains separate.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
