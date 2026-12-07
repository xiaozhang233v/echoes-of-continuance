"""Offline, pixel-only movement previews; run with sprite-gen's Python -B.

New drawings are 200x175 RGBA, pivot (100,158), from compose_move.py.
Read existing idle/run sheets without rebuilding or modifying game assets.
"""
import json
import hashlib
import math
import sys
from copy import deepcopy
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
GAME = ROOT / 'game/assets/characters/elias'
BG = (38, 42, 50)
GROUND = (69, 80, 91)
TEXT = (215, 221, 228)
FPS = 60
PIVOT = (100, 158)
IDS = ([f'rs{i}' for i in range(1, 4)] + [f'st{i}' for i in range(1, 4)]
       + [f'j{i}' for i in range(1, 7)] + [f'd{i}' for i in range(1, 4)])
AIR_IDS = [f'j{i}' for i in range(2, 6)] + [f'd{i}' for i in range(1, 4)]
RUN_PHASE = 5  # Preserve v1's run-entry phase and unchanged rs3 transition.


def trajectory(speed, gravity, ticks, *, height=0.0):
    """Sample one analytic ballistic arc after each 60 Hz tick."""
    return [max(0.0, height + speed * (tick / FPS) - gravity * (tick / FPS)**2 / 2)
            for tick in range(1, ticks + 1)]


def physics(manifest):
    # A constant-gravity parabola satisfying both requested dimensions. The
    # game's apex hang is not mixed into this offline, 41-tick preview arc.
    flight_ticks, apex = 41, 114.0
    duration = flight_ticks / FPS
    gravity = 8 * apex / duration**2
    speed = gravity * duration / 2
    single = trajectory(speed, gravity, flight_ticks)
    assert len(single) == 41 and abs(max(single) - apex) < 0.1
    assert abs(single[-1]) < 1e-8
    assert np.allclose(np.diff([0.0] + single, n=2), -gravity / FPS**2)
    trigger = 20  # j2 2 + j3 16 + j4 2; just before the 20.5-tick apex.
    height = single[trigger - 1]
    second_ticks = 3 + 3 + 10 + 6 + 14
    second_duration = second_ticks / FPS
    second_speed = gravity * second_duration / 2 - height / second_duration
    second = trajectory(second_speed, gravity, second_ticks, height=height)
    double = single[:trigger] + second
    assert speed - gravity * trigger / FPS > 0
    assert second_speed > 0 and len(double) == 56
    assert abs(double[-1]) < 1e-8
    assert np.allclose(np.diff([height] + second, n=2), -gravity / FPS**2)
    return single, double, {
        'tick_rate': FPS,
        'method': 'Analytic constant-gravity parabola; preview-only parameters fitted to 41 ticks and 114 px. No game settings changed.',
        'gravity_px_s2': gravity,
        'jump_speed_px_s': speed,
        'single_flight_ticks': len(single),
        'single_apex_px': apex,
        'single_sampled_apex_px': max(single),
        'single_phase_note': 'j2-j5 holds total 39 ticks; j6 starts with the final two flight ticks, then remains grounded for three ticks. Analytic apex occurs at tick 20.5; nearest-tick height rounds to 114 px.',
        'double_trigger_air_tick': trigger,
        'preview_double_speed_px_s': second_speed,
        'preview_second_apex_tick': second_speed / gravity * FPS,
        'preview_double_flight_ticks': len(double),
        'preview_double_apex_px': max(double),
        'double_phase_note': 'j4 holds two ticks before the first apex. Second impulse at air tick 20 preserves height continuity, uses the same gravity, and lands after d1 3, d2 3, d3 10, j4 6, j5 14 ticks. d3 spans the second apex; j6 then holds on the ground for five ticks.',
        'source': 'CODEX_TASK_move-compose-v4-2026-11-04.md',
    }


def load_drawings(manifest):
    drawings = {}
    for fid in IDS:
        image = Image.open(HERE / 'pixel' / f'{fid}.png').convert('RGBA')
        assert image.size == (200, 175), (fid, image.size)
        drawings[fid] = image
    for clip_name in ('idle', 'run'):
        clip = manifest['clips'][clip_name]
        sheet = Image.open(GAME / clip['sheet']).convert('RGBA')
        width, height = clip['frame_size']
        assert sheet.size == (width * len(clip['frames']), height)
        pivot = clip.get('pivot', manifest['character_canvas']['pivot'])
        for index in range(len(clip['frames'])):
            image = sheet.crop((index * width, 0, (index + 1) * width, height))
            frame = Image.new('RGBA', (200, 175))
            frame.alpha_composite(image, (PIVOT[0] - pivot[0], PIVOT[1] - pivot[1]))
            drawings[f'{clip_name}{index}'] = frame
    return drawings


def timeline(manifest, single, double):
    run = [('idle0', 12)] + [(f'rs{i}', 3) for i in range(1, 4)]
    run_rows = manifest['clips']['run']['frames']
    run_order = [(RUN_PHASE + i) % len(run_rows) for i in range(len(run_rows))]
    assert sorted(run_order) == list(range(len(run_rows)))
    run += [(f'run{i}', int(run_rows[i]['ticks'])) for i in run_order]
    run += [('st1', 3), ('st2', 2), ('st3', 2), ('idle0', 12)]
    jump = [('idle0', 12), ('j1', 3), ('j2', 2), ('j3', 16), ('j4', 9), ('j5', 12), ('j6', 5), ('idle0', 12)]
    double_jump = [('idle0', 12), ('j1', 3), ('j2', 2), ('j3', 16), ('j4', 2),
                   ('d1', 3), ('d2', 3), ('d3', 10), ('j4', 6), ('j5', 14), ('j6', 5), ('idle0', 12)]
    clips = {}
    for name, sequence, arc in [('run_stop', run, []), ('jump', jump, single), ('double_jump', double_jump, double)]:
        rows = []
        air_tick = None
        skid_tick = 0
        for fid, ticks in sequence:
            if fid == 'j2':
                air_tick = 0
            for _ in range(ticks):
                y = arc[air_tick] if air_tick is not None and air_tick < len(arc) else 0.0
                if name == 'run_stop' and fid.startswith('st'):
                    skid_tick += 1
                skid_phase = skid_tick / 7
                x = 12 * (2 * skid_phase - skid_phase**2)
                rows.append({'id': fid, 'height_px': y, 'slide_x_px': x})
                if air_tick is not None:
                    air_tick += 1
        clips[name] = {'sequence': [{'id': fid, 'ticks': ticks} for fid, ticks in sequence], 'ticks': rows}
    assert len(clips['run_stop']['ticks']) == 40 + manifest['clips']['run']['ticks']
    assert len(clips['jump']['ticks']) == 71
    assert len(clips['double_jump']['ticks']) == 88
    assert [(r['id'], r['ticks']) for r in clips['double_jump']['sequence'][5:10]] == [
        ('d1', 3), ('d2', 3), ('d3', 10), ('j4', 6), ('j5', 14)]
    assert all(not t['id'].startswith('f') for clip in clips.values() for t in clip['ticks'])
    assert all(t['height_px'] == 0 for t in clips['double_jump']['ticks'] if t['id'] == 'j6')
    skid = [t['slide_x_px'] for t in clips['run_stop']['ticks'] if t['id'].startswith('st')]
    speeds = np.diff([0.0] + skid)
    assert len(skid) == 7 and skid[-1] == 12
    assert np.all(speeds > 0) and np.all(np.diff(speeds) < 0)
    assert clips['run_stop']['ticks'][-1]['slide_x_px'] == 12
    return clips


