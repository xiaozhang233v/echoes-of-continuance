"""Offline fix13 preview: reuse fix12, replace only the two selected fall poses."""
import hashlib
import json
import shutil
import subprocess
import sys
from copy import deepcopy
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
BASE = HERE / 'fix12'
sys.path.insert(0, str(BASE))
import build_fix12 as prior

old, np, Image, ImageDraw = prior.old, prior.np, prior.Image, prior.ImageDraw
cm, tone, preview = prior.cm, prior.tone, prior.preview
ROOT, DENSITY, BG = prior.ROOT, prior.DENSITY, prior.BG
# These helpers retain globals in their defining modules, including write/save_pair.
prior.OUT = prior.previous.OUT = old.OUT = OUT
read, write, image = prior.read, prior.write, prior.image
FALL_SOURCE = 'v29g/raw/fall17_body_c2.png'
MARKS = {
    'F1': dict(row='j', source_width=1983, head=[520, 84, 638, 202],
               grip=[445, 351], hip=[522, 407], toe=[541, 668],
               ref='L3', foot=[103, 157], adj=['L3', 'F2']),
    'F2': dict(row='j', source_width=1983, head=[1428, 84, 1547, 202],
               grip=[1353, 319], hip=[1433, 398], toe=[1456, 657],
               ref='L3', foot=[103, 157], adj=['F1', 'j6']),
}
# Native source polygons used only to measure the visible screen-left/right fists.
# They never alter masks, colors, sampling, or placement in the inherited pipeline.
ARM_REGIONS = {
    'F1': {
        'screen_left_fist': [(410, 343), (430, 328), (455, 326), (475, 338), (478, 360), (463, 374), (434, 383), (415, 370)],
        'screen_right_fist': [(638, 324), (662, 325), (676, 337), (676, 352), (661, 365), (646, 360), (633, 346)],
        'screen_left_forearm': [(429, 310), (443, 299), (464, 303), (480, 319), (475, 340), (456, 329), (431, 335)],
    },
    'F2': {
        'screen_left_fist': [(1320, 313), (1336, 297), (1355, 292), (1378, 299), (1388, 316), (1383, 333), (1355, 346), (1335, 341)],
        'screen_right_fist': [(1552, 294), (1572, 296), (1587, 304), (1589, 317), (1574, 332), (1560, 333), (1546, 321)],
        'screen_left_forearm': [(1340, 281), (1353, 272), (1372, 276), (1389, 287), (1392, 300), (1380, 314), (1357, 295), (1339, 299)],
    },
}


