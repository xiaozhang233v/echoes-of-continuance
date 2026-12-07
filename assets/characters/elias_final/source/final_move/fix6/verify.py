"""Read-only fix6 acceptance: sprite-gen Python -B fix6/verify.py."""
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
NEW = {f'L{i}' for i in range(1, 6)}
REUSED = {f'D{i}' for i in range(1, 6)}
ALL = NEW | REUSED
CLIPS = {'stand_jump': 69, 'run_jump': 69, 'double_jump': 91}
sys.path.insert(0, str(HERE))
import compose_move as compose
import tone_correct as tone


def read(name, directory=OUT):
    return json.loads((directory / name).read_text(encoding='utf-8'))


def close(actual, expected, context):
    assert math.isclose(actual, expected, rel_tol=0, abs_tol=1e-9), (context, actual, expected)


def main():
    required = [f'{name}{suffix}.gif' for name in CLIPS for suffix in ('', '_slow4')]
    required += ['pose-sheet.png', 'timing.json', 'back_track.json', 'pose-origin.json',
                 'tone-validation.json', 'move_scale.json', 'session-protected-inputs.json', 'report.md']
    assert all((OUT / name).is_file() for name in required), 'Missing fix6 outputs'
    baseline = read('session-protected-inputs.json')
    assert baseline and any(p.startswith('game/') for p in baseline), 'Missing game protection baseline'
    changed = [p for p, digest in baseline.items() if not (compose.ROOT / p).is_file()
               or hashlib.sha256((compose.ROOT / p).read_bytes()).hexdigest() != digest]
    assert not changed, ('Protected inputs changed', changed)
    for fid in REUSED | {'j1', 'j6'}:
        directory = HERE / 'fix5' if fid == 'D3' else OLD
        assert (OUT / 'frames' / f'{fid}.png').read_bytes() == (directory / 'frames' / f'{fid}.png').read_bytes(), (fid, 'Reused frame changed')
    assert {p.stem for p in (OUT / 'frames').glob('*.png')} == ALL | {'j1', 'j6'}
    assert {p.stem for p in (OUT / 'normalized').glob('*.png')} == NEW
    expected_sources = {fid + suffix for fid in NEW for suffix in ('', '-body-pixel', '-body-corrected', '-material-labels')}
    assert {p.stem for p in (OUT / 'source').glob('*.png')} == expected_sources
    calibration = read('move_scale.json')
    assert set(calibration['frames']) == NEW
    track, origin, timing = read('back_track.json'), read('pose-origin.json'), read('timing.json')
    audit = read('tone-validation.json')
    records = {r['id']: r for r in track['frames']}
    old_track, old_origin = read('back_track.json', OLD), read('pose-origin.json', OLD)
    old_records = {r['id']: r for r in old_track['frames']}
    assert len(track['frames']) == 10 and set(records) == ALL
    assert set(origin['frames']) == ALL and set(audit['frames']) == ALL
    assert track['split']['v9/raw/leap_narrow_body_c2.png']['components'] == 5
    assert not audit['mandatory_failures']
    assert audit['target'] == read('tone-validation.json', OLD)['target']
    close(origin['reference_hip_art_y'], old_origin['reference_hip_art_y'], 'Fixed fix4 hip baseline')
    master = Image.open(HERE / 'back_tool_pixel.png').convert('RGBA')
    assert hashlib.sha256((HERE / 'back_tool_pixel.png').read_bytes()).hexdigest() == track['master']['sha256']
    raw = np.array(Image.open(HERE / 'v9/raw/leap_narrow_body_c2.png').convert('RGBA'))
    rgb = raw[..., :3].astype(int)
    raw[(np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1] > 60) & (rgb[..., 0] > 100) & (rgb[..., 2] > 100)] = 0
    drawings, warnings, failures = {}, [], []
    for fid, r in records.items():
        directory = OUT if fid in NEW else (HERE / 'fix5' if fid == 'D3' else OLD)
        source = directory / 'source'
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
        minimum = 50 if fid in ('L4', 'L5') else 100
        visible = r['visibility']['visible_pixels']
        assert r['visibility_target_met'] == (visible >= minimum), (fid, 'Visibility acceptance metadata')
        if visible < minimum:
            failures.append(dict(id=fid, check=f'visible_pixels_at_least_{minimum}', actual=visible, required=minimum))
        if fid in REUSED:
            prior = next(row for row in read('back_track.json', directory)['frames'] if row['id'] == fid)
            assert all(r[k] == value for k, value in prior.items()), (fid, 'Reused metadata changed')
            assert origin['frames'][fid] == read('pose-origin.json', directory)['frames'][fid], (fid, 'Reused origin changed')
            assert audit['frames'][fid] == read('tone-validation.json', directory)['frames'][fid], (fid, 'Reused tone audit changed')
        else:
            assert r['source'] == 'v9/raw/leap_narrow_body_c2.png' and r['source_frame'] == int(fid[1:]), fid
            source_body = np.asarray(Image.open(source / f'{fid}.png').convert('RGBA'))
            x, y = r['body_crop_origin']
            h, w = source_body.shape[:2]
            assert np.array_equal(source_body, raw[y:y + h, x:x + w]), (fid, 'Source crop differs from selected raw artwork')
            assert r['body_calibration'] == calibration['frames'][fid], fid
            error = (r['body_calibration']['head_after']['scale'] / calibration['reference']['target_scale'] - 1) * 100
            close(r['body_calibration']['head_error_pct'], error, (fid, 'Head error calculation'))
            base = old_records[fid]['pixel_tool']['top_left']
            assert r['initial_top_left'] == base and r['slide_left_px'] == 0, (fid, 'Must start at fix4 position')
            assert r['placement_attempts'][0]['top_left'] == base, (fid, 'First attachment attempt')
            adjustment = [r['pixel_tool']['top_left'][i] - base[i] for i in (0, 1)]
            assert r['local_adjustment_px'] == adjustment and max(map(abs, adjustment)) <= 3, (fid, 'Placement bounds')
            assert all(max(map(abs, attempt['adjustment'])) <= 3 for attempt in r['placement_attempts']), fid
            base_record = dict(r)
            try:
                with contextlib.redirect_stdout(io.StringIO()):
                    compose.place_back_tool(master, body, base_record, base)
            except AssertionError:
                assert base_record['visibility']['failures'], (fid, 'Repair requires failed attachment')
            else:
                assert r['pixel_tool']['top_left'] == base, (fid, 'Valid fix4 attachment must not move')
            print(f"{fid}: weapon={r['pixel_tool']['top_left']}, adjustment={adjustment}, visible={r['visibility']['visible_pixels']}, minimum={minimum}")
        hip = [(r['hip'][i] * r['body_calibration']['factor'] + r['body_offset_px'][i]) / track['source_px_per_art_px'] for i in (0, 1)]
        assert np.allclose(origin['frames'][fid]['hip_art_px'], hip, rtol=0, atol=1e-9), fid
        expected_lift = hip[1] - old_origin['reference_hip_art_y']
        if fid == 'L1':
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
        assert sheet.size == (8800, 700), sheet.size
        for column, fid in enumerate(['idle0'] + [f'L{i}' for i in range(1, 6)] + [f'D{i}' for i in range(1, 6)]):
            sprite = np.asarray(drawings[fid].resize((800, 700), Image.Resampling.NEAREST))
            mask = sprite[..., 3] > 0
            panel = np.asarray(sheet.crop((column * 800, 0, (column + 1) * 800, 700)).convert('RGB'))
            assert np.array_equal(panel[mask], sprite[..., :3][mask]), (fid, 'Pose-sheet order or pixels differ')
    assert set(timing['clips']) == set(CLIPS)
    previous_timing = read('timing.json', OLD)
    for key in ('tick_rate', 'gravity_px_s2', 'jump_speed_px_s', 'double_jump_speed_px_s',
                'apex_gravity_scale', 'apex_hang_speed_px_s', 'fall_long_drop_px'):
        close(timing['physics'][key], previous_timing['physics'][key], key)
    visual_fields = {'slide_x_px', 'pose_lift_px', 'render_height_px'}
    for name, clip in timing['clips'].items():
        ticks = clip['ticks']
        stand, double = name == 'stand_jump', name == 'double_jump'
        prior = previous_timing['clips']['double_jump' if double else 'jump']
        assert len(ticks) == CLIPS[name] and clip['segment_totals'] == prior['segment_totals'], name
        assert [{k: v for k, v in t.items() if k not in visual_fields} for t in ticks] == [
            {k: v for k, v in t.items() if k not in visual_fields} for t in prior['ticks']], (name, 'fix4 physics/state/tick data changed')
        air = [t for t in ticks if 'air_tick' in t]
        assert len(air) == clip['contact_air_tick'] == (63 if double else 41), name
        height, vy = 0.0, 0.0
        for tick in air:
            if tick['impulse']:
                vy = -730.44 if tick['impulse'] == 'jump' else -595.51
            close(tick['pre_gravity_vy_px_s'], vy, (name, tick['tick'], 'Pre-gravity velocity'))
            scale = 0 if tick['air_tick'] == 1 else (.5 if abs(vy) < 100 else 1)
            vy += 2522.725 * scale / 60
            height = max(0.0, height - vy / 60)
            close(tick['height_px'], height, (name, tick['tick'], 'Height'))
            close(tick.get('impact_vy_px_s', tick['vy_px_s']), vy, (name, tick['tick'], 'Velocity'))
            assert tick['gravity_scale'] == scale, (name, tick['tick'])
        assert height == 0, name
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
                        x, y = 2 * (60 + round(tick['slide_x_px'])), 2 * (172 - round(tick['render_height_px']))
                        left, top, right, bottom = sprite.getbbox()
                        assert 0 <= x + left and x + right <= frame.width and 0 <= y + top and y + bottom <= frame.height, (name, tick['tick'], 'Sprite clipped')
                        pixels, mask = np.asarray(sprite)[..., :3], np.asarray(sprite)[..., 3] > 0
                        assert np.array_equal(np.asarray(frame.crop((x, y, x + 400, y + 350)))[mask], pixels[mask]), (spec['file'], tick['tick'], 'Rendered sprite differs')
                        elapsed += durations[tick_index]
                        tick_index += 1
                    assert elapsed == stop, (spec['file'], 'GIF duration splits a tick')
                assert tick_index == len(ticks) and elapsed == spec['duration_ms'] == sum(durations), spec['file']
        assert clip['files'][1]['duration_ms'] == 4 * clip['files'][0]['duration_ms'], name
    assert track['mandatory_failures'] == failures and timing['weapon_acceptance_failures'] == failures
    expected_notes = {item['id']: f"TOOL VISIBLE < {item['required']}" for item in failures}
    assert timing['review_notes'] == expected_notes, 'Unreported or incorrect artwork acceptance warnings'
    assert any(0x4E00 <= ord(c) <= 0x9FFF for c in (OUT / 'report.md').read_text(encoding='utf-8')), 'Chinese report missing'
    for warning in warnings:
        print('WARNING:', warning)
    print(f'Integrity passed: {len(baseline)} protected files, 7 byte-identical reused images, 10 pose/tone/weapon-connection checks, exact fix4 timelines and all 6 decoded GIFs. Visual pose review remains separate.')
    for failure in failures:
        print('ARTWORK ACCEPTANCE FAIL:', failure)
    print(f'Numerical artwork acceptance: {len(failures)} failures; original thresholds retained.')
    return bool(failures)


if __name__ == '__main__':
    sys.exit(main())