def pose_origins(clips, track=None):
    """Keep the pelvis on the physical arc while knees/feet change pose.

    Saved pixel assets remain sole-aligned. Only whole-image placement changes
    in the airborne preview; the artwork and its leg angles are untouched.
    """
    if track is None:
        track = json.loads((HERE / 'back_track.json').read_text(encoding='utf-8'))
    density = track['source_px_per_art_px']
    hips = {}
    for row in track['frames']:
        factor = row['body_calibration']['factor']
        offset = row['body_offset_px']
        dy = (row.get('head_adjustment') or {}).get('dy_px', 0)
        hips[row['id']] = [(row['hip'][0] * factor + offset[0]) / density,
                           (row['hip'][1] * factor + offset[1] + dy) / density]
    reference = hips['j2'][1]
    origins = {fid: {'hip_art_px': hips[fid], 'lift_px': hips[fid][1] - reference}
               for fid in AIR_IDS + ['j6']}
    for clip in clips.values():
        for tick in clip['ticks']:
            fid, height = tick['id'], tick['height_px']
            lift = origins[fid]['lift_px'] if fid in AIR_IDS else 0.0
            near_contact = fid in ('j5', 'j6') and height < 24
            if fid in ('j5', 'j6'):
                # Both descent and landing drawings must meet the floor.
                # Fade their pelvis correction continuously over the final
                # 24 px; otherwise the last j5 floats above grounded j6.
                lift = origins[fid]['lift_px'] * min(1.0, height / 24)
            effective_height = max(0.0, height + lift)
            tick['pose_lift_px'] = effective_height - height
            tick['render_height_px'] = effective_height
            if fid in AIR_IDS and effective_height > 0 and not near_contact:
                # In source coordinates every airborne hip now rides j2's
                # root, up to final nearest-pixel translation (<= 0.5 px).
                error = hips[fid][1] - effective_height - (reference - height)
                assert abs(error) < 1e-8, (fid, error)
                tick['pelvis_world_y_px'] = 330 - PIVOT[1] + hips[fid][1] - round(effective_height)
                expected = 330 - PIVOT[1] + reference - height
                assert abs(tick['pelvis_world_y_px'] - expected) <= 0.5 + 1e-8
            if fid not in AIR_IDS and fid != 'j6':
                assert tick['pose_lift_px'] == 0
            if height == 0 and fid in ('j5', 'j6'):
                assert effective_height == 0
    return {
        'method': 'Whole pixel image translation only; saved sole-aligned frames are unchanged.',
        'reference_frame': 'j2', 'reference_hip_art_y': reference,
        'coordinate_note': 'hip * body_calibration.factor + body_offset_px, divided by source density; grounded hip additionally follows head_path dy. Pixel sampler registration can differ by <=1 px.',
        'air_frames': AIR_IDS, 'frames': origins,
        'landing_note': 'j5 and j6 origin lifts fade continuously with remaining flight height over the final 24 px, reaching zero on contact. Strict pelvis-arc matching applies above this contact-preparation interval; saved poses and feet remain unchanged.',
        'maximum_rounding_error_px': 0.5,
    }


def render_frame(drawing, height, title, slide_x=0.0, *, pixel_text=False, canvas_width=320,
                 vfx=None):
    frame = Image.new('RGB', (canvas_width, 360), BG)
    draw = ImageDraw.Draw(frame)
    if pixel_text:
        draw.fontmode = '1'
    draw.line((22, 331, canvas_width - 22, 331), fill=GROUND)
    draw.text((12, 12), title, fill=TEXT)
    if vfx is not None:
        image, at = vfx
        frame.paste(image, tuple(at), image)
    frame.paste(drawing, (160 - PIVOT[0] + round(slide_x), 330 - PIVOT[1] - round(height)), drawing)
    return frame.resize((canvas_width * 2, 720), Image.Resampling.NEAREST)


def save_gif(name, frames, factor=1, output_dir=None):
    # One shared lossless palette per clip. No dither or color alteration.
    colors = set()
    for frame in frames:
        values = frame.getcolors(256)
        assert values is not None, 'Unexpected non-pixel image (>256 colors)'
        colors.update(color for _, color in values)
    assert len(colors) <= 256, len(colors)
    ordered = sorted(colors)
    values = [value for color in ordered for value in color]
    values += [0] * (768 - len(values))
    # Pillow's nearest-palette lookup can merge close colors even when both
    # occur verbatim in the palette. Exact RGB indexing preserves every pixel.
    lookup = np.zeros(1 << 24, dtype=np.uint8)
    for index, (red, green, blue) in enumerate(ordered):
        lookup[(red << 16) | (green << 8) | blue] = index
    encoded = []
    for frame in frames:
        rgb = np.asarray(frame, dtype=np.uint32)
        indices = lookup[(rgb[..., 0] << 16) | (rgb[..., 1] << 8) | rgb[..., 2]]
        indexed = Image.fromarray(indices, mode='P')
        indexed.putpalette(values)
        encoded.append(indexed)
    for before, after in zip(frames, encoded):
        assert before.tobytes() == after.convert('RGB').tobytes()
    # GIF resolution is 10 ms; cumulative rounding prevents long-term drift.
    durations = [(round((i + 1) * 100 / FPS) - round(i * 100 / FPS)) * 10 * factor
                 for i in range(len(frames))]
    path = (HERE if output_dir is None else output_dir) / f'{name}.gif'
    encoded[0].save(path, save_all=True, append_images=encoded[1:], duration=durations,
                    loop=0, optimize=False, disposal=2)
    # Pillow may coalesce identical tick frames; expand their durations for an
    # exact round-trip pixel check and verify cumulative timing separately.
    with Image.open(path) as reread:
        elapsed = 0
        for index in range(reread.n_frames):
            reread.seek(index)
            delay = reread.info['duration']
            tick = 0
            boundary = 0
            while boundary < elapsed:
                boundary += durations[tick]
                tick += 1
            assert reread.convert('RGB').tobytes() == frames[tick].tobytes()
            assert reread.convert('RGB').getpixel((0, 719)) == BG
            elapsed += delay
        assert elapsed == sum(durations)
        stored_frames = reread.n_frames
    return {'file': path.name, 'duration_ms': sum(durations), 'stored_frames': stored_frames,
            'tick_count': len(frames), 'speed_divisor': factor}


