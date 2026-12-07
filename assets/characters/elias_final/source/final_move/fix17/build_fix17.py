"""Offline fix16 preview adapter: neighboring tone references and stop attachments."""
import contextlib
import hashlib
import io
import json
import shutil
import subprocess
import sys
from copy import deepcopy
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
BASE = HERE / 'fix16'
sys.path.insert(0, str(BASE))
import build_fix16 as base

np, Image, tone, cm, ROOT = base.np, base.Image, base.tone, base.cm, base.ROOT
read, write, image = base.read, base.write, base.image
for module in (base, base.base, base.base.prior, base.base.prior.prior,
               base.base.prior.prior.previous, base.old):
    module.OUT = OUT
TONED = ('jr1', 'jr2', 'ja1', 'rsA', 'rsB', 'stA')
STOP = ('stA', 'stB')
CHANGED = set(TONED) | set(STOP)


def neighbor_reference(fid, drawings):
    """Use stored material masks; sample only surviving body pixels, never weapons."""
    samples, masks, sources = [], [], []
    for neighbor in base.MARKS[fid]['adj']:
        if neighbor in ('L1', 'L2', 'L3', 'F1'):
            folder = 'fix15' if neighbor == 'F1' else 'fix6'
            label_path = HERE / folder / 'source' / f'{neighbor}-material-labels.png'
            labels = np.array(Image.open(label_path))
            body = image(HERE / folder / 'source' / f'{neighbor}-body-corrected.png')
            label_source = label_path.relative_to(HERE).as_posix()
        else:
            body_path = HERE / 'tone-before/body' / f'{neighbor}.png'
            body = image(body_path)
            labels = tone.materials(body, fid=neighbor)
            label_source = body_path.relative_to(HERE).as_posix() + ' / original tone.materials'
        current = drawings[neighbor]
        valid = (np.asarray(current)[..., 3] > 0) & (np.asarray(body)[..., 3] > 0)
        omitted = int(((labels > 0) & ~valid).sum())
        # fix8 removed a few matching old weapon pixels from L1/L3. Do not
        # feed transparent RGB into the material distribution at those holes.
        labels[~valid] = 0
        if neighbor in ('L1', 'L2', 'L3', 'F1'):
            assert np.array_equal(np.asarray(current)[labels > 0], np.asarray(body)[labels > 0]), (neighbor, 'Reference body pixels changed')
        samples.append(np.asarray(current))
        masks.append(labels)
        sources.append(dict(id=neighbor, material_mask_source=label_source,
                            omitted_absent_pixels=omitted,
                            materials=tone.stats(current, labels) | tone.stats(current, labels, tone.HAIR)))
    pooled = Image.fromarray(np.concatenate(samples, axis=1))
    labels = np.concatenate(masks, axis=1)
    return pooled, labels, dict(neighbors=sources,
                               target=tone.stats(pooled, labels) | tone.stats(pooled, labels, tone.HAIR))


def corrected_body(fid, row, drawings):
    reference, reference_labels, audit = neighbor_reference(fid, drawings)
    labels = np.array(Image.open(BASE / 'source' / f'{fid}-material-labels.png'))
    source = image(BASE / 'source' / f'{fid}-tone-input.png')
    original = tone.head_box, tone.materials, tone.idle_reference
    tone.head_box = lambda *args, **kwargs: row['head_box']
    tone.materials = lambda *args, **kwargs: labels.copy()
    tone.idle_reference = lambda: (reference, reference_labels)
    try:
        corrected, actual_labels, record = tone.correct(source, fid, exclude=np.zeros(labels.shape, dtype=bool))
    finally:
        tone.head_box, tone.materials, tone.idle_reference = original
    assert np.array_equal(labels, actual_labels), (fid, 'Material mask changed')
    assert np.array_equal(np.asarray(source)[..., 3], np.asarray(corrected)[..., 3])
    return corrected, record, audit, reference, reference_labels


