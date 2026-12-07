"""Offline fix14: change only fix13's fall tone reference and six-tick lift."""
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
BASE = HERE / 'fix13'
sys.path.insert(0, str(BASE))
import build_fix13 as prior
from check_acceptance import inspect

old, tone, preview = prior.old, prior.tone, prior.preview
np, Image, cm, ROOT = prior.np, prior.Image, prior.cm, prior.ROOT
read, write, image = prior.read, prior.write, prior.image
prior.OUT = prior.prior.OUT = prior.prior.previous.OUT = old.OUT = OUT
sys.path.insert(0, str(HERE / 'fix8'))
from build_weapons import recover_body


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


def retone():
    state = read(BASE / 'build-state.json')
    reference, reference_labels, refs = fall_reference()
    target = tone.stats(reference, reference_labels) | tone.stats(reference, reference_labels, tone.HAIR)
    original_reference, original_head = tone.idle_reference, tone.head_box
    tone.idle_reference = lambda: (reference, reference_labels)
    exceptions = []
    try:
        for fid in ('F1', 'F2'):
            row = state['mids'][fid]
            tone.head_box = lambda im, fid=None, exclude=None: row['head_box']
            # Use the exact saved input to fix13's tone_correct, before correction.
            body, labels, audit = tone.correct(image(BASE / 'source' / f'{fid}-body-pixel.png'), fid,
                                               exclude=np.zeros((175, 200), dtype=bool))
            frozen = np.asarray(Image.open(BASE / 'source' / f'{fid}-material-labels.png'))
            assert np.array_equal(labels, frozen), (fid, 'Material masks changed')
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
                    exceptions.append(dict(id=fid, material=name, n=after['n'], errors=errors,
                                           existing_mapping=audit['curves'][name]))
    finally:
        tone.idle_reference, tone.head_box = original_reference, original_head
    reference.save(OUT / 'source/reference-L4-L5.png')
    Image.fromarray(reference_labels).save(OUT / 'source/reference-material-labels.png')
    write('tone-reference.json', dict(references=refs, target=target, exceptions=exceptions,
          method='Unmodified tone_correct.correct; only idle_reference replaced by pooled L4/L5 body pixels.'))
    write('build-state.json', state)
    return state


def lift_table(state):
    f1, f2 = (state['mids'][fid]['record']['raw_lift_px'] for fid in ('F1', 'F2'))
    # Literal endpoints: first F1 keeps its original lift; sixth reaches target.
    return [f1 - (f2 - 12.) * i / 5 for i in range(6)]