def sheet(drawings):
    groups = [IDS[:3], IDS[3:6], IDS[6:12], IDS[12:]]
    result = Image.new('RGB', (7 * 400, 4 * 350), BG)
    draw = ImageDraw.Draw(result)
    for row, group in enumerate(groups):
        for column, fid in enumerate(['idle0'] + group):
            image = drawings[fid].resize((400, 350), Image.Resampling.NEAREST)
            at = (column * 400, row * 350)
            result.paste(image, at, image)
            draw.text((at[0] + 12, at[1] + 12), 'idle (game)' if fid == 'idle0' else fid, fill=TEXT)
            draw.line((at[0] + 10, at[1] + 316, at[0] + 390, at[1] + 316), fill=GROUND)
    result.save(HERE / 'move-sheet.png')


def inspection_sheets(drawings, clips, manifest):
    run_count = len(manifest['clips']['run']['frames'])
    ids = ['rs3', f'run{RUN_PHASE}', f'run{(RUN_PHASE - 1) % run_count}', 'st1']
    result = Image.new('RGB', (4 * 400, 350), BG)
    draw = ImageDraw.Draw(result)
    for index, fid in enumerate(ids):
        image = drawings[fid].resize((400, 350), Image.Resampling.NEAREST)
        result.paste(image, (index * 400, 0), image)
        draw.text((index * 400 + 12, 12), fid, fill=TEXT)
        draw.line((index * 400 + 10, 316, index * 400 + 390, 316), fill=GROUND)
    result.save(HERE / 'transition-check.png')
    result = Image.new('RGB', (8 * 240, math.ceil(run_count / 8) * 300), BG)
    draw = ImageDraw.Draw(result)
    for index in range(run_count):
        image = drawings[f'run{index}'].crop((40, 30, 160, 175)).resize((240, 290), Image.Resampling.NEAREST)
        x, y = index % 8 * 240, index // 8 * 300
        result.paste(image, (x, y + 10), image)
        draw.text((x + 8, y + 8), f'run{index}' + ('  START' if index == RUN_PHASE else ''), fill=TEXT)
    result.save(HERE / 'run-phase-check.png')
    result = Image.new('RGB', (6 * 640, 2 * 720), BG)
    selections = [('jump', [('j2', 0), ('j3', 8), ('j4', 8), ('j5', 0), ('j5', 11), ('j6', 0)]),
                  ('double_jump', [('j4', 1), ('d1', 0), ('d2', 0), ('d3', 9), ('j4', 2), ('j5', 0)])]
    for row, (name, choices) in enumerate(selections):
        for column, (fid, offset) in enumerate(choices):
            samples = [t for t in clips[name]['ticks'] if t['id'] == fid]
            tick = samples[offset]
            label = (f"{name} {fid} | h={tick['height_px']:.1f}"
                     f" | pose lift={tick['pose_lift_px']:+.1f}")
            frame = render_frame(drawings[fid], tick['render_height_px'], label)
            result.paste(frame, (column * 640, row * 720))
    result.save(HERE / 'jump-motion-check.png')
    pairs = [('jump', 'j4', 'j5'), ('jump', 'j5', 'j6'),
             ('double_jump', 'j4', 'd1'), ('double_jump', 'd1', 'd2'),
             ('double_jump', 'd2', 'd3'), ('double_jump', 'd3', 'j4'),
             ('double_jump', 'j4', 'j5'), ('double_jump', 'j5', 'j6')]
    result = Image.new('RGB', (4 * 640, 4 * 720), BG)
    for index, (name, first, second) in enumerate(pairs):
        ticks = clips[name]['ticks']
        boundary = next(i for i in range(1, len(ticks))
                        if ticks[i - 1]['id'] == first and ticks[i]['id'] == second)
        for side, tick in enumerate(ticks[boundary - 1:boundary + 1]):
            label = f"{name} {first} -> {second} | {tick['id']} | h={tick['height_px']:.1f}"
            frame = render_frame(drawings[tick['id']], tick['render_height_px'], label)
            result.paste(frame, ((index % 2 * 2 + side) * 640, index // 2 * 720))
    result.save(HERE / 'air-transition-check.png')


def main():
    manifest = json.loads((GAME / 'manifest.json').read_text(encoding='utf-8'))
    assert manifest['art_height_px'] == 120 and manifest['tick_rate'] == FPS
    single, double, physics_report = physics(manifest)
    clips = timeline(manifest, single, double)
    if '--check' in sys.argv:
        print(json.dumps(physics_report, ensure_ascii=False, indent=2))
        print('Timeline/physics checks passed (no outputs written).')
        return
    before_hashes = {fid: hashlib.sha256((HERE / 'pixel' / f'{fid}.png').read_bytes()).hexdigest()
                     for fid in IDS}
    origin_report = pose_origins(clips)
    drawings = load_drawings(manifest)
    report = {'background': '#262A32', 'zoom': 2, 'new_frame_canvas': [200, 175],
              'new_frame_pivot': list(PIVOT), 'physics': physics_report,
              'pose_origin': origin_report, 'pixel_sha256': before_hashes, 'clips': {}}
    report['run_cycle'] = {
        'start_frame': RUN_PHASE, 'last_frame': (RUN_PHASE - 1) % len(manifest['clips']['run']['frames']),
        'frame_count': len(manifest['clips']['run']['frames']), 'ticks': manifest['clips']['run']['ticks'],
        'method': 'Cyclic phase rotation only. Every original run drawing and its duration appears exactly once.',
        'reason': 'Preserve v3 run5 entry, stop holds and 12 px skid; v4 keeps the same run/stop source poses.',
        'skid': {'distance_px': 12, 'ticks': 7,
                 'method': 'Whole-image x = 12 * (2u - u^2), u = elapsed stop ticks / 7. Constant deceleration, with the final idle held at the endpoint.'},
    }
    for name, clip in clips.items():
        normal = [render_frame(drawings[tick['id']], tick['render_height_px'], name.replace('_', ' '), tick['slide_x_px'])
                  for tick in clip['ticks']]
        files = [save_gif(f'{name}_preview', normal), save_gif(f'{name}_preview_slow4', normal, 4)]
        assert files[1]['duration_ms'] == files[0]['duration_ms'] * 4
        report['clips'][name] = clip | {'files': files}
    sheet(drawings)
    inspection_sheets(drawings, clips, manifest)
    for fid, digest in before_hashes.items():
        assert hashlib.sha256((HERE / 'pixel' / f'{fid}.png').read_bytes()).hexdigest() == digest
    (HERE / 'preview-timing.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print('Wrote six GIFs, move-sheet.png, four inspection sheets, preview-timing.json; v3 run/stop, 12 px decelerating skid, 41-tick single parabola, v4 d1-d3 double jump, pelvis root, unchanged pixel assets, round-trip pixels and 4x durations verified.')


def fix4_timelines(manifest, *, standing=False):
    """60 Hz game-order integration, with the requested preview-only states."""
    gravity, jump_speed, double_speed = 2522.725, 730.44, 595.51
    hang_speed, apex_scale = 100.0, 0.5
    fall_long_drop = (manifest['physics_reference']['fall_long_after_body_heights']
                      * manifest['art_height_px'])
    specifications = {
        'jump_takeoff': [('j1', 2), ('L1', 3)],
        'jump_rise': [('L2', 'until vy >= -100')],
        'jump_apex': [('L3', 'until vy >= 100')],
        'jump_fall': [('L4', 6), ('L5', 'until contact or long fall')],
        'jump_fall_long': [('L5', 'until contact')],
        'jump_land': [('j6', 5)],
        'double_jump': [('D1', 2), ('D2', 3), ('D3', 3), ('D4', 2), ('D5', 2)],
        'double_jump_rise': [('D5', 'until vy >= -100')],
        'double_jump_apex': [('D5', 'until vy >= 100')],
    }
    if standing:
        specifications.update(jump_takeoff=[('S1', 2), ('S2', 3)],
                              jump_rise=[('S3', 'until vy >= -100')],
                              jump_apex=[('S4', 'until vy >= 100')],
                              jump_fall=[('S5', 'until contact')],
                              jump_fall_long=[('S5', 'until contact')],
                              jump_land=[('S6', 5)])
    kick = [fid for fid, count in specifications['double_jump'] for _ in range(count)]
    clips = {}
    for name in ('jump', 'double_jump'):
        rows = []

        def append(fid, segment, height=0.0, vy=0.0, **extra):
            rows.append({'tick': len(rows) + 1, 'id': fid, 'segment': segment,
                         'height_px': height, 'vy_px_s': vy, **extra})

        for _ in range(12):
            append('idle0', 'idle')
        if standing:
            for _ in range(2):
                append('S1', 'jump_takeoff')
        height, vy, apex = 0.0, -jump_speed, 0.0
        air_tick, kick_tick, fall_tick = 0, None, 0
        triggered, trigger_after = False, None
        while air_tick < 180:
            air_tick += 1
            impulse = 'jump' if air_tick == 1 else None
            if name == 'double_jump' and not triggered and vy >= 0:
                trigger_after = air_tick - 1
                triggered, kick_tick, vy, impulse = True, 0, -double_speed, 'double_jump'
            # player.gd checks cached is_on_floor before move_and_slide: the
            # first ground impulse skips gravity; the airborne second does not.
            start_vy = vy
            scale = 0.0 if air_tick == 1 else (apex_scale if abs(vy) < hang_speed else 1.0)
            vy += gravity / FPS * scale
            proposed_height = height - vy / FPS
            height = max(0.0, proposed_height)
            apex = max(apex, height)
            details = {'air_tick': air_tick, 'pre_gravity_vy_px_s': start_vy,
                       'gravity_scale': scale, 'impulse': impulse,
                       'integrated_height_px': proposed_height, 'particle_marker': False}
            if height == 0:
                append('S6' if standing else 'j6', 'jump_land', impact_vy_px_s=vy, **details)
                for _ in range(4):
                    append('S6' if standing else 'j6', 'jump_land')
                break
            if kick_tick is not None and kick_tick < len(kick):
                segment, fid = 'double_jump', kick[kick_tick]
                details['double_jump_tick'] = kick_tick + 1
                details['particle_marker'] = kick_tick == 2
                kick_tick += 1
            elif air_tick <= (3 if standing else 5):
                segment, fid = 'jump_takeoff', 'S2' if standing else ('j1' if air_tick <= 2 else 'L1')
            elif vy < -hang_speed:
                segment, fid = ('double_jump_rise', 'D5') if triggered else ('jump_rise', 'S3' if standing else 'L2')
            elif vy < hang_speed:
                segment, fid = ('double_jump_apex', 'D5') if triggered else ('jump_apex', 'S4' if standing else 'L3')
            else:
                fall_tick += 1
                segment = 'jump_fall_long' if not standing and apex - height > fall_long_drop else 'jump_fall'
                fid = 'S5' if standing else ('L4' if fall_tick <= 6 and segment == 'jump_fall' else 'L5')
            append(fid, segment, height, vy, **details)
        else:
            raise AssertionError('Jump did not land within 180 ticks')
        for _ in range(12):
            append('idle0', 'idle')
        segments, sequence = [], []
        for tick in rows:
            for grouped, field in ((segments, 'segment'), (sequence, 'id')):
                if grouped and grouped[-1][field] == tick[field]:
                    grouped[-1]['ticks'] += 1
                    grouped[-1]['last_tick'] = tick['tick']
                else:
                    grouped.append({field: tick[field], 'ticks': 1,
                                    'first_tick': tick['tick'], 'last_tick': tick['tick']})
        totals = {segment: sum(t['segment'] == segment for t in rows) for segment in specifications}
        clips[name] = {'ticks': rows, 'segments': segments, 'segment_totals': totals, 'sequence': sequence,
                       'contact_air_tick': air_tick, 'positive_height_ticks': air_tick - 1,
                       'maximum_height_px': apex, 'double_trigger_after_air_tick': trigger_after}
        first_air = rows[14 if standing else 12]
        assert first_air['id'] == ('S2' if standing else 'j1') and first_air['height_px'] == jump_speed / FPS
        assert all(t['height_px'] == 0 for t in rows if t['id'] in ('idle0', 'j6', 'S1', 'S6'))
        assert [t['id'] for t in rows if t['segment'] == 'jump_takeoff'] == (
            ['S1'] * 2 + ['S2'] * 3 if standing else ['j1'] * 2 + ['L1'] * 3)
        assert len([t for t in rows if t['segment'] == 'jump_land']) == 5
        if not standing:
            assert [t['id'] for t in rows if t['id'] == 'L4'] == ['L4'] * 6
        air = [t for t in rows if 'air_tick' in t]
        for before, after in zip(air, air[1:]):
            expected_vy = -double_speed if after['impulse'] else before['vy_px_s']
            assert abs(after['pre_gravity_vy_px_s'] - expected_vy) < 1e-9
            stepped = expected_vy + gravity / FPS * after['gravity_scale']
            actual = after.get('impact_vy_px_s', after['vy_px_s'])
            assert abs(stepped - actual) < 1e-9
            assert abs(after['integrated_height_px'] - (before['height_px'] - stepped / FPS)) < 1e-9
        if name == 'double_jump':
            active = [t for t in rows if t['segment'] == 'double_jump']
            assert [t['id'] for t in active] == kick and len(active) == 12
            marker = [t for t in rows if t.get('particle_marker')]
            assert len(marker) == 1 and marker[0] == active[2] and marker[0]['id'] == 'D2'
            assert active[0]['air_tick'] == trigger_after + 1
        else:
            assert air_tick == 41 and not any(t.get('particle_marker') for t in rows)
            assert [(s['segment'], s['ticks']) for s in segments[1:-1]] == [
                ('jump_takeoff', 5), ('jump_rise', 12 if standing else 10), ('jump_apex', 10),
                ('jump_fall', 15), ('jump_land', 5)]
    physics_report = {
        'tick_rate': FPS, 'gravity_px_s2': gravity, 'jump_speed_px_s': jump_speed,
        'double_jump_speed_px_s': double_speed, 'apex_gravity_scale': apex_scale,
        'apex_hang_speed_px_s': hang_speed, 'fall_long_drop_px': fall_long_drop,
        'integration': 'Semi-implicit Euler at dt=1/60: choose gravity from pre-step abs(vy)<100, then vy+=gravity*scale*dt, height-=vy*dt. Downward vy is positive. Clamp height and vy to zero on ground contact; preserve impact vy separately.',
        'impulse_order': 'Initial impulse is on j1 tick 1; cached floor contact skips gravity on that tick. j1 is already airborne. Double impulse occurs before gravity on the next tick after the first nonnegative vy sample, then applies full airborne gravity on that same tick.',
        'state_order': 'After movement/contact: takeoff holds exactly 5 ticks; double_jump holds exactly 12 ticks and ignores velocity transitions; otherwise choose rise for vy<-100, apex for -100<=vy<100, fall for vy>=100. Ground contact overrides the airborne state and begins the five-tick j6 landing.',
        'long_fall_rule': 'Use the existing game manifest threshold: drop from sampled apex > 1.5 body heights (180 art px); no new physical parameter.',
        'source': ['game/player/player.gd:408-438', 'game/player/elias_visual.gd:202-204',
                   'game/assets/characters/elias/manifest.json:45-54', 'CODEX_TASK_move-jump-v5-2026-11-05.md'],
        'scope': 'Offline preview; prescribed rounded task constants, no input release, collisions except flat ground, or game changes. Requested state timing replaces the older visual thresholds only in this preview.',
    }
    return clips, specifications, physics_report


def fix5_timelines(manifest):
    """Reuse fix4 integration; grounded anticipation and pose selection are visual changes."""
    run, run_spec, physics_report = fix4_timelines(manifest)
    stand, stand_spec, _ = fix4_timelines(manifest, standing=True)
    clips = {'stand_jump': stand['jump'], 'stand_double_jump': stand['double_jump'],
             'run_double_jump': run['double_jump']}
    for name, clip in clips.items():
        running = name == 'run_double_jump'
        speed = manifest['physics_reference']['run_speed'] / 2 if running else 0.0
        x = 0.0
        for tick in clip['ticks']:
            if 'air_tick' in tick:
                x = tick['air_tick'] * speed / FPS
            tick['slide_x_px'] = x
        width = 720 if running else 320
        clip.update(horizontal_speed_px_s=speed, grounded_anticipation_ticks=0 if running else 2,
                    canvas_art_size=[width, 360], output_size_px=[width * 2, 720])
    physics_report.update(
        impulse_order='Standing: S1 remains grounded for two ticks; S2 tick 1 starts air tick 1 and skips gravity on the cached-floor impulse, exactly as fix4. Running: j1 tick 1 is already air tick 1, unchanged. Double impulse occurs before gravity at air tick 22 in both modes.',
        state_order='Standing takeoff is grounded S1 x2 then airborne S2 x3; running takeoff is airborne j1 x2 then L1 x3. After movement/contact, double_jump holds all 12 ticks; otherwise rise vy<-100, apex -100<=vy<100, fall vy>=100. Contact starts five grounded landing ticks (S6 standing; j6 running).',
        horizontal_motion='Run speed is existing manifest physics_reference.run_speed / 2 = 368.18 art px/s. Integrate x for each air tick including contact; hold endpoint through landing and closing idle. Standing x stays zero. Vertical integration and constants are unchanged.')
    physics_report['source'] = physics_report['source'] + ['CODEX_TASK_move-jump-v6-2026-11-05.md']
    return clips, {'standing': stand_spec, 'running': run_spec}, physics_report


def fix6_timelines(manifest):
    """Keep fix4 poses and vertical timing; only running clips move horizontally."""
    base, specifications, physics_report = fix4_timelines(manifest)
    clips = {'stand_jump': deepcopy(base['jump']), 'run_jump': base['jump'],
             'double_jump': base['double_jump']}
    for name, clip in clips.items():
        running = name != 'stand_jump'
        speed = manifest['physics_reference']['run_speed'] / 2 if running else 0.0
        x = 0.0
        for tick in clip['ticks']:
            if 'air_tick' in tick:
                x = tick['air_tick'] * speed / FPS
            tick['slide_x_px'] = x
        width = 720 if running else 320
        clip.update(horizontal_speed_px_s=speed, grounded_anticipation_ticks=0,
                    canvas_art_size=[width, 360], output_size_px=[width * 2, 720])
        assert len(clip['ticks']) == (91 if name == 'double_jump' else 69)
        assert all(t['slide_x_px'] == 0 for t in clip['ticks']) if not running else x > 0
    assert [{k: v for k, v in t.items() if k != 'slide_x_px'}
            for t in clips['stand_jump']['ticks']] == [
            {k: v for k, v in t.items() if k != 'slide_x_px'}
            for t in clips['run_jump']['ticks']]
    physics_report['horizontal_motion'] = (
        'Standing x stays zero. Running uses existing manifest physics_reference.run_speed / 2 '
        'in art px/s, integrated for each air tick including contact; endpoint is held through '
        'landing and closing idle. All clips retain exact fix4 vertical integration and timing.')
    physics_report['source'] += ['CODEX_TASK_move-jump-v9-2026-11-05.md']
    return clips, specifications, physics_report


def fix7_airflow(clip, drawings, manifest):
    """Spawn once at the rendered D2 sole, then retain that world position."""
    for tick in clip['ticks']:
        tick.pop('particle_marker', None)
        tick['vfx'] = None
    starts = [i for i, tick in enumerate(clip['ticks']) if tick['id'] == manifest['spawn_pose']]
    if not starts:
        return None
    start = starts[0] + manifest['spawn_tick']
    spawn = clip['ticks'][start]
    alpha = np.asarray(drawings[spawn['id']])[:, :, 3] > 0
    sole_y = int(np.where(alpha)[0].max())
    sole_xs = np.where(alpha[sole_y])[0]
    sole = [(int(sole_xs.min()) + int(sole_xs.max())) / 2, sole_y + 1]
    world = [160 - PIVOT[0] + round(spawn['slide_x_px']) + sole[0],
             330 - PIVOT[1] - round(spawn['render_height_px']) + sole[1]]
    at = [round(world[axis] - manifest['pivot'][axis]) for axis in (0, 1)]
    order = [index for index, duration in enumerate(manifest['frame_ticks'])
             for _ in range(duration)]
    assert len(order) == 21 and start + len(order) <= len(clip['ticks'])
    for age, index in enumerate(order):
        clip['ticks'][start + age]['vfx'] = {
            'frame_index': index, 'age_ticks': age, 'world_position_px': world.copy(),
            'render_top_left_px': at.copy(), 'spawn_clip_tick': spawn['tick'],
        }
    active = [tick['vfx'] for tick in clip['ticks'] if tick['vfx'] is not None]
    assert len(active) == 21
    assert [effect['frame_index'] for effect in active] == order
    assert all(effect['world_position_px'] == world and effect['render_top_left_px'] == at
               for effect in active)
    return {'spawn_clip_tick': spawn['tick'], 'spawn_air_tick': spawn['air_tick'],
            'spawn_pose': spawn['id'], 'spawn_pose_tick': 1,
            'sole_local_px': sole, 'world_position_px': world,
            'render_top_left_px': at, 'duration_ticks': len(order), 'world_locked': True}


def fix7_pose_sheet(drawings, track, out):
    """Translate whole frames so their measured hair centroids coincide."""
    ids = ['j1'] + [f'L{i}' for i in range(1, 6)] + [f'D{i}' for i in range(1, 6)] + ['j6']
    rows = {row['id']: row for row in track['frames']}
    target, scale = (100, 40), 4
    reference = np.asarray(track['fixed_offset_px'])
    panel = Image.new('RGB', (200 * len(ids), 190), BG)
    draw = ImageDraw.Draw(panel)
    draw.fontmode = '1'
    aligned = {}
    for column, fid in enumerate(ids):
        centroid = rows[fid]['hair_centroid_px']
        shift = [round(target[axis] - centroid[axis]) for axis in (0, 1)]
        at = (column * 200 + shift[0], shift[1])
        panel.paste(drawings[fid], at, drawings[fid])
        # Each repeated vertical guide marks the same weapon-left reference
        # relative to the aligned head, exposing any per-pose weapon drift.
        line_x = column * 200 + round(target[0] + reference[0])
        draw.line((line_x, 24, line_x, 174), fill=(108, 143, 154))
        draw.text((column * 200 + 8, 5), fid, fill=TEXT)
        aligned[fid] = {'translation_px': shift,
                        'hair_centroid_px': [centroid[i] + shift[i] for i in (0, 1)]}
        assert all(abs(aligned[fid]['hair_centroid_px'][i] - target[i]) <= 0.5
                   for i in (0, 1))
    panel.resize((panel.width * scale, panel.height * scale), Image.Resampling.NEAREST).save(
        out / 'pose-sheet.png')
    return {'frame_order': ids, 'alignment': 'hair centroid; nearest whole-pixel translation',
            'hair_target_px': list(target), 'reference_weapon_offset_px': reference.tolist(),
            'guide_x_px': round(target[0] + reference[0]), 'scale': scale, 'frames': aligned}


def fix4_main(*, fix5=False, fix6=False, fix7=False):
    out = HERE / ('fix7' if fix7 else 'fix6' if fix6 else 'fix5' if fix5 else 'fix4')
    manifest = json.loads((GAME / 'manifest.json').read_text(encoding='utf-8'))
    assert manifest['art_height_px'] == 120 and manifest['tick_rate'] == FPS
    clips, specifications, physics_report = (
        fix6_timelines if fix6 or fix7 else fix5_timelines if fix5 else fix4_timelines)(manifest)
    if '--check' in sys.argv or '--check-physics' in sys.argv:
        print(json.dumps({'physics': physics_report, 'clips': {
            name: {key: value for key, value in clip.items() if key != 'ticks'}
            for name, clip in clips.items()}}, ensure_ascii=False, indent=2))
        print(f'Fix{7 if fix7 else 6 if fix6 else 5 if fix5 else 4} tick integration/state checks passed (no outputs written).')
        return
    origins = json.loads((out / 'pose-origin.json').read_text(encoding='utf-8'))
    track = json.loads((out / 'back_track.json').read_text(encoding='utf-8'))
    if fix7:
        review_notes = {}
        for failure in track['mandatory_failures']:
            fid = failure['id']
            review_notes[fid] = ', '.join(filter(None, [review_notes.get(fid), failure['check']]))
    else:
        review_notes = {row['id']: ('NO BACK TOOL' if row['pixel_tool'] is None
                        else f"TOOL VISIBLE < {row.get('minimum_visible_pixels', 100)}")
                        for row in track['frames'] if not row['visibility_target_met']}
    pose_ids = [f'L{i}' for i in range(1, 6)] + [f'D{i}' for i in range(1, 6)]
    if fix5:
        pose_ids += [f'S{i}' for i in range(1, 7)]
        assert all(origins['frames'][fid]['lift_px'] == 0 for fid in ('S1', 'S2', 'S6'))
    assert abs(origins['frames']['L1']['lift_px']) < 1e-9
    assert origins['frames']['L5']['lift_px'] <= 12
    drawings = load_drawings(manifest)
    paths = {fid: out / 'frames' / f'{fid}.png' for fid in pose_ids + ['j1', 'j6']}
    hashes = {fid: hashlib.sha256(path.read_bytes()).hexdigest() for fid, path in paths.items()}
    for fid, path in paths.items():
        drawings[fid] = Image.open(path).convert('RGBA')
        assert drawings[fid].size == (200, 175)
    airflow_frames, airflow_manifest, airflow_spawns = [], None, {}
    if fix7:
        airflow_manifest = json.loads((out / 'vfx/manifest.json').read_text(encoding='utf-8'))
        assert airflow_manifest['frame_size'] == [120, 60]
        assert airflow_manifest['frame_ticks'] == [3] * 7 and airflow_manifest['world_locked']
        strip = Image.open(out / 'vfx' / airflow_manifest['file']).convert('RGBA')
        assert strip.size == (840, 60)
        airflow_frames = [strip.crop((i * 120, 0, (i + 1) * 120, 60)) for i in range(7)]

    def frame(tick, title, canvas_width=320):
        effect = tick.get('vfx')
        vfx = (airflow_frames[effect['frame_index']], effect['render_top_left_px']) if effect else None
        result = render_frame(drawings[tick['id']], tick['render_height_px'], title,
                              tick.get('slide_x_px', 0.0), pixel_text=True, canvas_width=canvas_width,
                              vfx=vfx)
        if tick['id'] in review_notes:
            note = Image.new('RGB', (320, 16), BG)
            draw = ImageDraw.Draw(note)
            draw.fontmode = '1'
            draw.text((12, 0), 'REVIEW: ' + review_notes[tick['id']], fill=TEXT)
            result.paste(note.resize((640, 32), Image.Resampling.NEAREST), (0, 688))
        if not fix7 and tick.get('particle_marker'):
            # A single-tick placeholder, deliberately separate from saved art.
            x, y = 320 + round(tick.get('slide_x_px', 0.0)) * 2, round((330 - tick['render_height_px'] + 5) * 2)
            draw = ImageDraw.Draw(result)
            draw.line((x - 18, y, x + 18, y), fill=(255, 195, 80), width=2)
            draw.line((x, y - 8, x, y + 8), fill=(255, 195, 80), width=2)
        return result

    for name, clip in clips.items():
        for tick in clip['ticks']:
            lift = origins['frames'][tick['id']]['lift_px'] if tick['id'] in pose_ids else 0.0
            tick['pose_lift_px'] = lift
            tick['render_height_px'] = tick['height_px'] + lift
            assert tick['render_height_px'] - tick['height_px'] == lift or math.isclose(
                tick['render_height_px'] - tick['height_px'], lift, abs_tol=1e-9)
        if fix7:
            airflow_spawns[name] = fix7_airflow(clip, drawings, airflow_manifest)
        width = clip.get('canvas_art_size', [320, 360])[0]
        normal = [frame(t, name.replace('_', ' '), width) for t in clip['ticks']]
        filename = name if fix5 or fix6 or fix7 else f'{name}_preview'
        clip['files'] = [save_gif(filename, normal, output_dir=out)]
        if not fix7 or name == 'double_jump':
            slow = [frame(t, f"{t['segment']} | {t['id']} | tick {t['tick']}\n"
                          f"air {t.get('air_tick', '-')} | h={t['height_px']:.2f} | vy={t['vy_px_s']:.2f}", width)
                    for t in clip['ticks']]
            clip['files'].append(save_gif(f'{filename}_slow4', slow, 4, output_dir=out))
            assert clip['files'][1]['duration_ms'] == 4 * clip['files'][0]['duration_ms']
        if fix7:
            assert all(t['vfx'] is None or t['vfx']['render_top_left_px'] ==
                       airflow_spawns[name]['render_top_left_px'] for t in clip['ticks'])
    if fix7:
        pose_sheet_report = fix7_pose_sheet(drawings, track, out)
    else:
        sheet_ids = [f'S{i}' for i in range(1, 7)] + [f'D{i}' for i in range(1, 6)] if fix5 else pose_ids
        panel = Image.new('RGB', (800 * (len(sheet_ids) + 1), 700), BG)
        draw = ImageDraw.Draw(panel)
        for column, fid in enumerate(['idle0'] + sheet_ids):
            im = drawings[fid].resize((800, 700), Image.Resampling.NEAREST)
            panel.paste(im, (column * 800, 0), im)
            label = 'idle (game)' if fid == 'idle0' else fid
            if fid in review_notes:
                label += ' | REVIEW: ' + review_notes[fid]
            draw.text((column * 800 + 16, 16), label, fill=TEXT)
            draw.line((column * 800 + 12, 632, column * 800 + 788, 632), fill=GROUND)
        panel.save(out / 'pose-sheet.png')
    if not (fix5 or fix6 or fix7):
        selected = []
        for name, clip in clips.items():
            ticks = clip['ticks']
            indices = {0, len(ticks) - 1, max(range(len(ticks)), key=lambda i: ticks[i]['height_px'])}
            indices.update(i for i in range(1, len(ticks)) if ticks[i]['id'] != ticks[i - 1]['id'])
            contact = next(i for i, tick in enumerate(ticks) if tick['id'] == 'j6')
            indices.add(contact - 1)
            selected.append((name, [ticks[i] for i in sorted(indices)]))
        panel = Image.new('RGB', (max(len(rows) for _, rows in selected) * 320, 720), BG)
        for row, (name, ticks) in enumerate(selected):
            for column, tick in enumerate(ticks):
                label = f"{name} | {tick['id']} | tick {tick['tick']}\nh={tick['height_px']:.1f} lift={tick['pose_lift_px']:+.1f}"
                im = frame(tick, label).resize((320, 360), Image.Resampling.NEAREST)
                panel.paste(im, (column * 320, row * 360))
        panel.save(out / 'arc-strip.png')
    report = {'physics': physics_report, 'clip_specifications': specifications,
              'pose_origin': origins, 'pixel_sha256': hashes, 'clips': clips,
              'review_notes': review_notes, 'weapon_acceptance_failures': track['mandatory_failures'],
              'particle_marker': 'Orange cross on D2 first tick only; preview overlay, no saved frame changes.',
              'rendering': 'Ground y=330 art px; image top y=330-158-round(height+stored pose lift). No lift easing. Slow GIFs label every tick and pose; GIF centisecond rounding and exact pixel decode validated.'}
    if fix5:
        report['rendering'] = ('Root ground y=330 art px; fixed ground line y=331. Sprite top-left '
                               '(60+round(slide_x_px),172-round(height_px+pose_lift_px)); initial pivot x=160. '
                               'Stand canvas 320x360 art px; run canvas 720x360, fixed camera. Output nearest-neighbor 2x. '
                               'S1/S6 remain grounded with zero lift; S2 lift zero. No lift easing. '
                               'Slow GIFs label every tick and pose; GIF centisecond rounding and exact pixel decode validated.')
    if fix6 or fix7:
        report['rendering'] = ('Root ground y=330 art px; fixed ground line y=331. Sprite top-left '
                               '(60+round(slide_x_px),172-round(height_px+pose_lift_px)); initial pivot x=160. '
                               'Stand canvas 320x360 art px with x=0; run/double canvas 720x360, fixed camera. '
                               'Output nearest-neighbor 2x. Exact fix4 j1/L1-L5/j6 and D1-D5 timing; no lift easing. '
                               'Slow GIFs label every tick and pose; GIF centisecond rounding and exact pixel decode validated.')
    if fix7:
        report.pop('particle_marker')
        report['vfx'] = {'manifest': airflow_manifest, 'spawns': airflow_spawns,
                         'placement': 'D2 tick 1 actual sole midpoint, transformed by rounded sprite top-left; immutable world position for all 21 ticks including the blank final frame. Drawn behind character; no old particle marker.'}
        report['visual'] = {'pose_sheet': pose_sheet_report,
                            'body_changes': ['D3'], 'weapon': 'Hair-centroid-relative placement from back_track.json; visibility is reported only.'}
    (out / 'timing.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    for fid, path in paths.items():
        assert hashlib.sha256(path.read_bytes()).hexdigest() == hashes[fid]
    print(json.dumps({name: {key: value for key, value in clip.items() if key != 'ticks'}
                      for name, clip in clips.items()}, ensure_ascii=False, indent=2))


def fix3_main():
    """Only the requested new jump sequences, with the original ballistic arc."""
    out = HERE/'fix3'
    manifest = json.loads((GAME/'manifest.json').read_text(encoding='utf-8'))
    track = json.loads((out/'back_track.json').read_text(encoding='utf-8'))
    single, double, physics_report = physics(manifest)
    specifications = {
        'jump_takeoff': {'frames': [('j1',3),('j3',2)], 'loop':False},
        'jump_rise': {'frames': [('j3',6)], 'loop':True},
        'jump_apex': {'frames': [('j4',9)], 'loop':False},
        'jump_fall': {'frames': [('j5',6)], 'loop':True},
        'jump_fall_long': {'frames': [('j5',6)], 'loop':True},
        'jump_land': {'frames': [('j6',5)], 'loop':False},
        'double_jump': {'frames': [('d1',6)], 'loop':False},
        'double_jump_rise': {'frames': [('d3',6)], 'loop':True},
        'double_jump_apex': {'frames': [('j4',6)], 'loop':False},
    }
    sequences = {
        'jump': [('idle0',12),('j1',3),('j3',2),('j3',6),('j3',6),('j4',9),
                 ('j5',6),('j5',6),('j5',6),('j6',5),('idle0',12)],
        'double_jump': [('idle0',12),('j1',3),('j3',2),('j3',6),('j3',6),('j4',6),
                        ('d1',6),('d3',6),('j4',6),('j5',6),('j5',6),('j5',6),
                        ('j6',5),('idle0',12)],
    }
    clips = {}
    for name, sequence in sequences.items():
        arc = single if name=='jump' else double
        ticks, air_tick = [], None
        for fid, duration in sequence:
            if fid=='j3' and air_tick is None:
                air_tick=0
            for _ in range(duration):
                height=arc[air_tick] if air_tick is not None and air_tick<len(arc) else 0.0
                ticks.append({'id':fid,'height_px':height,'slide_x_px':0.0})
                if air_tick is not None:
                    air_tick+=1
        assert not {'j2','d2'} & {t['id'] for t in ticks}
        assert all(t['height_px']==0 for t in ticks if t['id']=='j6')
        clips[name]={'sequence':[{'id':fid,'ticks':n} for fid,n in sequence],'ticks':ticks}
    assert len(clips['jump']['ticks'])==73 and len(clips['double_jump']['ticks'])==88
    physics_report.update(
        source='CODEX_TASK_move-fix3-2026-11-05.md',
        single_phase_note='j3 takeoff2 + rise6 twice, j4 9, j5 fall6 three times = 41 flight ticks; j6 is grounded.',
        double_phase_note='Second impulse at air tick20 interrupts first j4; d1 6, d3 6, j4 6, j5 fall6 three times = 36 second-flight ticks.')
    origins = pose_origins(clips,track)
    drawings = load_drawings(manifest)
    drawings['j5']=Image.open(out/'frames/j5.png').convert('RGBA')
    hashes={fid:hashlib.sha256((HERE/'pixel'/f'{fid}.png').read_bytes()).hexdigest() for fid in IDS}
    for name, clip in clips.items():
        frames=[render_frame(drawings[t['id']],t['render_height_px'],f"{name} | {t['id']}") for t in clip['ticks']]
        clip['files']=[save_gif(f'{name}_preview',frames,output_dir=out),
                       save_gif(f'{name}_preview_slow4',frames,4,output_dir=out)]
        assert clip['files'][1]['duration_ms']==4*clip['files'][0]['duration_ms']
    # Show every used air pose, plus both sides of every pose transition.
    pose_ids=['j3','j4','j5','d1','d3']
    panel=Image.new('RGB',(400*len(pose_ids),350),BG)
    for i,fid in enumerate(pose_ids):
        im=drawings[fid].resize((400,350),Image.Resampling.NEAREST)
        panel.paste(im,(i*400,0),im)
        ImageDraw.Draw(panel).text((i*400+10,10),fid,fill=TEXT)
    panel.save(out/'jump-poses.png')
    for name, clip in clips.items():
        ticks=clip['ticks']
        edges=[i for i in range(1,len(ticks)) if ticks[i]['id']!=ticks[i-1]['id']]
        panel=Image.new('RGB',(640*2,360*len(edges)),BG)
        for row,i in enumerate(edges):
            for col,tick in enumerate(ticks[i-1:i+1]):
                im=render_frame(drawings[tick['id']],tick['render_height_px'],
                                f"{tick['id']} | h={tick['height_px']:.1f} | lift={tick['pose_lift_px']:.1f}")
                panel.paste(im.resize((320,360),Image.Resampling.NEAREST),(col*640+160,row*360))
        panel.save(out/f'{name}-transitions.png')
    old_track=json.loads((HERE/'back_track.json').read_text(encoding='utf-8'))
    old_origin=pose_origins({},old_track)['frames']['j5']
    record=next(r for r in track['frames'] if r['id']=='j5')
    data={'clip_timings':specifications,'physics':physics_report,'pose_origin':origins,
          'old_j5_pose_origin':old_origin,'j5':record,'clips':clips,
          'original_pixel_sha256':hashes,'old_pixels_unchanged':True,
          'removed_from_timelines':['j2','d2'],'preview_only':True}
    (out/'jump-check.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    for fid,digest in hashes.items():
        assert hashlib.sha256((HERE/'pixel'/f'{fid}.png').read_bytes()).hexdigest()==digest
    lift=origins['frames']['j5']['lift_px']
    lines=['## Jump legs and j5','','- New j5 takes connected pose 1 from `v4/raw/fall_fix_body_c1.png` (previously pose 2). Both knees are tucked, without a straight trailing leg.',
           '- Reused the entire `compose_move.py` pipeline: connected-component crops, proportional head calibration, `area_sharp` pixel sampling and `tone_correct.correct`. Tone, hair, scarf and dark clothing cap algorithms are unchanged.',
           f"- New j5 character scale factor {record['body_calibration']['factor']:.8f}, head size error {record['body_calibration']['head_error_pct']:+.3f}%, canvas 200×175, pivot (100,158), sole on row 157.",
           f"- The back-mounted weapon retains pixels from `back_tool_pixel.png`, top left {record['pixel_tool']['top_left']}, angle 0, scale 1, behind the body. {record['visibility']['visible_pixels']}/149 pixels visible, {record['visibility']['overlap_pixels']} overlapping, {record['visibility']['lower_half_overlap_pixels']} overlapping in the lower half. All original attachment assertions passed.",
           '- New data is in this preview\'s `fix3/back_track.json`. Old `back_track.json` still describes unchanged `pixel/` to keep previous preview metadata consistent.',
           f"- Recalculation using the original hip reference formula changes j5 pose_origin upward offset from {old_origin['lift_px']:.6f} → {lift:.6f} px. Old j2 hip coordinates remain the numeric baseline. j2 itself never plays. Over the last 24px before landing the original algorithm tapers the offset to 0.",
           '- Single jump: j1×3 → j3×2 → j3×6 looped twice → j4×9 → j5×6 looped 3 times → j6×5. Double jump interrupts first-stage j4 at air tick 20, then d1×6 → d3×6 → j4×6 → j5×6 looped 3 times → j6×5. Both ends have idle×12.',
           '- All clip ticks and loop flags are in `jump-check.json/clip_timings`. Removed all j2/d2 playback references. Individual hashes for the other 15 old pixel files are unchanged.',
           '- Retained the existing 41-tick/114px analytical single-jump parabola, 56-tick total double-jump flight and constant gravity. GIFs show offline trajectories only. Game physics is unchanged. Both normal-speed and 4× GIFs were decoded and checked pixel by pixel, with exactly 4× cumulative duration.',
           '- Reviewed new j5 and all used poses/transition sheets. The tucked fall matches the requested pose, with a single connected visible section of the back weapon. Existing j3, j4, d1 and d3 retain their inherent knee opening/closing. The body was not redrawn.','']
    (out/'jump-report.md').write_text('\n'.join(lines),encoding='utf-8')
    print(json.dumps({'j5_lift_px':lift,'old_j5_lift_px':old_origin['lift_px'],
                      'gifs':[f for c in clips.values() for f in c['files']]},indent=2))


if __name__ == '__main__':
    if '--fix7' in sys.argv:
        fix4_main(fix7=True)
    elif '--fix6' in sys.argv:
        fix4_main(fix6=True)
    elif '--fix5' in sys.argv:
        fix4_main(fix5=True)
    elif '--fix4' in sys.argv:
        fix4_main()
    elif '--fix3' in sys.argv:
        fix3_main()
    else:
        main()