def check_outputs():
    required = ['jump_compare.gif', 'jump_compare_slow4.gif', 'dj_final.gif',
                'dj_final_slow4.gif', 'fall-sheet.png', 'fall-arms-zoom.png',
                'timing.json', 'pose-origin.json', 'report.md', 'build-state.json', 'arm-audit.json']
    missing = [name for name in required if not (OUT / name).is_file()]
    assert not missing, ('Missing fix13 deliverables', missing)
    integrity = old.protected_check()
    protected = {p.relative_to(ROOT).as_posix() for base in (ROOT / 'game', HERE)
                 for p in base.rglob('*') if p.is_file() and not p.is_relative_to(OUT)}
    assert protected == set(read(OUT / 'baseline.json')), 'Protected file inventory changed'
    for name, args in [('branch', ['branch', '--show-current']), ('head', ['rev-parse', 'HEAD'])]:
        actual = subprocess.check_output(['git', *args], cwd=ROOT, text=True, encoding='utf-8').strip()
        assert actual == (OUT / f'initial-{name}.txt').read_text(encoding='utf-8').strip()
    timing, before = read(OUT / 'timing.json'), read(BASE / 'timing.json')
    state, before_state = read(OUT / 'build-state.json'), read(BASE / 'build-state.json')
    assert timing['tick_rate'] == before['tick_rate'] == 60
    for key in ('old_clips', 'new_clips', 'combo', 'tip_checks'):
        assert timing[key] == before[key], (key, 'Unrelated parameters changed')
    for key in ('track', 'alignment'):
        assert state[key] == before_state[key], key
    assert state['mids'].keys() == before_state['mids'].keys()
    for fid in state['mids']:
        if fid not in MARKS:
            assert state['mids'][fid] == before_state['mids'][fid], fid
    assert timing['mids'] == state['mids']
    assert set(timing['jump']) == set(before['jump'])
    for name, ticks in timing['jump'].items():
        expected = before['jump'][name]
        if name not in ('NEW', 'double_jump'):
            assert ticks == expected, name
            continue
        assert len(ticks) == len(expected)
        for a, b in zip(ticks, expected):
            aa, bb = deepcopy(a), deepcopy(b)
            if b['id'] in MARKS:
                lift = state['mids'][b['id']]['record']['lift_px']
                assert a['pose_lift_px'] == lift and a['render_height_px'] == a['height_px'] + lift
                for key in ('pose_lift_px', 'render_height_px'):
                    aa.pop(key); bb.pop(key)
            assert aa == bb, (name, a, b)
    paths = sorted((BASE / 'frames').glob('*.png'))
    assert {p.name for p in (OUT / 'frames').glob('*.png')} == {p.name for p in paths}
    for p in paths:
        same = p.read_bytes() == (OUT / 'frames' / p.name).read_bytes()
        assert same == (p.stem not in MARKS), (p.name, 'Unexpected changed/unchanged frame')
    for p in (BASE / 'vfx').rglob('*'):
        if p.is_file():
            assert p.read_bytes() == (OUT / 'vfx' / p.relative_to(BASE / 'vfx')).read_bytes(), p.name
    origins, old_origins = read(OUT / 'pose-origin.json'), read(BASE / 'pose-origin.json')
    for fid, row in old_origins['frames'].items():
        if fid not in MARKS:
            assert origins['frames'][fid] == row, fid
    idle, idle_labels = tone.idle_reference()
    target = tone.stats(idle, idle_labels) | tone.stats(idle, idle_labels, tone.HAIR)
    arms = read(OUT / 'arm-audit.json')
    for fid in MARKS:
        row = state['mids'][fid]; record = row['record']
        im = image(OUT / 'frames' / f'{fid}.png')
        body = image(OUT / 'source' / f'{fid}-body-corrected.png')
        assert im.size == body.size == (200, 175) and abs(row['head_error_pct']) <= 3
        assert record['source'] == FALL_SOURCE and record['source_frame'] == int(fid[-1])
        assert not record['visibility']['failures']
        assert max(map(abs, record['anchor_adjustment_px'])) <= 3
        expected_at = np.rint(np.array(record['hair_centroid_px']) + [-21, -8]).astype(int)
        assert (expected_at + record['anchor_adjustment_px']).tolist() == record['back_tool_top_left']
        composed = cm.place_back_tool(image(HERE / 'back_tool_pixel.png'), body, deepcopy(record), record['back_tool_top_left'])
        assert composed.tobytes() == im.tobytes()
        for obj in (im, body):
            x0, y0, x1, y1 = obj.getbbox()
            assert 0 < x0 < x1 < 200 and 0 < y0 < y1 < 175 and y1 == 158
        assert abs(record['hip_art_px'][1] - record['raw_lift_px'] - origins['reference_hip_art_y']) < 1e-8
        assert record['lift_px'] == (min(record['raw_lift_px'], 12.) if fid == 'F2' else record['raw_lift_px'])
        assert record['landing_cap_applied'] == (fid == 'F2' and record['raw_lift_px'] > 12.)
        assert all(origins['frames'][fid][key] == record[key] for key in ('hip_art_px', 'raw_lift_px', 'lift_px', 'landing_cap_applied'))
        assert all(region['visible_pixels'] > 0 for region in arms[fid].values())
        assert arms[fid] == measure_arms(fid, row)
        labels = np.asarray(Image.open(OUT / 'source' / f'{fid}-material-labels.png'))
        t = row['tone']
        assert t['after'] == tone.stats(body, labels)
        assert t['hair_after'] == tone.stats(body, labels, tone.HAIR)
        for name in tone.NAMES.values():
            assert t['after'][name]['n'] > 0
            assert all(abs(t['after'][name][k] - target[name][k]) <= 4 + 1e-9 for k in ('p10', 'median')), (fid, name)
        for key, name in tone.HAIR.items():
            if any(abs(t['hair_after'][name][k] - target[name][k]) > 4 + 1e-9 for k in ('p10', 'median', 'p90', 'mean')):
                assert key == 7, (fid, name, 'Avoidable hair failure')
                _, proof = tone.cdf_mapping(t['hair_before'][name], target[name], tone.HAIR_RAMPS[key])
                assert proof['feasible_mappings'] == 0 and proof['minimum_possible_max_error'] > 4
                assert all(t['curves'][name][k] == v for k, v in proof.items())
        scarf = tone.distribution_errors(t['after'], target)[tone.NAMES[4]]
        assert scarf['palette_max'] <= .01 and abs(scarf['blue_red']) <= 1.5
        # The inherited sampler checks its final canvas; also verify the HD input canvas.
        scaled = cm.norm.resize_uniform(image(OUT / 'source' / f'{fid}.png'), record['body_calibration']['factor'])
        layer = Image.new('RGBA', cm.SIZE)
        layer.alpha_composite(scaled, tuple(record['body_offset_px']))
        assert np.count_nonzero(np.asarray(layer)[..., 3]) == np.count_nonzero(np.asarray(scaled)[..., 3]), (fid, 'HD arm clipping')
    assert timing['landing'] == landing_checks(timing['jump'])
    assert timing['tone_exceptions'] == prior.tone_exceptions(state['mids'])
    assert {f['file'] for f in timing['files']} == set(required[:4])
    before_files = {f['file']: f for f in before['files']}
    for f in timing['files']:
        assert f == before_files[f['file']], ('GIF metadata changed', f)
        name = 'double_jump' if f['file'].startswith('dj_final') else 'NEW'
        ticks = timing['jump'][name]
        elapsed = 0
        with Image.open(OUT / f['file']) as gif, Image.open(BASE / f['file']) as original:
            assert gif.n_frames == original.n_frames == len(ticks) and gif.height == 720
            for i, tick in enumerate(ticks):
                gif.seek(i); original.seek(i)
                rgb, before_rgb = gif.convert('RGB'), original.convert('RGB')
                assert gif.info['duration'] == original.info['duration']
                elapsed += gif.info['duration']
                assert rgb.getpixel((0, 719)) == BG
                if tick['id'] not in MARKS:
                    assert rgb.tobytes() == before_rgb.tobytes(), (f['file'], i + 1, 'Unrelated preview pixels changed')
                if name == 'NEW':
                    assert rgb.crop((0, 0, 640, 720)).tobytes() == before_rgb.crop((0, 0, 640, 720)).tobytes(), ('NOW changed', i + 1)
            assert elapsed == f['duration_ms']
    for name in ('jump_compare', 'dj_final'):
        with Image.open(OUT / f'{name}.gif') as normal, Image.open(OUT / f'{name}_slow4.gif') as slow:
            for i in range(normal.n_frames):
                normal.seek(i); slow.seek(i)
                assert normal.convert('RGB').tobytes() == slow.convert('RGB').tobytes()
                assert slow.info['duration'] == 4 * normal.info['duration']
    assert Image.open(OUT / 'fall-sheet.png').size == (2400, 585)
    print(json.dumps(integrity | dict(frames=len(paths), unchanged_frames=len(paths) - 2,
                     gifs=4, checks='fix13 timing, raster, attachment, tone, clipping, GIFs and integrity passed',
                     tone_exceptions=timing['tone_exceptions']), ensure_ascii=True), flush=True)