def jump_previews(drawings, state, now_drawings):
    lifts = lift_table(state)
    original = preview.render_frame
    rendered_lifts = []

    def render(drawing, height, title, *args, **kwargs):
        if title.startswith('NEW | F1 | tick '):
            lift = lifts[len(rendered_lifts) % 6]
            height += lift - lifts[0]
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
    for f in clip['frames']:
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
        for label, ticks, folder in (('fix13', before[name], BASE), ('fix14', jumps[name], OUT)):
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
    lines = ['# Falling tones and sinking motion preview — fix14', '',
             '**Acceptance failed.** This offline preview retains the existing algorithm and specified 6 ticks/endpoints. Numerical failures remain recorded for review.', '',
             'Offline preview only. No game execution, integration or confirmation of feel. No network, new source art, browser, computer-use, commits, pushes or branch switches. All new files are under fix14/.', '',
             '## Changes and acceptance results', '',
             'Reuse fix13 modules, saved samples, tone_correct.correct, weapon composition and per-tick sheet/GIF generation, without resampling, changing material masks or adding poses. The only color parameter change temporarily replaces idle_reference with pooled pixels of the same material from fix8 L4/L5, restoring it in finally. Use the original fix8 recover_body on the references to remove visible weapon pixels matching its RGBA, then classify with the original materials function.', '',
             'Only RGB changes in the F1/F2 source frames. Alpha, contours, pixel locations, weapon RGBA and placement are unchanged. Copy the other 52 frames and all VFX byte for byte. Hashes protect all fix13 inputs.', '',
             '| Frame | Mean brightness before | Mean brightness after | Fraction <90 before | Fraction <90 after |',
             '|---|---:|---:|---:|---:|']
    for fid in ('L3', 'L4', 'L5', 'F1', 'F2', 'j6'):
        folder = BASE if fid in ('F1', 'F2') else HERE / 'fix8'
        a = brightness(folder, fid); b = brightness(OUT, fid) if fid in ('F1', 'F2') else a
        lines.append(f"| {fid} | {a['mean']:.6f} | {b['mean']:.6f} | {a['below_90']:.6f} | {b['below_90']:.6f} |")
    lines += ['', 'Brightness uses opaque pixels including the back weapon, Y=0.299R+0.587G+0.114B. Target mean 85–92 and fraction <90 of 0.61–0.67. Both frames missed the targets. Existing per-material distributions were already close to L4/L5 but material areas differ, so a new reference alone cannot match whole-frame brightness. No blanket darkening, mask change or remapping was added to force the metrics.', '',
              '| Material | L4/L5 pooled mean | F1 before/after mean | F2 before/after mean | F1/F2 pixels |', '|---|---:|---:|---:|---:|']
    old_mids = read(BASE / 'build-state.json')['mids']
    for key, name in (tone.NAMES | tone.HAIR).items():
        field = 'after' if key <= 5 else 'hair_after'
        a, b = [old_mids[fid]['tone'][field][name] for fid in ('F1', 'F2')]
        c, d = [timing['mids'][fid]['tone'][field][name] for fid in ('F1', 'F2')]
        lines.append(f"| {name} | {refs['target'][name]['mean']:.3f} | {a['mean']:.3f}/{c['mean']:.3f} | {b['mean']:.3f}/{d['mean']:.3f} | {c['n']}/{d['n']} |")
    lines += ['', 'Material statistics use unchanged fix13 masks. Small samples and discrete mapping errors do not independently trigger failure. Full mappings and errors are in tone-reference.json:']
    for e in refs['exceptions']:
        proof = e['existing_mapping']
        detail = f"; original gray-hair search tested {proof['mappings_checked']} mappings, with {proof['feasible_mappings']} meeting all four ±4 criteria" if 'mappings_checked' in proof else '; residual error from the original discrete mapping, algorithm unchanged'
        lines.append(f"- {e['id']} / {e['material']}, n={e['n']}, P10/median/P90/mean error=" + '/'.join(f'{v:+.3f}' for v in e['errors'].values()) + detail + '.')
    lines += ['', '## Per-tick lift and hip offset', '',
              'Use the literal endpoints specified: F1 starts at the original lift and reaches the target on tick 6, lift(i)=20.964129856−9.216804461×(i−1)/5. F2 stays at 12 px. F1 lasts 6 ticks, jump_fall 12 ticks total. Single and double jumps share the table.', '',
              'Continuous hip offset=hip_art_y−lift−90.40323237942081, positive downward. L3/D5 start at offset 0. Six frames have five intervals of 1.843360892 px, exceeding 1.5. Even counting the previous frame to F1 tick 1 gives 9.216804461/6=1.536134077, still over. Fixed 6 ticks, reaching the endpoint at tick 6 and a step ≤1.5 cannot all hold. Duration, F2 cap and threshold are unchanged.', '',
              '| Action | Tick | Frame | Lift / px | Continuous hip offset / px | Continuous per-tick change / px | Raster offset from physics / px |',
              '|---|---:|---|---:|---:|---:|---:|']
    origins = read(OUT / 'pose-origin.json')
    for name, label in (('NEW', 'Single jump'), ('double_jump', 'Double jump')):
        for r in acceptance['pelvis'][name]['rows']:
            t = timing['jump'][name][r['tick']-1]
            raster = origins['frames'][r['id']]['hip_art_px'][1] - round(t['render_height_px']) + t['height_px'] - origins['reference_hip_art_y']
            lines.append(f"| {label} | {r['tick']} | {r['id']} | {r['lift_px']:.9f} | {r['hip_offset_px']:.9f} | {r['delta_px']:.9f} | {raster:.9f} |")
    lines += ['', 'Largest tick-to-tick change in raster position relative to physical position:' + '; '.join(
        f"{label} {acceptance['pelvis'][name]['max_raster_per_tick_px']:.9f} px"
        for name, label in (('NEW', 'Single jump'), ('double_jump', 'Double jump'))) + ', also outside the 1.5 px limit.']
    lines += ['', 'The table uses the original pre-sampling hip_art_px, with about 1 px of registration error. The GIF rasterizes with round(height+lift). jump_fall.png has 12 transparent cells at 1 tick each, shifted upward by round(lift) under existing export rules. timing.json records integer displacement per cell. The two rounding orders may differ by 1 px. The raster is not subpixel-smooth.', '',
              '## Landing drop', '', '| Action | Tick | fix13 / art px | fix14 / art px |', '|---|---|---:|---:|']
    for name, label in (('NEW', 'Single jump'), ('double_jump', 'Double jump')):
        row = timing['landing'][name]
        lines.append(f"| {label} | {row['fix14']['ticks']} | {row['fix13']['downward_step_px']} | {row['fix14']['downward_step_px']} |")
    lines += ['', 'Same definition as fix13: change in world sole position from final F2 to first j6, world sole=330−158−round(render_height)+local sole. Includes physical descent. F2=12 and landing timing are unchanged, so the drop is unchanged.', '', '## Frame review and outstanding issues', '']
    visual = OUT / 'visual-review.md'
    lines += [visual.read_text(encoding='utf-8') if visual.exists() else 'Frame inspection is pending. Visual acceptance remains open.', '', '## Integrity and reproduction', '',
              f"Sets and SHA-256 hashes for all {timing['integrity']['game_files']} game/ files and {timing['integrity']['protected_files']} protected inputs match this pass in baseline.json, including all fix13 outputs. Branch and HEAD match initial-branch.txt / initial-head.txt. Existing changes were preserved.", '',
              'NOW reads current game/ sprites and matches fix13 NOW frame by frame. GIF RGB outside F1/F2 ticks is unchanged. slow4 has identical RGB per frame and exactly four times the duration.', '',
              '| File | Frame count | Duration / ms |', '|---|---:|---:|']
    for f in timing['files']:
        lines.append(f"| {f['file']} | {f['tick_count']} | {f['duration_ms']} |")
    lines += ['', '```powershell', '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix14/build_fix14.py',
              '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix14/build_fix14.py --check', '```', '',
              '`--check` first verifies file, image and timing preservation, then applies strict thresholds from check_acceptance.py. It currently returns nonzero for the four failures above. acceptance-before.json records failures before the change and acceptance.json the current results. `--report` refreshes only the report. baseline.json is not reset automatically.', '']
    (OUT / 'report.md').write_text(tone.english_material_names('\n'.join(lines)), encoding='utf-8')


