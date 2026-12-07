"""Check fix17/fix18/fix22 pixels; only run_stop frames and retime may change.

Use --snapshot with a fresh --baseline before export; existing baselines are never overwritten.
"""
import argparse
import hashlib
import json
import math
import re
import shutil
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
ASSETS = ROOT / 'game/assets/characters/elias'
SOURCE = HERE / 'final_move'
FRAMES = HERE / 'out_final_bh120/frames'
EVIDENCE = ROOT / 'production/qa/evidence/elias-move-2026-11-22'
# Independent acceptance values, rather than importing the exporter's timeline.
MOVE = {
    'jump_rise': (['jr1', 'L2', 'jr2'], [3, 5, 1], None, False),
    'jump_land': (['j6', 'jl', 'jl2'], [2, 2, 2], 'idle', False),
    'jump_fall': (['ja1'] * 7, [1] * 6 + [8], None, False),
    'jump_fall_long': (['ja1'], [6], None, False),
    'run_start': (['rs1', 'rs2', 'rs3'], [3, 3, 3], 'run', False),
    'run_stop': (['st1', 'st2', 'st3'], [3, 2, 3], 'idle', False),
}
ATTACK = {'attack_1', 'attack_2', 'attack_3'}
TARGET = set(MOVE) | {'deflect', 'run'}
ALLOWED = {name: {'frames', 'retime'} if name == 'run_stop' else set() for name in TARGET}
CLOUD = 'double_jump_cloud'


def read(path):
    return json.loads(path.read_text(encoding='utf-8'))


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def hashes(folder):
    return {p.relative_to(folder).as_posix(): sha(p) for p in sorted(folder.rglob('*.png'))}


def source_hashes():
    return {str(p.relative_to(SOURCE)): sha(p) for name in ('fix3', 'fix8', 'fix15', 'fix17', 'fix18', 'fix21', 'fix22', 'pixel')
            for p in sorted((SOURCE / name).rglob('*')) if p.is_file()}


def mask_allowed_values(raw):
    """Mask allowed field values only; retain surrounding bytes and all other fields."""
    text, decoder, spans = raw.decode('utf-8'), json.JSONDecoder(), []
    for name in TARGET:
        match = re.search(r'^  "' + name + r'": ', text, re.M)
        start = match.end()
        _, length = decoder.raw_decode(text[start:])
        block = text[start:start + length]
        fields = ALLOWED[name] & json.loads(text)['clips'][name].keys()
        for field in fields:
            match = re.search(r'^   "' + field + r'": ', block, re.M)
            assert match, (name, field)
            _, length = decoder.raw_decode(block[match.end():])
            spans.append((start + match.end(), length, '{}'))
    for start, length, value in sorted(spans, reverse=True):
        text = text[:start] + value + text[start + length:]
    return text.encode('utf-8')


def cell(sheet, size, index):
    w, h = size
    return sheet.crop((index * w, 0, (index + 1) * w, h))


def same_pixels(actual, expected, label):
    assert actual.size == expected.size, (label, actual.size, expected.size)
    assert actual.tobytes() == expected.tobytes(), label + ': RGBA mismatch'