def attach(fid, body, record):
    master = image(HERE / 'back_tool_pixel.png')
    record.pop('body_pixel_sha256', None)
    if fid not in STOP:
        with contextlib.redirect_stdout(io.StringIO()):
            return cm.place_back_tool(master, body, record, record['back_tool_top_left'])
    anchor = np.rint(np.array(record['hair_centroid_px']) + [-21, -8]).astype(int)
    candidates = sorted(((dx, dy) for dx in range(-6, 7) for dy in range(-6, 7)),
                        key=lambda p: (p[0] ** 2 + p[1] ** 2, abs(p[0]) + abs(p[1]), p))
    trials = []
    for delta in candidates:
        at = (anchor + delta).tolist()
        trial = deepcopy(record)
        try:
            with contextlib.redirect_stdout(io.StringIO()):
                full = cm.place_back_tool(master, body, trial, at)
        except AssertionError:
            # Only a recorded attachment failure is a search rejection.
            assert trial.get('visibility', {}).get('failures'), (fid, at, 'Unexpected failure')
            trials.append(dict(delta=list(delta), visibility=trial['visibility']))
            continue
        record.update(trial)
        record.pop('rejected_diagnostic', None)
        record.update(back_tool_top_left=at, anchor_adjustment_px=list(delta),
                      attachment_trials=trials, search_radius_px=6, trimmed_pixels=0)
        return full
    # Both supplied stop bodies pass the original assertions within this grid.
    # A future changed source must be reviewed before adding the fix10 fallback.
    raise AssertionError((fid, 'No original-assertion solution within +/-6', trials))


def build_frames():
    for folder in ('source', 'frames'):
        shutil.copytree(BASE / folder, OUT / folder, dirs_exist_ok=True)
    state = read(BASE / 'build-state.json')
    _, drawings = base.load_art(read(base.preview.GAME / 'manifest.json'))
    references = {}
    for fid in base.MARKS:
        if fid not in CHANGED:
            continue
        row = state['mids'][fid]
        if fid in TONED:
            body, row['tone'], audit, reference, labels = corrected_body(fid, row, drawings)
            references[fid] = audit
            reference.save(OUT / 'source' / f'{fid}-reference.png')
            Image.fromarray(labels).save(OUT / 'source' / f'{fid}-reference-labels.png')
            body.save(OUT / 'source' / f'{fid}-body-corrected.png')
        else:
            body = image(BASE / 'source' / f'{fid}-body-corrected.png')
        full = attach(fid, body, row['record'])
        full.save(OUT / 'frames' / f'{fid}.png')
    write('tone-reference.json', references)
    write('build-state.json', state)
    return state['mids']


