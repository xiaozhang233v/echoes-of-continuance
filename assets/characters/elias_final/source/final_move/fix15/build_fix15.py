"""Offline fix15: fix14 with semantic fall masks and seven-interval descent."""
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
BASE = HERE / 'fix14'
sys.path.insert(0, str(HERE / 'fix13'))
import build_fix13 as prior
from check_acceptance import inspect

old, tone, preview = prior.old, prior.tone, prior.preview
np, Image, cm, ROOT = prior.np, prior.Image, prior.cm, prior.ROOT
read, write, image = prior.read, prior.write, prior.image
prior.OUT = prior.prior.OUT = prior.prior.previous.OUT = old.OUT = OUT
sys.path.insert(0, str(HERE / 'fix8'))
from build_weapons import recover_body
from PIL import ImageDraw


def fall_reference():
    """Pool the two specified references by pixel, excluding the visible tool."""
    positions = read(HERE / 'fix8/back_track.json')['back_tool_positions']
    master = np.asarray(image(HERE / 'back_tool_pixel.png'))
    pixels, masks, audit = [], [], {}
    for fid in ('L4', 'L5'):
        body, removed = recover_body(image(HERE / 'fix8/frames' / f'{fid}.png'), master, positions[fid])
        im = Image.fromarray(body)
        labels = tone.materials(im)
        pixels.append(body); masks.append(labels)
        audit[fid] = dict(source=f'fix8/frames/{fid}.png', removed_matching_tool_pixels=removed,
                         materials=tone.stats(im, labels) | tone.stats(im, labels, tone.HAIR))
    im = Image.fromarray(np.concatenate(pixels, axis=1))
    labels = np.concatenate(masks, axis=1)
    return im, labels, audit


def material_labels(fid, source, reference, reference_labels):
    """Freeze color classification, then apply the reviewed anatomical polygons."""
    labels = np.array(Image.open(BASE / 'source' / f'{fid}-material-labels.png'))
    rgb = np.asarray(reference)[..., :3].astype(float)
    saturation = (rgb.max(-1) - rgb.min(-1)) / np.maximum(rgb.max(-1), 1)
    distribution = {str(k): np.percentile(saturation[reference_labels == k], [0, 10, 50, 90, 100]).tolist()
                    for k in (1, 2)}
    threshold = (distribution['1'][-1] + distribution['2'][0]) / 2
    rgb = np.asarray(source)[..., :3].astype(float)
    saturation = (rgb.max(-1) - rgb.min(-1)) / np.maximum(rgb.max(-1), 1)
    candidates = np.isin(labels, [1, 2])
    labels[candidates] = np.where(saturation[candidates] <= threshold, 1, 2)
    ix = tone.indices(source)
    valid = (ix >= 0) & (ix < 29) & ~np.isin(labels, [6, 7])
    for region in read(OUT / 'material-masks.json')['frames'][fid]:
        stencil = Image.new('1', source.size)
        ImageDraw.Draw(stencil).polygon([tuple(p) for p in region['polygon']], fill=1)
        labels[np.asarray(stencil) & valid] = region['material']
    return labels, dict(reference_saturation_percentiles=distribution, threshold=threshold)


def material_overlay(reference, reference_labels):
    colors = np.array([[50,55,64], [75,160,245], [220,120,45], [160,80,180],
                       [235,220,80], [245,120,150], [110,65,35], [160,170,180]], dtype=np.uint8)
    sheet = Image.new('RGB', (200 * 3, 205), (25,30,35))
    draw = ImageDraw.Draw(sheet)
    for i, fid in enumerate(('L4', 'F1', 'F2')):
        body = np.asarray(reference)[:, :200] if fid == 'L4' else np.asarray(image(OUT / 'source' / f'{fid}-body-pixel.png'))
        labels = reference_labels[:, :200] if fid == 'L4' else np.asarray(Image.open(OUT / 'source' / f'{fid}-material-labels.png'))
        rgb = colors[labels]; rgb[body[..., 3] == 0] = (25,30,35)
        sheet.paste(Image.fromarray(rgb), (i * 200, 15))
        draw.text((i * 200 + 8, 2), fid, fill='white')
    draw.text((8,190), '1 cloth / 2 leather / 3 boots / 4 scarf / 5 skin / 6-7 hair', fill='white')
    sheet.resize((sheet.width * 6, sheet.height * 6), Image.Resampling.NEAREST).save(OUT / 'material-overlay.png')