def build_falls():
    """Adapt fix12's hard-coded inputs in-process; execute its pipeline unchanged."""
    state = read(BASE / 'build-state.json')
    original_read, original_split, original_marks = prior.read, cm.split_rows, prior.MARKS
    prior.read = lambda path: original_read(BASE / 'build-state.json' if Path(path) == HERE / 'fix11/build-state.json' else path)
    cm.split_rows = lambda rows, marks, output_dir: original_split([(FALL_SOURCE, ['F1', 'F2'])], marks, output_dir)
    prior.MARKS = MARKS
    try:
        _, _, _, mids = prior.build_mids()
    finally:
        prior.read, cm.split_rows, prior.MARKS = original_read, original_split, original_marks
    # build_mids drops bm1 from its local track; preserve the full fix12 state.
    for fid in MARKS:
        state['mids'][fid] = mids[fid]
    origins = read(BASE / 'pose-origin.json')
    for fid in MARKS:
        origins['frames'][fid] = {k: mids[fid]['record'][k] for k in
                                 ('hip_art_px', 'raw_lift_px', 'lift_px', 'landing_cap_applied')}
    origins['method'] = 'Unchanged fix12 pose_origin formula; v29g fall17_body_c2 left/right F1/F2; F2 min(raw_lift,12).'
    write('pose-origin.json', origins)
    write('build-state.json', state)
    return state


