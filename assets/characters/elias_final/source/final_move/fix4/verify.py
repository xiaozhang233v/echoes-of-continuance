"""Read-only acceptance check: sprite-gen Python -B fix4/verify.py.

L4/L5/D3 use the approved fixed positions and a 50-pixel visible minimum;
100 pixels is reported only for these frames. All attachment checks remain.
"""
import contextlib
import hashlib
import io
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent
HERE = OUT.parent
sys.path.insert(0, str(HERE))
import compose_move as compose
import tone_correct as tone


def read(name):
    return json.loads((OUT / name).read_text(encoding='utf-8'))


def main():
    required = ['jump_preview.gif', 'jump_preview_slow4.gif',
                'double_jump_preview.gif', 'double_jump_preview_slow4.gif',
                'pose-sheet.png', 'arc-strip.png', 'timing.json', 'report.md']
    assert all((OUT / name).is_file() for name in required)
    baseline = read('session-protected-inputs.json')
    changed = [p for p, digest in baseline.items() if not (compose.ROOT / p).is_file()
               or hashlib.sha256((compose.ROOT / p).read_bytes()).hexdigest() != digest]
    assert not changed, ('Protected inputs changed', changed)
    track, origin, timing = read('back_track.json'), read('pose-origin.json'), read('timing.json')
    audit = read('tone-validation.json')
    assert len(track['frames']) == 10 and all(s['components'] == 5 for s in track['split'].values())
    assert {r['id'] for r in track['frames']} == {f'{p}{i}' for p in 'LD' for i in range(1, 6)}
    assert not audit['mandatory_failures']
    master = Image.open(HERE / 'back_tool_pixel.png').convert('RGBA')
    assert hashlib.sha256((HERE / 'back_tool_pixel.png').read_bytes()).hexdigest() == track['master']['sha256']
    failures, warnings = [], []
    fixed_positions = {'L4': [88, 52], 'L5': [90, 46], 'D3': [80, 28]}
    for r in track['frames']:
        fid = r['id']
        before = Image.open(OUT / 'source' / f'{fid}-body-pixel.png').convert('RGBA')
        body = Image.open(OUT / 'source' / f'{fid}-body-corrected.png').convert('RGBA')
        final = Image.open(OUT / 'frames' / f'{fid}.png').convert('RGBA')
        labels = np.asarray(Image.open(OUT / 'source' / f'{fid}-material-labels.png'))
        a, b = np.asarray(before), np.asarray(body)
        assert final.size == (200, 175) and final.getbbox()[3] == 158
        assert np.array_equal(a[..., 3], b[..., 3]) and set(np.unique(b[..., 3])) == {0, 255}
        assert np.array_equal(a[labels == 0], b[labels == 0])
        measured = tone.stats(body, labels) | tone.stats(body, labels, tone.HAIR)
        for key, name in (tone.NAMES | {6: tone.HAIR[6]}).items():
            for metric in (('p10', 'median') if key < 6 else ('p10', 'median', 'p90', 'mean')):
                assert abs(measured[name][metric] - audit['target'][name][metric]) <= 4 + 1e-9, (fid, name, metric)
        scarf = tone.distribution_errors(measured, audit['target'])[tone.NAMES[4]]
        assert scarf['palette_max'] <= .01 and abs(scarf['blue_red']) <= 1.5
        assert measured[tone.NAMES[1]]['std'] <= 16.5
        assert abs(r['body_calibration']['head_error_pct']) <= 2
        if fid in fixed_positions:
            assert r['pixel_tool'] is not None, (fid, 'Approved back weapon missing')
            assert r['pixel_tool']['top_left'] == fixed_positions[fid]
            # L5 at the requested target has distance zero: the global nearest.
        else:
            assert 0 <= r['slide_left_px'] <= 4 and 0 <= r['torso_angle_degrees'] <= 20
            assert all(max(map(abs, t['adjustment'])) <= 3 for t in r['placement_attempts'])
        if r['pixel_tool'] is None:
            assert final.tobytes() == body.tobytes()
            assert len(r['placement_attempts']) == 49
            assert all(t['visibility']['failures'] for t in r['placement_attempts'])
            failures.append(f'{fid}: no valid weapon attachment in the permitted local window; body only')
        else:
            measured_record = dict(r)
            with contextlib.redirect_stdout(io.StringIO()):
                expected = compose.place_back_tool(master, body, measured_record, r['pixel_tool']['top_left'])
            assert expected.tobytes() == final.tobytes()
            assert measured_record['visibility'] == r['visibility']
            assert track['back_tool_positions'][fid] == r['pixel_tool']['top_left']
            if fid not in fixed_positions:
                assert max(map(abs, r['local_adjustment_px'])) <= 3
            assert r['pixel_tool']['angle_degrees'] == 0 and r['pixel_tool']['scale'] == 1
            minimum = 50 if fid in fixed_positions else 100
            visible = measured_record['visibility']['visible_pixels']
            if visible < minimum:
                failures.append(f'{fid}: visible weapon pixels {visible} < {minimum}')
            if fid in fixed_positions:
                print(f'{fid}: position={fixed_positions[fid]}, visible={visible}, minimum=50; >=100 reported only: {visible >= 100}')
        hip_y = (r['hip'][1] * r['body_calibration']['factor'] + r['body_offset_px'][1]) / track['source_px_per_art_px']
        expected_lift = hip_y - origin['reference_hip_art_y']
        if fid == 'L5':
            expected_lift = min(expected_lift, 12)
        assert math.isclose(origin['frames'][fid]['lift_px'], expected_lift, abs_tol=1e-9)
        previous = audit['frames'][fid]['polish']['before']['isolated']
        isolated = tone.isolated_pixels(body)
        if isolated > previous:
            warnings.append(f'{fid}: isolated pixels {previous} -> {isolated} versus legacy tone baseline')
    for fid in ('j1', 'j6'):
        assert (OUT / 'frames' / f'{fid}.png').read_bytes() == (HERE / 'pixel' / f'{fid}.png').read_bytes()
    for name, clip in timing['clips'].items():
        ticks = clip['ticks']
        assert [t['tick'] for t in ticks] == list(range(1, len(ticks) + 1))
        assert [t['id'] for t in ticks[:12] + ticks[-12:]] == ['idle0'] * 24
        assert not {'j3', 'j4', 'j5', 'd1', 'd3'} & {t['id'] for t in ticks}
        height, vy = 0., 0.
        for tick in (t for t in ticks if 'air_tick' in t):
            if tick['impulse']:
                vy = -730.44 if tick['impulse'] == 'jump' else -595.51
            scale = 0 if tick['air_tick'] == 1 else (.5 if abs(vy) < 100 else 1)
            vy += 2522.725 * scale / 60
            height = max(0., height - vy / 60)
            assert math.isclose(tick['height_px'], height, abs_tol=1e-9)
            assert math.isclose(tick.get('impact_vy_px_s', tick['vy_px_s']), vy, abs_tol=1e-9)
            assert tick['gravity_scale'] == scale
        assert height == 0 and clip['contact_air_tick'] == (41 if name == 'jump' else 63)
        assert clip['segment_totals']['jump_land'] == 5
        assert [t['id'] for t in ticks if t['segment'] == 'jump_takeoff'] == ['j1'] * 2 + ['L1'] * 3
        if name == 'double_jump':
            kick = [t for t in ticks if t['segment'] == 'double_jump']
            assert [t['id'] for t in kick] == ['D1'] * 2 + ['D2'] * 3 + ['D3'] * 3 + ['D4'] * 2 + ['D5'] * 2
            assert [t for t in ticks if t.get('particle_marker')] == [kick[2]]
        for spec in clip['files']:
            with Image.open(OUT / spec['file']) as gif:
                elapsed = 0
                for i in range(gif.n_frames):
                    gif.seek(i)
                    frame = gif.convert('RGB')
                    assert frame.size == (640, 720)
                    assert frame.getpixel((44, 662)) == (69, 80, 91)
                    elapsed += gif.info['duration']
                assert elapsed == spec['duration_ms']
        assert clip['files'][1]['duration_ms'] == 4 * clip['files'][0]['duration_ms']
    print(f'Integrity, tone, head scale, origin, physics, timing, GIF and {len(baseline)} protected-file checks passed.')
    for warning in warnings:
        print('WARNING:', warning)
    for failure in failures:
        print('FAIL:', failure)
    assert not track['mandatory_failures'] and not timing['weapon_acceptance_failures']
    assert not timing['review_notes']
    print(f'Numerical artwork acceptance: {len(failures)} failures; preview only.')
    return bool(failures)


if __name__ == '__main__':
    sys.exit(main())