def retone():
    state = read(BASE / 'build-state.json')
    reference, reference_labels, refs = fall_reference()
    idle, idle_labels = tone.idle_reference()
    target = tone.stats(idle, idle_labels) | tone.stats(idle, idle_labels, tone.HAIR)
    original_materials, original_head = tone.materials, tone.head_box
    masks = {}
    for fid in ('F1', 'F2'):
        masks[fid], color_rule = material_labels(fid, image(BASE / 'source' / f'{fid}-body-pixel.png'), reference, reference_labels)
    tone.materials = lambda im, exclude=None, fid=None: masks[fid].copy() if fid in masks else original_materials(im, exclude, fid)
    tone.head_box = lambda im, fid=None, exclude=None: state['mids'][fid]['head_box'] if fid in masks else original_head(im, fid, exclude)
    exceptions = []
    try:
        for fid in ('F1', 'F2'):
            row = state['mids'][fid]
            # Use the exact saved input to fix13's tone_correct, before correction.
            body, labels, audit = tone.correct(image(BASE / 'source' / f'{fid}-body-pixel.png'), fid,
                                               exclude=np.zeros((175, 200), dtype=bool))
            assert np.array_equal(labels, masks[fid])
            Image.fromarray(labels).save(OUT / 'source' / f'{fid}-material-labels.png')
            before = image(BASE / 'source' / f'{fid}-body-corrected.png')
            assert np.array_equal(np.asarray(body)[..., 3], np.asarray(before)[..., 3])
            record = row['record']
            record['body_pixel_sha256'] = hashlib.sha256(body.tobytes()).hexdigest()
            full = cm.place_back_tool(image(HERE / 'back_tool_pixel.png'), body, record, record['back_tool_top_left'])
            body.save(OUT / 'source' / f'{fid}-body-corrected.png')
            full.save(OUT / 'frames' / f'{fid}.png')
            row['tone'] = audit
            stats = audit['after'] | audit['hair_after']
            for name, after in stats.items():
                errors = {key: after[key] - target[name][key] for key in ('p10', 'median', 'p90', 'mean')}
                if any(abs(v) > 4 + 1e-9 for v in errors.values()):
                    exceptions.append(dict(id=fid, material=tone.MATERIAL_LABELS[name], n=after['n'], errors=errors,
                                           existing_mapping=audit['curves'][name]))
    finally:
        tone.materials, tone.head_box = original_materials, original_head
    idle.save(OUT / 'source/reference-idle.png')
    Image.fromarray(idle_labels).save(OUT / 'source/reference-idle-labels.png')
    config = read(OUT / 'material-masks.json')
    config['color_rule'] = color_rule
    write('material-masks.json', config)
    material_overlay(reference, reference_labels)
    write('tone-reference.json', dict(references=refs, target=target, exceptions=exceptions,
          method='Unmodified tone_correct.correct and original idle_reference; L4/L5 used only to derive material saturation threshold.'))
    write('build-state.json', state)
    return state


def lift_table(state):
    f1, f2 = (state['mids'][fid]['record']['raw_lift_px'] for fid in ('F1', 'F2'))
    return [f1 - (f2 - 12.) * i / 7 for i in range(1, 7)]