def check_outputs():
    integrity = base.old.protected_check()
    protected = {p.relative_to(ROOT).as_posix() for folder in (ROOT / 'game', HERE)
                 for p in folder.rglob('*') if p.is_file() and not p.is_relative_to(OUT)}
    assert protected == set(read(OUT / 'baseline.json')), 'Protected file inventory changed'
    for name, args in [('branch', ['branch', '--show-current']), ('head', ['rev-parse', 'HEAD'])]:
        assert subprocess.check_output(['git', *args], cwd=ROOT, encoding='utf-8').strip() == (OUT / f'initial-{name}.txt').read_text(encoding='utf-8').strip()
    timing, prior = read(OUT / 'timing.json'), read(BASE / 'timing.json')
    state, old_state = read(OUT / 'build-state.json'), read(BASE / 'build-state.json')
    assert state['mids'] == timing['mids']
    for key in ('tick_rate', 'old_clips', 'new_clips', 'physics', 'timelines'):
        assert timing[key] == prior[key], (key, 'Timing or pose changed')
    assert {k: v for k, v in state.items() if k != 'mids'} == {k: v for k, v in old_state.items() if k != 'mids'}
    _, drawings = base.load_art(read(base.preview.GAME / 'manifest.json'))
    reference_audit = read(OUT / 'tone-reference.json')
    for path in (BASE / 'source').iterdir():
        if path.name not in {f'{fid}-body-corrected.png' for fid in TONED}:
            assert path.read_bytes() == (OUT / 'source' / path.name).read_bytes(), path.name
    assert {p.name for p in (OUT / 'frames').iterdir()} == {p.name for p in (BASE / 'frames').iterdir()}
    unchanged = []
    for fid in base.MARKS:
        row, before = state['mids'][fid], old_state['mids'][fid]
        assert {k: v for k, v in row.items() if k not in ('record', 'tone')} == {k: v for k, v in before.items() if k not in ('record', 'tone')}
        mutable = {'body_pixel_sha256'}
        if fid in STOP:
            mutable |= {'pixel_tool', 'visibility', 'rejected_diagnostic', 'attachment_trials',
                        'back_tool_top_left', 'anchor_adjustment_px', 'search_radius_px', 'trimmed_pixels'}
        assert {k: v for k, v in row['record'].items() if k not in mutable} == {k: v for k, v in before['record'].items() if k not in mutable}, (fid, 'Pose metadata changed')
        if fid not in CHANGED:
            assert (OUT / 'frames' / f'{fid}.png').read_bytes() == (BASE / 'frames' / f'{fid}.png').read_bytes()
            assert row == before
            unchanged.append(fid)
            continue
        body = image(OUT / 'source' / f'{fid}-body-corrected.png')
        if fid in TONED:
            expected, audit, refs, reference, labels = corrected_body(fid, before, drawings)
            assert expected.tobytes() == body.tobytes()
            assert json.loads(json.dumps(audit)) == row['tone']
            assert refs == reference_audit[fid]
            assert reference.tobytes() == image(OUT / 'source' / f'{fid}-reference.png').tobytes()
            assert np.array_equal(labels, np.array(Image.open(OUT / 'source' / f'{fid}-reference-labels.png')))
        else:
            assert row['tone'] == before['tone']
        trial = deepcopy(before['record'])
        expected = attach(fid, body, trial)
        assert trial == row['record']
        actual = image(OUT / 'frames' / f'{fid}.png')
        assert expected.tobytes() == actual.tobytes()
        assert actual.size == image(BASE / 'frames' / f'{fid}.png').size
        tone.indices(actual)
        if fid not in STOP:
            assert np.array_equal(np.array(actual)[..., 3], np.array(image(BASE / 'frames' / f'{fid}.png'))[..., 3])
        assert not row['record']['visibility']['failures']
    assert Image.open(OUT / 'new-frames.png').size == (2052, 5850)
    for meta in timing['files']:
        prior_meta = next(m for m in prior['files'] if m['file'] == meta['file'])
        assert {k: v for k, v in meta.items() if k != 'decoded_rgb_sha256'} == {k: v for k, v in prior_meta.items() if k != 'decoded_rgb_sha256'}
        factor = meta['speed_divisor']
        delays = [(30 if i % 2 == 0 else 40) * factor for i in range(meta['stored_frames'])]
        delays[-1] += 500 * factor
        assert meta['durations_ms'] == delays
        with Image.open(OUT / meta['file']) as gif:
            assert gif.n_frames == meta['stored_frames'] and gif.info['loop'] == 0
            for i, delay in enumerate(delays):
                gif.seek(i)
                assert gif.info['duration'] == delay
                assert hashlib.sha256(gif.convert('RGB').tobytes()).hexdigest() == meta['decoded_rgb_sha256'][i]
        if meta['file'].startswith('deflect'):
            assert (OUT / meta['file']).read_bytes() == (BASE / meta['file']).read_bytes()
    actual = base.acceptance(timing)
    assert actual == timing['acceptance']
    result = dict(integrity=integrity, structural_checks='passed', acceptance=actual,
                  unchanged_frames_byte_identical=unchanged, timing_unchanged=True,
                  deflect_gifs_byte_identical=True, accepted=not actual['failures'])
    write('verification.json', result)
    print(json.dumps(dict(integrity=integrity, structural_checks='passed',
                          acceptance_failures=actual['failures']), ensure_ascii=True), flush=True)
    return result