def measure_arms(fid, row):
    """Count sampled visible body pixels inside reviewed native-source polygons."""
    record = row['record']; factor = record['body_calibration']['factor']
    origin, offset = np.array(record['body_crop_origin']), np.array(record['body_offset_px'])
    # Recover the exact sampler origin from the inherited audited hip position.
    local_hip = np.array(MARKS[fid]['hip']) - origin
    shift = np.array(row['hip']) - (local_hip * factor + offset) / DENSITY
    body = image(OUT / 'source' / f'{fid}-body-corrected.png')
    alpha = np.asarray(body)[..., 3] > 0
    result = {}
    for name, polygon in ARM_REGIONS[fid].items():
        points = (np.array(polygon) - origin) * factor / DENSITY + offset / DENSITY + shift
        roi = Image.new('L', body.size)
        ImageDraw.Draw(roi).polygon([tuple(p) for p in points], fill=255)
        mask = (np.asarray(roi) > 0) & alpha
        yy, xx = np.nonzero(mask)
        result[name] = dict(native_polygon=[list(p) for p in polygon], sampled_polygon=points.tolist(),
                            visible_pixels=int(mask.sum()),
                            bbox=[int(xx.min()), int(yy.min()), int(xx.max()) + 1, int(yy.max()) + 1] if len(xx) else None)
    return result


def landing_checks(jumps):
    before = read(BASE / 'timing.json')['jump']; rows = {}
    for name in ('NEW', 'double_jump'):
        rows[name] = {}
        for label, ticks, folder in (('fix12', before[name], BASE), ('fix13', jumps[name], OUT)):
            i = next(i for i, tick in enumerate(ticks) if tick['segment'] == 'jump_land')
            pair = ticks[i-1:i+1]
            soles = [image(folder / 'frames' / f'{t["id"]}.png').getbbox()[3] - 1 for t in pair]
            world = [330 - 158 - round(t['render_height_px']) + sole for t, sole in zip(pair, soles)]
            rows[name][label] = dict(ticks=[i, i+1], ids=[t['id'] for t in pair],
                                    sole_local_y_px=soles, sole_world_y_px=world,
                                    downward_step_px=world[1]-world[0],
                                    render_height_px=[t['render_height_px'] for t in pair],
                                    physics_height_px=[t['height_px'] for t in pair],
                                    pose_lift_px=[t['pose_lift_px'] for t in pair])
        rows[name]['reduction_px'] = rows[name]['fix12']['downward_step_px'] - rows[name]['fix13']['downward_step_px']
    return rows


def arm_zoom(drawings, arms):
    # Include the complete upper silhouettes, both fists and the back weapon.
    crop = (45, 35, 150, 115)
    tile = (crop[2] - crop[0], crop[3] - crop[1] + 20)
    sheet = Image.new('RGB', (tile[0]*2, tile[1]), BG)
    draw = ImageDraw.Draw(sheet); draw.fontmode = '1'
    for col, fid in enumerate(MARKS):
        draw.text((col*tile[0]+4, 4), f'{fid} | upper body', fill=preview.TEXT)
        im = drawings[fid].crop(crop)
        sheet.paste(im, (col*tile[0], 20), im)
        for region in arms[fid].values():
            x0, y0, x1, y1 = region['bbox']
            assert crop[0] <= x0 < x1 <= crop[2] and crop[1] <= y0 < y1 <= crop[3]
    sheet.resize((sheet.width*6, sheet.height*6), Image.Resampling.NEAREST).save(OUT / 'fall-arms-zoom.png')