def jump_previews(drawings, state, now_drawings):
    lifts = lift_table(state)
    original = preview.render_frame
    rendered_lifts = []

    def render(drawing, height, title, *args, **kwargs):
        if title.startswith('NEW | F1 | tick '):
            lift = lifts[len(rendered_lifts) % 6]
            height += lift - state['mids']['F1']['record']['lift_px']
            rendered_lifts.append(lift)
        return original(drawing, height, title, *args, **kwargs)

    preview.render_frame = render
    try:
        jumps, files = prior.prior.jump_previews(drawings, state['mids'], now_drawings)
    finally:
        preview.render_frame = original
    assert rendered_lifts == lifts * 2
    for name in ('NEW', 'double_jump'):
        falls = [t for t in jumps[name] if t['id'] == 'F1']
        assert len(falls) == 6
        for t, lift in zip(falls, lifts):
            t.update(pose_lift_px=lift, render_height_px=t['height_px'] + lift)
    return jumps, files


def fall_strip(timing, state):
    clip = timing['new_clips']['jump_fall']
    frames = []
    for f in read(HERE / 'fix13/timing.json')['new_clips']['jump_fall']['frames']:
        lifts = lift_table(state) if f['drawing'] == 'move_F1' else [12.] * f['ticks']
        assert len(lifts) == f['ticks']
        for lift in lifts:
            frames.append(dict(f, ticks=1, dx=f['dx'] / f['ticks'], pose_lift_px=lift,
                               baked_shift_y_px=-round(lift)))
    strip = Image.new('RGBA', (200 * len(frames), 175))
    for i, f in enumerate(frames):
        pose = image(OUT / 'frames' / (f['drawing'].removeprefix('move_') + '.png'))
        cell = Image.new('RGBA', pose.size)
        cell.paste(pose, (0, f['baked_shift_y_px']))
        assert np.count_nonzero(np.asarray(cell)[..., 3]) == np.count_nonzero(np.asarray(pose)[..., 3])
        strip.paste(cell, (200 * i, 0))
    strip.save(OUT / 'jump_fall.png')
    clip.update(frames=frames, sheet='jump_fall.png',
                frame_files=['frames/' + f['drawing'].removeprefix('move_') + '.png' for f in frames])
    # The double-jump fall reuses this exact strip after its unchanged R1-R8/D5.
    timing['new_clips']['double_jump']['fall_strip'] = 'jump_fall.png'
    timing['new_clips']['double_jump']['fall_lift_px'] = [f['pose_lift_px'] for f in frames]


def landing(jumps):
    result = {}
    before = read(BASE / 'timing.json')['jump']
    for name in ('NEW', 'double_jump'):
        result[name] = {}
        for label, ticks, folder in (('fix14', before[name], BASE), ('fix15', jumps[name], OUT)):
            i = next(i for i, t in enumerate(ticks) if t['segment'] == 'jump_land')
            pair = ticks[i-1:i+1]
            sole = [image(folder / 'frames' / f'{t["id"]}.png').getbbox()[3] - 1 for t in pair]
            world = [330 - 158 - round(t['render_height_px']) + y for t, y in zip(pair, sole)]
            result[name][label] = dict(ticks=[i, i+1], sole_world_y_px=world, downward_step_px=world[1]-world[0])
    return result


def brightness(folder, fid):
    a = np.asarray(image(folder / 'frames' / f'{fid}.png'))
    lum = (a[..., :3] @ tone.LUMA)[a[..., 3] > 0]
    return dict(mean=float(lum.mean()), below_90=float((lum < 90).mean()))