def report(timing, result):
    prior = read(BASE / 'timing.json')['acceptance']['frames']
    lines = ['# fix17 in-between preview corrections — 2026-11-15', '',
             'Offline preview only. No changes to game/ or fix16/, network, image generation, browser, computer-use, commits, pushes or branch switches.', '',
             '## Results', '',
             'Overall acceptance:' + ('Passed.' if result['accepted'] else '**Some checks failed.** Weapon connections passed. Six frames still exceed the ±4 brightness tolerance, as shown below.'), '',
             'Import preview, timing and measurement functions from fix16/build_fix16.py and reuse saved color inputs, material masks and pose data. Change only the references for jr1/jr2/ja1/rsA/rsB/stA and the weapon positions for stA/stB.', '',
             '## Brightness', '',
             'Each reference pools pixels of the same material from the two specified neighbors, weighted by pixel counts rather than treating two means as distributions. Use frozen fix6 labels for L1/L2/L3 and fix15 labels for F1. Run/stop neighbors use the original tone-before/body inputs and classifier. Sample only surviving body pixels, excluding weapons and transparency. The six new frames retain fix16 labels, inputs and head_box.', '',
             'Run the full original tone_correct.correct defaults, including the dark clothing brightness cap, face protection, palette mapping and hair treatment. Only the reference returned by idle_reference changes. No global brightening, parameter changes or reclassification.', '',
             'Use fix16 mean brightness: all visible alpha>0 pixels including the weapon, Y=0.299R+0.587G+0.114B. The target is the average of the two neighboring frame means.', '',
             '| Frame | Reference | fix16 brightness | fix17 brightness | Neighbor mean target | Difference | ±4 |',
             '|---|---|---:|---:|---:|---:|---|']
    for fid in TONED:
        row = result['acceptance']['frames'][fid]
        lines.append(f"| {fid} | {' + '.join(base.MARKS[fid]['adj'])} | {prior[fid]['mean_luma']:.4f} | {row['mean_luma']:.4f} | {row['target_luma']:.4f} | {row['luma_error']:+.4f} | {'Pass' if abs(row['luma_error']) <= 4 else 'Fail'} |")
    lines += ['', 'Changing the material reference alone cannot guarantee a whole-frame mean match. Across six neighbor groups the dark clothing reference means are 53.93–55.09, versus 55.14 for original idle; all leather references are also darker than idle. A brighter whole frame need not have brighter individual materials. The original dark clothing cap still maps overly bright pixels to a shade near source brightness minus 12, affecting 732, 452, 458, 726, 629 and 887 pixels respectively. Material proportions differ as well. Following "change only the reference, leave the algorithm and material masks alone", the failures remain recorded. tone-reference.json stores pooled distributions; build-state.json stores mappings and capped pixel counts.', '',
              '## Braking weapon', '',
              'Use the fix16 distance ordering, widening search to ±6 px only for stA/stB. Stop at the first position passing original connection assertions. Neither frame needed the fix10 trimming fallback. Positions are pixels from the top-left of the 200×175 canvas.', '',
              '| Frame | Final top left | Offset from original anchor | Overlap/lower overlap | Exposed cut-end pixels | Trimmed pixels | Result |',
              '|---|---|---|---|---:|---:|---|']
    for fid in STOP:
        row = timing['mids'][fid]['record']; v = row['visibility']
        lines.append(f"| {fid} | {row['back_tool_top_left']} | {row['anchor_adjustment_px']} | {v['overlap_pixels']}/{v['lower_half_overlap_pixels']} | {v['exposed_cut_end_pixels']} | {row['trimmed_pixels']} | Pass |")
    lines += ['', 'The original weapon, visible weapon and character/weapon silhouette each form a single component. Body pixels retain the original color-corrected values pixel for pixel.', '',
              '## Output, validation and scope', '',
              '- jump_compare, run_compare and deflect_compare each have normal and _slow4 GIFs. Normal samples every 2 ticks at alternating 30/40 ms with a 500 ms final pause. Slow multiplies all durations by 4. Verify decoded RGB SHA256, frame count and timing frame by frame.',
              '- new-frames.png places previous/new/next on 10 rows at 3× nearest-neighbor. frames/ holds 10 frames. review/ contains offline pages for all ticks.',
              '- PNG bytes for jl2, dm1b and dm2b match fix16 exactly, as do both deflect GIFs. Color inputs, masks, pose parameters, timings and paths are unchanged.',
              f"- SHA256 recheck: {result['integrity']['game_files']} game/ files and {result['integrity']['protected_files']} existing files in game/ plus final_move/, including all of fix16, retain identical contents and inventories. Branch and HEAD are unchanged. The baseline uses the actual starting files, preserving existing uncommitted changes.",
              '- Structure, scope, timing, GIF and weapon attachment checks passed. Six brightness checks failed, so --check returns 1. verification.json records these failures.', '',
              'Recheck from repository root:', '', '```powershell',
              '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix17/build_fix17.py --check', '```', '',
              '## Frame inspection', '']
    visual = OUT / 'visual-review.md'
    lines.append(visual.read_text(encoding='utf-8') if visual.exists() else 'Previews generated. Frame inspection pending.')
    lines += ['', 'Only static frames, offline previews and numerical checks are complete. Game feel remains unconfirmed.', '']
    (OUT / 'report.md').write_text('\n'.join(lines), encoding='utf-8')


def main():
    base.old.protected_check()
    base.prepare_tone()
    if '--check' not in sys.argv:
        mids = build_frames()
        manifest = read(base.preview.GAME / 'manifest.json')
        timing = base.previews(manifest, base.new_clips(manifest, mids), mids)
        timing['acceptance'] = base.acceptance(timing)
        write('timing.json', timing)
    result = check_outputs()
    report(read(OUT / 'timing.json'), result)
    return result['accepted']


if __name__ == '__main__':
    sys.exit(0 if main() else 1)