def check_outputs():
    for name in ('jump_compare.gif', 'jump_compare_slow4.gif', 'dj_final.gif', 'dj_final_slow4.gif',
                 'fall-sheet.png', 'jump_fall.png', 'timing.json', 'report.md'):
        assert (OUT / name).is_file(), ('Missing output', name)
    integrity = old.protected_check()
    protected = {p.relative_to(ROOT).as_posix() for base in (ROOT / 'game', HERE)
                 for p in base.rglob('*') if p.is_file() and not p.is_relative_to(OUT)}
    assert protected == set(read(OUT / 'baseline.json'))
    for name, args in [('branch', ['branch', '--show-current']), ('head', ['rev-parse', 'HEAD'])]:
        assert subprocess.check_output(['git', *args], cwd=ROOT, text=True, encoding='utf-8').strip() == (OUT / f'initial-{name}.txt').read_text(encoding='utf-8').strip()
    state, before_state = read(OUT / 'build-state.json'), read(BASE / 'build-state.json')
    timing, before = read(OUT / 'timing.json'), read(BASE / 'timing.json')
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
    reference, reference_labels, _ = fall_reference()
    target = tone.stats(reference, reference_labels) | tone.stats(reference, reference_labels, tone.HAIR)
    assert target == read(OUT / 'tone-reference.json')['target']
    for p in (BASE / 'source').glob('*'):
        if p.name not in ('F1-body-corrected.png', 'F2-body-corrected.png'):
            assert p.read_bytes() == (OUT / 'source' / p.name).read_bytes(), p.name
    for fid in ('F1', 'F2'):
        body = image(OUT / 'source' / f'{fid}-body-corrected.png')
        labels = np.asarray(Image.open(OUT / 'source' / f'{fid}-material-labels.png'))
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
        assert timing['landing'][name]['fix13'] == timing['landing'][name]['fix14']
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