def report(timing):
    acceptance = timing['acceptance']; refs = read(OUT / 'tone-reference.json')
    status = 'Acceptance passed' if not acceptance['failures'] else 'Acceptance failed'
    lines = ['# Falling materials and sinking preview — fix15', '', f'**{status}.**', '',
             'Offline preview only. No game execution, integration or confirmation of feel. No network, new original art, browser, computer-use, commits, pushes or branch switches. This pass writes only to fix15/.', '',
             '## Scope and method', '',
             'Starting from fix14/build_fix14.py, correct only the F1/F2 material masks, restore the original fix13 idle reference and continue sinking interpolation through F2. Reuse saved body-pixel inputs, tone_correct.correct, weapon composition and per-tick/GIF outputs without resampling, redrawing poses or introducing a new pipeline.', '',
             'First find the HSV saturation boundary from L4/L5 dark clothing/leather colors after removing the visible weapon: maximum for dark clothing 0.236559140, minimum for leather 0.258064516, midpoint 0.247311828. Low-saturation gray-brown/olive counts as dark clothing, more saturated orange-brown as leather. Use source and pixel-coordinate views to correct sleeves, jacket, trousers, belt/cross-body strap/leg-wrap polygons frame by frame. Freeze the masks before recoloring. material-masks.json stores polygons, color distributions and thresholds.', '',
             'Some workwear highlights were classified as light fabric, skin neighborhood or unclassified. The corresponding polygons restore them to dark clothing. Exclude transparency, outline, cyan and hair from polygon edits. Keep existing proxy classes elsewhere: light shoulder/knee armor can still appear as light fabric, skin or unclassified. No new armor material was introduced. material-overlay.png shows L4, F1 and F2 materials at 6× nearest-neighbor, with the legend below.', '',
             'L4/L5 determine only classification thresholds and acceptance ratios. The color target remains tone.idle_reference(). Temporary materials/head_box overrides affect only F1/F2. Idle uses the original functions. tone-reference.json and source/reference-idle*.png store the actual references and statistics.', '',
             '## Material pixel counts (masks frozen before recoloring)', '',
             '| Material / overlay color | L4 | F1 before | F1 after | F2 before | F2 after |',
             '|---|---:|---:|---:|---:|---:|']
    colors = {1:'Blue',2:'Orange',3:'Purple',4:'Yellow',5:'Pink',6:'Brown',7:'Gray'}
    for key, name in (tone.NAMES | tone.HAIR).items():
        counts = []
        for fid in ('F1', 'F2'):
            for folder in (BASE, OUT):
                labels = np.asarray(Image.open(folder / 'source' / f'{fid}-material-labels.png'))
                counts.append(int((labels == key).sum()))
        lines.append(f"| {name} / {colors[key]} | {refs['references']['L4']['materials'][name]['n']} | " + ' | '.join(map(str, counts)) + ' |')
    lines += ['', '| Frame | Dark clothing/leather | Difference from L4 | Requirement |', '|---|---:|---:|---|']
    for fid, row in acceptance['materials'].items():
        lines.append(f"| {fid} | {row['ratio']:.9f} | {row['relative_to_L4']:+.3%} | ±30% |")
    lines += ['', f"L4 dark clothing/leather=620/739={acceptance['reference_cloth_leather_ratio']:.9f}. Compare the ratio of the two pixel counts.", '',
              '## Brightness table', '', '| Frame | Mean before | Mean after | Before <90 | After <90 |', '|---|---:|---:|---:|---:|']
    for fid in ('L3', 'L4', 'L5', 'F1', 'F2', 'j6'):
        folder = BASE if fid in ('F1', 'F2') else HERE / 'fix8'
        a = brightness(folder, fid); b = brightness(OUT, fid) if fid in ('F1', 'F2') else a
        lines.append(f"| {fid} | {a['mean']:.6f} | {b['mean']:.6f} | {a['below_90']:.6f} | {b['below_90']:.6f} |")
    lines += ['', 'Measure all visible alpha>0 pixels, including the back weapon, with Y=0.299R+0.587G+0.114B. Target mean 85–92 and Y<90 fraction 0.61–0.67. The color function and palette are unchanged, without global darkening.', '',
              '| Material | Original idle mean | F1 after | F2 after |', '|---|---:|---:|---:|']
    for key, name in (tone.NAMES | tone.HAIR).items():
        field = 'after' if key <= 5 else 'hair_after'
        a, b = [timing['mids'][fid]['tone'][field][name]['mean'] for fid in ('F1', 'F2')]
        lines.append(f"| {name} | {refs['target'][name]['mean']:.3f} | {a:.3f} | {b:.3f} |")
    lines += ['', 'Original discrete palette mapping errors remain. tone-reference.json stores full P10/median/P90/mean errors; whole-frame brightness is checked separately.', '',
              '## Per-tick lift and hip offset', '',
              'd=F2 raw lift−12=9.216804461. F1 tick i has lift=20.964129856−d×i/7 (i=1…6), and F2 holds at 12. From final L3/D5 tick to first F2 tick there are seven intervals, each lowering the continuous hip position by 1.316686352 px. Single and double jumps share this table. F1 remains 6 ticks and jump_fall 12 total. Physical height, speed and timing are unchanged.', '',
              'Continuous offset=hip_art_y−lift−90.40323237942081, positive downward. Retain the pre-sampling hip definition. Raster offset uses original round(height+lift) and is reported only, without a failure test.', '',
              '| Action | Tick | Frame | Lift / px | Continuous hip offset / px | Continuous per-tick change / px | Raster offset / px | Raster per-tick change / px |',
              '|---|---:|---|---:|---:|---:|---:|---:|']
    for name, label in (('NEW', 'Single jump'), ('double_jump', 'Double jump')):
        for r in acceptance['pelvis'][name]['rows']:
            lines.append(f"| {label} | {r['tick']} | {r['id']} | {r['lift_px']:.9f} | {r['hip_offset_px']:.9f} | {r['delta_px']:.9f} | {r['raster_hip_offset_px']:.9f} | {r['raster_delta_px']:.9f} |")
    for name, label in (('NEW', 'Single jump'), ('double_jump', 'Double jump')):
        row = acceptance['pelvis'][name]
        lines += ['', f"{label}: maximum continuous step {row['max_per_tick_px']:.9f} px; maximum raster step {row['max_raster_per_tick_px']:.9f} px.", '']
    lines += ['jump_fall.png bakes −round(lift) into each of 12 transparent strip cells per the original export rule. Its rounding order can differ by 1 px from GIF round(height+lift).', '',
              '## Landing and frame review', '', '| Action | Tick | fix14 sole drop / px | fix15 sole drop / px |', '|---|---|---:|---:|']
    for name, label in (('NEW', 'Single jump'), ('double_jump', 'Double jump')):
        row = timing['landing'][name]
        lines.append(f"| {label} | {row['fix15']['ticks']} | {row['fix14']['downward_step_px']} | {row['fix15']['downward_step_px']} |")
    lines += ['', 'The drop uses the original world sole position and includes physical descent. F2/landing timing is unchanged.', '']
    visual = OUT / 'visual-review.md'
    lines += [visual.read_text(encoding='utf-8') if visual.exists() else 'Frame review pending.', '', '## Integrity and reproduction', '',
              f"All {timing['integrity']['game_files']} game/ files and the set and SHA-256 of {timing['integrity']['protected_files']} protected files match this pass in baseline.json, including all fix14 output. F1/F2 alpha, contours, pixel positions and visible weapon RGBA/placement are unchanged. The other 52 frames and all VFX are byte-identical copies. Branch and HEAD match initial-branch.txt / initial-head.txt and existing changes were preserved.", '',
              'Per-frame GIF decoding confirmed unchanged NOW panels and RGB outside F1/F2 ticks, with all frame durations preserved. Normal/slow4 images match frame by frame and slow4 lasts four times as long. Rendered positions also match timing lift.', '',
              '| File | Frame count | Duration / ms |', '|---|---:|---:|']
    for f in timing['files']:
        lines.append(f"| {f['file']} | {f['tick_count']} | {f['duration_ms']} |")
    lines += ['', '```powershell', '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix15/build_fix15.py',
              '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix15/build_fix15.py --check', '```', '',
              'acceptance-before.json records six fix14 failures; acceptance.json is the current result. --check verifies preservation, brightness, material ratios and continuous hip steps. baseline.json is not reset automatically. --report refreshes only the report.', '']
    if acceptance['failures']:
        lines += ['Failed items:'] + ['- ' + v for v in acceptance['failures']]
    (OUT / 'report.md').write_text(tone.english_material_names('\n'.join(lines)), encoding='utf-8')