def check(baseline):
    before_dir = baseline / 'game_assets'
    old, manifest = read(before_dir / 'manifest.json'), read(ASSETS / 'manifest.json')
    before, after = hashes(before_dir), hashes(ASSETS)
    vfx = read(SOURCE / 'fix15/vfx/manifest.json')['clips']
    timing17 = read(SOURCE / 'fix17/timing.json')
    timing18 = read(SOURCE / 'fix18/timing.json')['new_clips']
    cloud = read(SOURCE / 'fix8/vfx/manifest.json')
    cloud_path = 'vfx/' + cloud['file']
    permitted = {old['clips']['run_stop']['sheet']}
    changed = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
    assert set(changed) <= permitted, ('unexpected exported PNG changes', set(changed) - permitted)
    assert after.keys() == before.keys(), 'Exported PNG set changed'
    for path in before_dir.rglob('*'):
        if path.is_file() and path.suffix != '.png' and path.name != 'manifest.json':
            relative = path.relative_to(before_dir)
            assert (ASSETS / relative).read_bytes() == path.read_bytes(), str(relative) + ': non-target file changed'
    assert mask_allowed_values((before_dir / 'manifest.json').read_bytes()) == mask_allowed_values(
        (ASSETS / 'manifest.json').read_bytes()), 'Manifest bytes outside allowed values changed'
    assert read(baseline / 'approved-source-hashes.json') == source_hashes(), 'Approved sources changed'
    checked = []
    origin = read(SOURCE / 'fix15/pose-origin.json')['frames']
    origin.update({key: row['record'] for key, row in timing17['mids'].items()})
    expected_totals = dict(jump_rise=9, jump_land=6, jump_fall=14, jump_fall_long=6,
                           deflect=26, run_start=9, run_stop=8, run=48)
    assert manifest['clips']['attack_1']['chain_from'] == 34
    assert manifest['clips']['attack_2']['chain_from'] == 27
    for name in sorted(TARGET):
        clip, previous = manifest['clips'][name], old['clips'][name]
        assert clip['ticks'] == expected_totals[name], name
        assert sum(f['ticks'] for f in clip['frames']) == clip['ticks'], name
        assert {k: v for k, v in clip.items() if k not in ALLOWED[name]} == {
            k: v for k, v in previous.items() if k not in ALLOWED[name]}, name + ': unlisted metadata'
        assert clip['events'] == previous['events'], name + ': events changed'
        assert not {'preview_only', 'source_sheet', 'frame_files', 'hold_after', 'fall', 'physics_source'} & clip.keys(), name
        if name in MOVE:
            ids, ticks, nxt, loop = MOVE[name]
            assert [f['drawing'] for f in clip['frames']] == ['move_' + fid for fid in ids], name
            assert [f['ticks'] for f in clip['frames']] == ticks, name
            assert (clip['next'], clip['loop'], clip['cancel_from'], clip['hold_last']) == (
                nxt, loop, 4 if name == 'jump_land' else 0,
                name in ('jump_rise', 'jump_fall', 'jump_fall_long')), name
        elif name == 'deflect':
            approved = timing17['new_clips'][name]
            assert clip['ticks'] == approved['ticks'] == 26
            for frame, expected in zip(clip['frames'], approved['frames'], strict=True):
                for key in ('drawing', 'ticks', 'dx', 'vx'):
                    assert frame[key] == expected[key], (name, key)
                assert not {'dx_per_tick', 'vx_per_tick'} & frame.keys(), 'Keep the supported averaged recoil vx'
            assert math.isclose(sum(f['dx'] for f in clip['frames']), -11), 'deflect recoil distance'
        else:
            assert clip == read(SOURCE / 'fix21/timing.json')['clip'], 'run timing/events/dust'
            assert clip['frame_size'] == [228, 135] and manifest['character_canvas']['pivot'] == [114, 133]
            assert [f['ticks'] for f in clip['frames']] == [1] * 48
        if name == 'run_start':
            assert clip['frames'] == timing17['old_clips'][name]['frames'], 'run_start approved reference frames'
            assert clip['retime'] == 'CODEX_TASK_run-start-retime-2026-11-22.md'
        if name == 'run_stop':
            assert clip['retime'] == 'CODEX_TASK_run-stop-retime-2026-11-22.md'
            assert clip['frame_size'] == [200, 175] and clip['pivot'] == [100, 158]
            assert all(f['phase'] == 'recovery' and f['y_ref'] == 0.0 for f in clip['frames'])
        if name in ('run_start', 'run_stop'):
            reference = timing17['old_clips'][name]
            reference_dx = [f['dx'] / f['ticks'] for f in reference['frames'] for _ in range(f['ticks'])]
            reference_dx += [0.0] * (clip['ticks'] - len(reference_dx))
            cursor = 0
            for frame in clip['frames']:
                delta = sum(reference_dx[cursor:cursor + frame['ticks']])
                assert math.isclose(frame['dx'], delta, abs_tol=1e-9), (name, cursor, 'reference displacement')
                assert all(math.isclose(v * frame['ticks'] / 120, delta, abs_tol=1e-9) for v in frame['vx'])
                cursor += frame['ticks']
        size = tuple(clip['frame_size'])
        sheet = Image.open(ASSETS / clip['sheet']).convert('RGBA')
        prior_sheet = Image.open(before_dir / previous['sheet']).convert('RGBA')
        assert sheet.size == (size[0] * len(clip['frames']), size[1]), name
        for i, frame in enumerate(clip['frames']):
            assert frame['phase'] == previous['frames'][0]['phase'], (name, 'gameplay phase')
            assert not {'preview_only', 'frame_file'} & frame.keys(), (name, 'preview field')
            fid = frame['drawing'].removeprefix('move_').removeprefix('deflect_')
            shift, source_label = 0, ''
            if name == 'run':
                source_path = SOURCE / 'fix22/frames' / (frame['drawing'] + '.png')
                source = Image.open(source_path).convert('RGBA')
                source_label = str(source_path.relative_to(SOURCE))
            elif name in ('jump_fall', 'jump_fall_long'):
                approved = timing18[name]['frames'][i]
                for key in ('drawing', 'ticks', 'dx', 'vx', 'pose_lift_px', 'baked_shift_y_px'):
                    assert frame[key] == approved[key], (name, key)
                shift = approved['baked_shift_y_px']
                source = Image.open(SOURCE / 'fix18/frames/ja1.png').convert('RGBA')
                source_label = 'fix18/frames/ja1.png'
                assert shift == -round(approved['pose_lift_px'])
            elif fid in timing17['mids']:
                source_path = SOURCE / 'fix17/frames' / (fid + '.png')
                source = Image.open(source_path).convert('RGBA')
                source_label = str(source_path.relative_to(SOURCE))
                shift = -round(origin[fid]['lift_px']) if name.startswith('jump_') else 0
            elif name == 'jump_rise':
                source = Image.open(SOURCE / 'fix8/frames/L2.png').convert('RGBA')
                source_label, shift = 'fix8/frames/L2.png', -round(origin['L2']['lift_px'])
            else:
                # Retained drawings are independently frozen in the pre-export strip.
                previous_index = next(j for j, f in enumerate(previous['frames']) if f['drawing'] == frame['drawing'])
                source = cell(prior_sheet, size, previous_index)
                source_label = 'baseline/' + previous['sheet'] + '#' + str(previous_index)
            x0, y0, x1, y1 = source.getbbox()
            assert 0 <= x0 < x1 <= size[0] and 0 <= y0 + shift < y1 + shift <= size[1], (name, i, 'crop')
            expected = Image.new('RGBA', size)
            expected.paste(source, (0, shift))
            actual = cell(sheet, size, i)
            same_pixels(actual, expected, name + '/' + str(i))
            if name in ('run_start', 'run_stop'):
                same_pixels(actual, Image.open(SOURCE / 'pixel' / (fid + '.png')).convert('RGBA'),
                            name + '/pixel/' + fid)
            same_pixels(actual.transpose(Image.Transpose.FLIP_LEFT_RIGHT),
                        expected.transpose(Image.Transpose.FLIP_LEFT_RIGHT), 'left ' + name + '/' + str(i))
            if name in ('jump_fall', 'jump_fall_long'):
                baked = Image.open(SOURCE / 'fix18' / timing18[name]['frames'][i]['frame_file']).convert('RGBA')
                same_pixels(actual, baked, name + '/approved baked ' + str(i))
            checked.append(dict(clip=name, drawing=frame['drawing'], source=source_label, offset=[0, shift], ticks=frame['ticks']))
    same_pixels(Image.open(ASSETS / manifest['clips']['jump_fall']['sheet']).convert('RGBA'),
                Image.open(SOURCE / 'fix18/jump_fall.png').convert('RGBA'), 'approved fall strip')
    fall_origin = read(SOURCE / 'fix18/pose-origin.json')['frames']['ja1']
    assert [f['pose_lift_px'] for f in manifest['clips']['jump_fall']['frames']] == fall_origin['ramp_lift_px']
    for name in ('double_jump_rise', 'double_jump_apex'):
        assert [f['drawing'] for f in manifest['clips'][name]['frames']] == ['move_D5'], name
    assert not any(f['drawing'] in {'move_D1', 'move_D2', 'move_D3', 'move_D4', 'move_F1', 'move_F2'}
                   for clip in manifest['clips'].values() for f in clip['frames']), 'Obsolete air drawings referenced'
    alignment = read(SOURCE / 'fix3/alignment.json')
    hips = {key: item['hip_after_relative'] for key, item in alignment['frames'].items()}
    hips['armed_b00'] = alignment['idle']['hip_relative_x']
    transitions, known, anchors = [], [], []
    for name in sorted(ATTACK):
        clip = manifest['clips'][name]
        assert clip['frame_size'] == [304, 151] and clip['pivot'] == [152, 149], name
        sheet = Image.open(ASSETS / clip['sheet']).convert('RGBA')
        assert sheet.size == (304 * len(clip['frames']), 151), name
        keys = [f['drawing'] for f in clip['frames'] if f['drawing'] in hips]
        for key in keys:
            source = Image.open(SOURCE / 'fix15/frames' / (key + '.png')).convert('RGBA')
            bottom = source.getbbox()[3] - 1
            feet = [x + 0.5 for x, alpha in enumerate(source.getchannel('A').crop(
                (0, bottom, 304, bottom + 1)).getdata()) if alpha]
            foot_x = sum(feet) / len(feet)
            mirrored_pivot = 304 - clip['pivot'][0]
            assert (304 - foot_x) - mirrored_pivot == -(foot_x - clip['pivot'][0])
            anchors.append(dict(clip=name, drawing=key, right_hip_x=hips[key], left_hip_x=-hips[key],
                right_foot_x=foot_x - clip['pivot'][0], left_foot_x=-(foot_x - clip['pivot'][0]),
                foot_boundary_y=bottom + 1 - clip['pivot'][1], pivot=clip['pivot']))
        entry = 'armed_b00' if name == 'attack_1' else 'combo_c6'
        for a, b in zip([entry] + keys, keys + ['armed_b00']):
            delta = hips[b] - hips[a]
            row = dict(clip=name, a=a, b=b, right_delta_x=delta, left_delta_x=-delta)
            if (a, b) == ('combo_c6', 'armed_b00'):
                known.append(row)
            else:
                assert abs(delta) <= 6, ('pelvis x discontinuity', row)
                transitions.append(row)
    for a, b in [('combo_c6', 'combo_b2'), ('combo_c6', 'combo_t2')]:
        delta = hips[b] - hips[a]
        assert abs(delta) <= 6, (a, b, delta)
        transitions.append(dict(a=a, b=b, right_delta_x=delta, left_delta_x=-delta))
    for name, entry in vfx.items():
        assert manifest['clips'][name]['vfx'] == entry, name + ': VFX metadata'
        for layer in ('front', 'back'):
            if layer in entry:
                path = entry[layer]
                assert (ASSETS / path).read_bytes() == (SOURCE / 'fix15/vfx' / Path(path).name).read_bytes(), path
    assert manifest['vfx'][CLOUD] == dict(strip=cloud_path, frame_size=cloud['frame_size'],
        pivot=cloud['pivot'], frame_ticks=cloud['frame_ticks'], loop=False)
    assert (ASSETS / cloud_path).read_bytes() == (SOURCE / 'fix8/vfx' / cloud['file']).read_bytes(), 'cloud alpha/bytes'
    result = dict(passed=True, checked_cells=checked, changed_exported_pngs=changed,
        checked_cell_count=len(checked), unchanged_exported_pngs=len(after) - len(changed), non_target_manifest_byte_identical=True,
        approved_sources_byte_identical=True, pelvis_transitions=transitions, known_pelvis_exceptions=known,
        mirrored_anchors=anchors,
        pelvis_method='Existing attack fix3 landmarks checked unchanged; target move cells use exact approved pixels, with no new landmark estimates.',
        mirrored_pivot='Parent scale.x=-1 negates pivot-relative x; anchor remains fixed.', exported_sha256=after)
    EVIDENCE.mkdir(parents=True, exist_ok=True)
    (EVIDENCE / 'run-stop-pixel-checks.json').write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(json.dumps({k: v for k, v in result.items() if k not in (
        'checked_cells', 'exported_sha256', 'pelvis_transitions', 'mirrored_anchors')}, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--baseline', type=Path, default=ROOT / '.scratch/run-stop-export-baseline')
    parser.add_argument('--snapshot', action='store_true')
    args = parser.parse_args()
    if args.snapshot:
        if args.baseline.exists():
            raise SystemExit('Refusing to overwrite baseline: ' + str(args.baseline))
        shutil.copytree(ASSETS, args.baseline / 'game_assets')
        (args.baseline / 'approved-source-hashes.json').write_text(json.dumps(source_hashes(), indent=2), encoding='utf-8')
        print('Saved pre-export baseline:', args.baseline)
    else:
        check(args.baseline)