def report(timing):
    integrity = timing['integrity']; arms = read(OUT / 'arm-audit.json')
    lines = ['# Final falling arm pose preview — fix13', '',
             'Offline previews only. No game integration, execution or confirmation of feel. No network, new original art, browser, computer-use, commits, pushes or branch switches.', '',
             '## Sources and scope', '',
             'Use only the specified `v29g/raw/fall17_body_c2.png`: left pose F1, right pose F2. Temporarily adapt source, native-coordinate annotations and state loading to call `fix12.build_mids()` directly. Reuse the splitting, scaling, sampling, color correction and weapon composition pipeline. The finally block restores the temporary adapters.',
             'Keep the full fix12 track, alignment, bm1 and other mids. Of 54 frames/ PNG files only F1/F2 change; the other 52 retain their bytes. Copy VFX directly and check byte identity. Timing, physical height/speed, lunges, cloud, events and all clip parameters follow fix12.',
             'jump_fall still plays F1×6 then holds F2; jump_fall_long uses F2. Double jump retains the running jump, R1–R8 roll and D5 before F1/F2. NOW reads the game/ sprites at the start of this pass.', '',
             '## Head, weapon and lift', '',
             'Use the original 120 px density, area_sharp and full tone_correct. Match head to L3; canvas 200×175, pivot (100,158), sole pixels y=157. Check that the high-resolution pre-sampling canvas and sampled canvas preserve all body pixels.',
             'Round the corrected hair centroid +(-21,-8) for weapon placement. Retain assertions on connection, occlusion, cut end and unchanged body pixels. Search ±3 px per axis in the original order only if assertions fail.',
             'raw_lift=(local hip × calibrated scale + placement offset).y/DENSITY−90.40323237942081. F1 uses raw_lift. F2 uses min(raw_lift,12). pose-origin.json records landing_cap_applied.', '',
             '| Frame | Head scale error | Hair centroid | Weapon top left | Weapon adjustment | Raw lift / px | Final lift / px | Cap applied |',
             '|---|---:|---|---|---|---:|---:|---|']
    for fid in MARKS:
        row = timing['mids'][fid]; r = row['record']
        centroid = [round(v, 3) for v in r['hair_centroid_px']]
        lines.append(f"| {fid} | {row['head_error_pct']:+.3f}% | {centroid} | {r['back_tool_top_left']} | {r['anchor_adjustment_px']} | {r['raw_lift_px']:.6f} | {r['lift_px']:.6f} | {r['landing_cap_applied']} |")
    for fid in MARKS:
        v = timing['mids'][fid]['record']['visibility']
        lines += ['', f"{fid}: total weapon overlap {v['overlap_pixels']} px, lower-half overlap {v['lower_half_overlap_pixels']} px, visible {v['visible_pixels']} px. Character/weapon composite has {v['output_components']} connected components; failed connection assertions: {v['failures']}."]
    lines += ['', '## Arms after 120 px sampling', '',
              '"Left hand" means the larger fist on the left of the image, without inferring anatomical handedness. Pixel counts intersect the manually marked fist/exposed forearm polygons with the corrected body alpha after applying identical scaling, placement and sampling origin. Weapon, background and upper arm are excluded. Raster boundaries may differ by about 1 px. Full polygons and counts are in arm-audit.json.', '',
              '| Frame | Visible left fist pixels | Left fist bbox (exclusive lower right) | Visible right fist pixels | Visible left forearm pixels |',
              '|---|---:|---|---:|---:|']
    for fid in MARKS:
        a = arms[fid]
        lines.append(f"| {fid} | {a['screen_left_fist']['visible_pixels']} | {a['screen_left_fist']['bbox']} | {a['screen_right_fist']['visible_pixels']} | {a['screen_left_forearm']['visible_pixels']} |")
    lines += ['', '## Sole drop at single- and double-jump landing', '',
              'From the last F2 tick to the first j6 tick: world sole y=330−158−round(render_height_px)+local sole y. Values in art px double at 2× GIF scale. The fixed physical trajectory contributes its per-tick descent, so the pose alone does not explain the change.', '',
              '| Action | Tick (1-based) | fix12 / px | fix13 / px | Reduction / px |',
              '|---|---|---:|---:|---:|']
    for name, label in (('NEW', 'Single jump'), ('double_jump', 'Double jump')):
        r = timing['landing'][name]; a, b = r['fix12'], r['fix13']
        lines.append(f"| {label} | {b['ticks'][0]} → {b['ticks'][1]} | {a['downward_step_px']} | {b['downward_step_px']} | {r['reduction_px']} |")
    lines += ['', '## Full color correction and limitations', '',
              'Apply the original correction to all five body materials and check P10/median against idle within ±4. Retain the fix12 scarf palette distribution and blue/red checks. Both hair types receive full CDF correction. For gray hair samples where four ±4 limits cannot be met, retain the original enumeration proof and record the exception.']
    if not timing['tone_exceptions']:
        lines += ['', 'All five body materials and both hair types on F1/F2 meet their thresholds this pass, without gray-hair exceptions.']
    for e in timing['tone_exceptions']:
        proof, errors = e['proof'], e['errors']
        lines += ['', f"{e['id']} material {e['material']} has {e['n']} pixels; its four errors (P10/median/P90/mean) are " +
                  ' / '.join(f"{errors[k]:+.3f}" for k in ('p10', 'median', 'p90', 'mean')) +
                  f". Of {proof['mappings_checked']} same-family monotone mappings, {proof['feasible_mappings']} meet all four ±4 limits. The theoretical minimum maximum error is {proof['minimum_possible_max_error']:.3f}. The original CDF optimum and mask are retained without splitting equal-color pixels."]
    lines += ['', '## Frame-by-frame visual review', '']
    visual = OUT / 'visual-review.md'
    lines.append(visual.read_text(encoding='utf-8') if visual.exists() else 'Frame-by-frame review is pending. Visual acceptance remains open.')
    lines += ['', '## Integrity and reproduction', '',
              f"The baseline covers {integrity['protected_files']} protected files including {integrity['game_files']} in game/ (hidden directories and untracked files included). File set and SHA-256 hashes are unchanged, including all 128 files in fix12/. Branch and HEAD match initial-branch.txt / initial-head.txt. Existing uncommitted work was preserved.", '',
              'GIFs use 2× nearest-neighbor, dark gray backgrounds and English labels. Per-frame decoded timing and RGB match fix12 except on ticks containing F1/F2. The entire NOW column matches. slow4 matches normal RGB frame by frame at exactly 4× the duration per frame. fall-sheet shows L3, F1, F2 and j6 side by side at 3×. fall-arms-zoom shows both upper bodies at 6×.', '',
              '| GIF | Ticks | Duration / ms |', '|---|---:|---:|']
    for f in timing['files']:
        lines.append(f"| {f['file']} | {f['tick_count']} | {f['duration_ms']} |")
    lines += ['', 'Run from the repository root:', '', '```powershell',
              '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix13/build_fix13.py',
              '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix13/build_fix13.py --check', '```', '',
              '`--previews` rebuilds previews from saved frames. `--report` updates the report only. All outputs stay in fix13/. baseline.json preserves the starting hashes without automatic reset.', '']
    (OUT / 'report.md').write_text(tone.english_material_names('\n'.join(lines)), encoding='utf-8')