def check_outputs():
    for name in ('jump_compare.gif', 'jump_compare_slow4.gif', 'dj_final.gif', 'dj_final_slow4.gif',
                 'fall-sheet.png', 'jump_fall.png', 'timing.json', 'report.md',
                 'material-masks.json', 'material-overlay.png'):
        assert (OUT / name).is_file(), ('Missing output', name)
    integrity = old.protected_check()
    protected = {p.relative_to(ROOT).as_posix() for base in (ROOT / 'game', HERE)
                 for p in base.rglob('*') if p.is_file() and not p.is_relative_to(OUT)}
    assert protected == set(read(OUT / 'baseline.json'))
    for name, args in [('branch', ['branch', '--show-current']), ('head', ['rev-parse', 'HEAD'])]:
        assert subprocess.check_output(['git', *args], cwd=ROOT, text=True, encoding='utf-8').strip() == (OUT / f'initial-{name}.txt').read_text(encoding='utf-8').strip()
    state, before_state = read(OUT / 'build-state.json'), read(BASE / 'build-state.json')
    timing, before = read(OUT / 'timing.json'), read(BASE / 'timing.json')
    assert timing['mids'] == state['mids']
    assert (OUT / 'pose-origin.json').read_bytes() == (BASE / 'pose-origin.json').read_bytes()
    for key in ('track', 'alignment'):
        assert state[key] == before_state[key]
    for fid, row in state['mids'].items():
        a, b = deepcopy(row), deepcopy(before_state['mids'][fid])
        if fid in ('F1', 'F2'):
            a.pop('tone'); b.pop('tone')
            a['record'].pop('body_pixel_sha256'); b['record'].pop('body_pixel_sha256')
        assert a == b, fid
    paths = list((BASE / 'frames').glob('*.png'))
    assert {p.name for p in paths} == {p.name for p in (OUT / 'frames').glob('*.png')}
    for p in paths:
        actual = OUT / 'frames' / p.name
        if p.stem not in ('F1', 'F2'):
            assert p.read_bytes() == actual.read_bytes(), p.name
        else:
            a, b = np.asarray(image(actual)), np.asarray(image(p))
            body = np.asarray(image(BASE / 'source' / f'{p.stem}-body-corrected.png'))[..., 3] > 0
            assert np.array_equal(a[..., 3], b[..., 3])
            assert np.array_equal(a[~body], b[~body]), 'Weapon/transparent pixels changed'
            assert not np.array_equal(a, b), 'Tone reference did not change any pixels'
    for p in (BASE / 'vfx').rglob('*'):
        if p.is_file():
            assert p.read_bytes() == (OUT / 'vfx' / p.relative_to(BASE / 'vfx')).read_bytes()
    reference, reference_labels = tone.idle_reference()
    target = tone.stats(reference, reference_labels) | tone.stats(reference, reference_labels, tone.HAIR)
    assert target == read(OUT / 'tone-reference.json')['target']
    assert reference.tobytes() == image(OUT / 'source/reference-idle.png').tobytes()
    assert np.array_equal(reference_labels, np.asarray(Image.open(OUT / 'source/reference-idle-labels.png')))
    mask_reference, mask_labels, _ = fall_reference()
    for p in (BASE / 'source').glob('*'):
        if p.name not in ('F1-body-corrected.png', 'F2-body-corrected.png', 'F1-material-labels.png', 'F2-material-labels.png'):
            assert p.read_bytes() == (OUT / 'source' / p.name).read_bytes(), p.name
    for fid in ('F1', 'F2'):
        body = image(OUT / 'source' / f'{fid}-body-corrected.png')
        labels = np.asarray(Image.open(OUT / 'source' / f'{fid}-material-labels.png'))
        expected_labels, color_rule = material_labels(fid, image(BASE / 'source' / f'{fid}-body-pixel.png'), mask_reference, mask_labels)
        assert np.array_equal(labels, expected_labels)
        assert color_rule == read(OUT / 'material-masks.json')['color_rule']
        audit = state['mids'][fid]['tone']
        assert audit['after'] == tone.stats(body, labels)
        assert audit['hair_after'] == tone.stats(body, labels, tone.HAIR)
        record = deepcopy(state['mids'][fid]['record'])
        full = cm.place_back_tool(image(HERE / 'back_tool_pixel.png'), body, record, record['back_tool_top_left'])
        assert full.tobytes() == image(OUT / 'frames' / f'{fid}.png').tobytes()
    for key in ('tick_rate', 'old_clips', 'combo', 'tip_checks'):
        assert timing[key] == before[key], key
    for name, clip in timing['new_clips'].items():
        if name not in ('jump_fall', 'double_jump'):
            assert clip == before['new_clips'][name], name
    for name, changed in (('jump_fall', {'frames', 'frame_files', 'sheet'}),
                          ('double_jump', {'fall_strip', 'fall_lift_px'})):
        assert {k: v for k, v in timing['new_clips'][name].items() if k not in changed} == {
            k: v for k, v in before['new_clips'][name].items() if k not in changed}, name
    fall = timing['new_clips']['jump_fall']
    assert len(fall['frames']) == fall['ticks'] == before['new_clips']['jump_fall']['ticks'] == 12
    assert all(f['ticks'] == 1 for f in fall['frames'])
    assert [f['pose_lift_px'] for f in fall['frames']] == lift_table(state) + [12.] * 6
    for a, b in zip(fall['frames'], before['new_clips']['jump_fall']['frames']):
        assert {k:v for k,v in a.items() if k not in ('pose_lift_px', 'baked_shift_y_px')} == {
            k:v for k,v in b.items() if k not in ('pose_lift_px', 'baked_shift_y_px')}
    assert timing['new_clips']['double_jump']['fall_lift_px'] == [f['pose_lift_px'] for f in fall['frames']]
    strip = image(OUT / fall['sheet'])
    assert strip.size == (2400, 175)
    for i, f in enumerate(fall['frames']):
        expected = Image.new('RGBA', (200, 175))
        expected.paste(image(OUT / 'frames' / (f['drawing'].removeprefix('move_') + '.png')), (0, -round(f['pose_lift_px'])))
        assert strip.crop((200*i, 0, 200*(i+1), 175)).tobytes() == expected.tobytes()
    for name, ticks in timing['jump'].items():
        if name not in ('NEW', 'double_jump'):
            assert ticks == before['jump'][name]
            continue
        assert len(ticks) == len(before['jump'][name])
        assert [t['pose_lift_px'] for t in ticks if t['id'] == 'F1'] == lift_table(state)
        for t, original in zip(ticks, before['jump'][name]):
            a, b = deepcopy(t), deepcopy(original)
            if t['id'] == 'F1':
                assert t['render_height_px'] == t['height_px'] + t['pose_lift_px']
                for key in ('pose_lift_px', 'render_height_px'):
                    a.pop(key); b.pop(key)
            assert a == b, (name, t)
    assert timing['landing'] == landing(timing['jump'])
    for name in ('NEW', 'double_jump'):
        assert timing['landing'][name]['fix14'] == timing['landing'][name]['fix15']
    assert timing['files'] == before['files']
    for f in timing['files']:
        name = 'double_jump' if f['file'].startswith('dj_final') else 'NEW'
        ticks = timing['jump'][name]
        elapsed = 0
        with Image.open(OUT / f['file']) as gif, Image.open(BASE / f['file']) as original:
            assert gif.n_frames == original.n_frames == len(ticks)
            for i, t in enumerate(ticks):
                gif.seek(i); original.seek(i)
                a, b = gif.convert('RGB'), original.convert('RGB')
                assert gif.info['duration'] == original.info['duration']
                elapsed += gif.info['duration']
                if t['id'] not in ('F1', 'F2'):
                    assert a.tobytes() == b.tobytes(), (f['file'], i+1)
                else:
                    width = 720 if name == 'double_jump' else 320
                    expected = preview.render_frame(image(OUT / 'frames' / f'{t["id"]}.png'), t['render_height_px'],
                        f'NEW | {t["id"]} | tick {i+1}', t['slide_x_px'] if name == 'double_jump' else 0,
                        pixel_text=True, canvas_width=width)
                    actual = a if name == 'double_jump' else a.crop((640, 0, 1280, 720))
                    assert expected.tobytes() == actual.tobytes(), ('Timing/render mismatch', f['file'], i+1)
                if name == 'NEW':
                    assert a.crop((0, 0, 640, 720)).tobytes() == b.crop((0, 0, 640, 720)).tobytes()
            assert elapsed == f['duration_ms']
    for name in ('jump_compare', 'dj_final'):
        with Image.open(OUT / f'{name}.gif') as normal, Image.open(OUT / f'{name}_slow4.gif') as slow:
            for i in range(normal.n_frames):
                normal.seek(i); slow.seek(i)
                assert normal.convert('RGB').tobytes() == slow.convert('RGB').tobytes()
                assert slow.info['duration'] == 4 * normal.info['duration']
    assert Image.open(OUT / 'fall-sheet.png').size == (2400, 585)
    assert Image.open(OUT / 'material-overlay.png').size == (3600, 1230)
    acceptance = inspect(OUT)
    assert acceptance == timing['acceptance'] == read(OUT / 'acceptance.json')
    result = dict(integrity=integrity, unchanged_frames=52, invariant_checks='passed', acceptance=acceptance)
    write('verification.json', result)
    print(json.dumps(dict(integrity=integrity, invariant_checks='passed', failures=acceptance['failures']), ensure_ascii=False), flush=True)
    return not acceptance['failures']


def main():
    if '--check' in sys.argv:
        return check_outputs()
    if '--report' in sys.argv:
        report(read(OUT / 'timing.json')); return True
    old.protected_check()
    for folder in ('frames', 'source', 'vfx'):
        shutil.copytree(BASE / folder, OUT / folder, dirs_exist_ok=True)
    shutil.copyfile(BASE / 'pose-origin.json', OUT / 'pose-origin.json')
    state = retone()
    manifest = read(ROOT / 'game/assets/characters/elias/manifest.json')
    drawings = preview.load_drawings(manifest)
    drawings.update({p.stem: image(p) for p in (HERE / 'fix8/frames').glob('*.png')})
    drawings.update({p.stem: image(p) for p in (OUT / 'frames').glob('*.png')})
    now_drawings = drawings.copy()
    for name in ('jump_takeoff', 'jump_rise', 'jump_apex', 'jump_fall', 'jump_fall_long', 'jump_land'):
        clip = manifest['clips'][name]
        strip = image(ROOT / 'game/assets/characters/elias' / clip['sheet']); w, h = clip['frame_size']
        for i, f in enumerate(clip['frames']):
            now_drawings[f['drawing'].removeprefix('move_')] = strip.crop((i*w, 0, (i+1)*w, h))
    old.contact_sheet(drawings, ['L3', 'F1', 'F2', 'j6'], 'fall-sheet.png', 3, 4)
    jumps, files = jump_previews(drawings, state, now_drawings)
    timing = read(BASE / 'timing.json')
    timing.update(jump=jumps, mids=state['mids'], files=files, landing=landing(jumps),
                  tone_exceptions=read(OUT / 'tone-reference.json')['exceptions'], integrity=old.protected_check())
    fall_strip(timing, state)
    write('timing.json', timing)
    timing['acceptance'] = inspect(OUT)
    write('acceptance.json', timing['acceptance'])
    write('timing.json', timing)
    report(timing)
    return check_outputs()


if __name__ == '__main__':
    sys.exit(0 if main() else 1)