def main():
    if '--check' in sys.argv:
        check_outputs(); return
    if '--report' in sys.argv:
        report(read(OUT / 'timing.json')); return
    old.protected_check()
    for folder in ('frames', 'source'):
        (OUT / folder).mkdir(exist_ok=True)
    if '--previews' in sys.argv:
        state = read(OUT / 'build-state.json')
    else:
        for p in (BASE / 'frames').glob('*.png'):
            shutil.copyfile(p, OUT / 'frames' / p.name)
        shutil.copytree(BASE / 'vfx', OUT / 'vfx', dirs_exist_ok=True)
        state = build_falls()
    manifest = read(ROOT / 'game/assets/characters/elias/manifest.json')
    drawings = preview.load_drawings(manifest)
    drawings.update({p.stem: image(p) for p in (HERE / 'fix8/frames').glob('*.png')})
    drawings.update({p.stem: image(p) for p in (OUT / 'frames').glob('*.png')})
    now_drawings = drawings.copy()
    for name in ('jump_takeoff', 'jump_rise', 'jump_apex', 'jump_fall', 'jump_fall_long', 'jump_land'):
        clip = manifest['clips'][name]
        strip = image(ROOT / 'game/assets/characters/elias' / clip['sheet']); w, h = clip['frame_size']
        for i, frame in enumerate(clip['frames']):
            now_drawings[frame['drawing'].removeprefix('move_')] = strip.crop((i*w, 0, (i+1)*w, h))
    arms = {fid: measure_arms(fid, state['mids'][fid]) for fid in MARKS}
    write('arm-audit.json', arms)
    old.contact_sheet(drawings, ['L3', 'F1', 'F2', 'j6'], 'fall-sheet.png', 3, 4)
    arm_zoom(drawings, arms)
    jumps, files = prior.jump_previews(drawings, state['mids'], now_drawings)
    timing = read(BASE / 'timing.json')
    timing.update(jump=jumps, mids=state['mids'], landing=landing_checks(jumps),
                  tone_exceptions=prior.tone_exceptions(state['mids']), files=files,
                  integrity=old.protected_check())
    write('timing.json', timing)
    report(timing)
    check_outputs()


if __name__ == '__main__':
    main()
