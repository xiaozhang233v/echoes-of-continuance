"""Measure/verify saved movement pixels and read-only committed references.

Run with sprite-gen's Python -B. --check verifies without writing the report.
"""
import hashlib
import json
import subprocess
import sys
from collections import Counter

import numpy as np
from PIL import Image, ImageDraw

import tone_correct as tone
import tone_references as references

HERE, ROOT = tone.HERE, tone.ROOT


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def pooled(rows):
    result = {}
    for name in tone.NAMES.values():
        counts = Counter()
        for row in rows:
            counts.update(row[name]['palette'])
        values = np.concatenate([np.repeat(tone.PALETTE[int(i)] @ tone.LUMA, n) for i, n in counts.items()])
        p10, median, p90 = np.percentile(values, [10, 50, 90])
        result[name] = dict(n=int(values.size), p10=float(p10), median=float(median), p90=float(p90),
                            palette=dict(sorted(counts.items(), key=lambda pair: int(pair[0]))))
    return result


def verify_previews():
    import make_move_previews as preview
    timing = json.loads((HERE / 'preview-timing.json').read_text(encoding='utf-8'))
    original = json.loads((HERE / 'tone-before/preview-timing.json').read_text(encoding='utf-8'))
    for key in ('physics', 'pose_origin', 'run_cycle'):
        assert timing[key] == original[key], ('timing changed', key)
    assert timing['pixel_sha256'] == {fid: digest(HERE / 'pixel' / f'{fid}.png') for fid in preview.IDS}
    manifest = json.loads((preview.GAME / 'manifest.json').read_text(encoding='utf-8'))
    drawings = preview.load_drawings(manifest)
    outputs = {}
    for name, clip in timing['clips'].items():
        assert clip['sequence'] == original['clips'][name]['sequence']
        assert clip['ticks'] == original['clips'][name]['ticks']
        for record in clip['files']:
            path = HERE / record['file']
            boundaries = [round(i * 100 / preview.FPS) * 10 * record['speed_divisor']
                          for i in range(len(clip['ticks']) + 1)]
            with Image.open(path) as gif:
                elapsed, tick = 0, 0
                for index in range(gif.n_frames):
                    gif.seek(index)
                    end = elapsed + gif.info['duration']
                    rgb = gif.convert('RGB').tobytes()
                    while tick < len(clip['ticks']) and boundaries[tick] < end:
                        assert boundaries[tick] >= elapsed
                        sample = clip['ticks'][tick]
                        expected = preview.render_frame(drawings[sample['id']], sample['render_height_px'],
                                                        name.replace('_', ' '), sample['slide_x_px'])
                        assert expected.tobytes() == rgb, (record['file'], tick, 'decoded RGB differs')
                        tick += 1
                    assert boundaries[tick] == end
                    elapsed = end
                assert tick == len(clip['ticks']) and elapsed == record['duration_ms']
                outputs[path.name] = dict(sha256=digest(path), duration_ms=elapsed,
                                          decoded_frames=gif.n_frames, ticks_verified=tick)
        assert clip['files'][1]['duration_ms'] == clip['files'][0]['duration_ms'] * 4
    assert Image.open(HERE / 'detail-compare.png').size == (3120, 880)
    assert Image.open(HERE / 'move-sheet.png').size == (2800, 1400)
    return outputs


def measure():
    refs = references.load_references()
    ref_stats = {fid: tone.stats(image, tone.materials(image, excluded))
                 for fid, (image, excluded) in refs.items()}
    target = ref_stats['idle_00']
    track = json.loads((HERE / 'back_track.json').read_text(encoding='utf-8'))
    master = Image.open(HERE / 'back_tool_pixel.png').convert('RGBA')
    frames, failures = {}, []
    maximum = 0.
    for row in track['frames']:
        fid = row['id']
        body = Image.open(HERE / 'tone-before/body' / f'{fid}.png').convert('RGBA')
        original = Image.open(HERE / 'tone-before/pixel' / f'{fid}.png').convert('RGBA')
        current = Image.open(HERE / 'pixel' / f'{fid}.png').convert('RGBA')
        corrected, labels, record = tone.correct(body)
        tool = Image.new('RGBA', body.size)
        tool.alpha_composite(master, tuple(row['pixel_tool']['top_left']))
        # Source reproduction verifies registration, exposure and the archived
        # original pixels independently of any material classification.
        assert Image.alpha_composite(tool, body).tobytes() == original.tobytes(), (fid, 'original reproduction')
        assert Image.alpha_composite(tool, corrected).tobytes() == current.tobytes(), (fid, 'corrected reproduction')
        assert row['body_pixel_sha256'] == hashlib.sha256(corrected.tobytes()).hexdigest(), (fid, 'body metadata')
        a, b = np.asarray(original), np.asarray(current)
        body_alpha = np.asarray(body)[..., 3] > 0
        exposed = (np.asarray(tool)[..., 3] > 0) & ~body_alpha
        cyan = np.all(a[..., :3] == tone.CYAN, axis=-1) & (a[..., 3] > 0)
        outline = np.all(a[..., :3] == tone.OUTLINE, axis=-1) & (a[..., 3] > 0)
        assert np.array_equal(a[..., 3], b[..., 3]), (fid, 'alpha')
        assert np.array_equal(a[labels == 0], b[labels == 0]), (fid, 'outside material masks')
        assert np.array_equal(a[exposed], b[exposed]), (fid, 'weapon')
        assert np.array_equal(a[cyan], b[cyan]), (fid, 'cyan')
        assert np.array_equal(a[outline], b[outline]), (fid, 'outline')
        assert np.array_equal(cyan, np.all(b[..., :3] == tone.CYAN, axis=-1) & (b[..., 3] > 0))
        tone.indices(current)
        measured = tone.stats(current, labels)
        assert measured == record['after']
        for name in tone.NAMES.values():
            for key in ('p10', 'median'):
                delta = abs(measured[name][key] - target[name][key])
                maximum = max(maximum, delta)
                if delta > 4:
                    failures.append([fid, name, key, delta])
        frames[fid] = record | dict(changed_rgb_pixels=int(np.any(a[..., :3] != b[..., :3], axis=-1).sum()),
                                    unchanged_weapon_pixels=int(exposed.sum()),
                                    unchanged_cyan_pixels=int(cyan.sum()),
                                    unchanged_outline_pixels=int(outline.sum()),
                                    before_sha256=digest(HERE / 'tone-before/pixel' / f'{fid}.png'),
                                    after_sha256=digest(HERE / 'pixel' / f'{fid}.png'))
    assert not failures, failures
    baseline = json.loads((HERE / 'tone-before/baseline.json').read_text(encoding='utf-8'))
    assert subprocess.check_output(['git', 'branch', '--show-current'], cwd=ROOT).decode().strip() == baseline['branch']
    assert subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT).decode().strip() == baseline['head']
    for name, sha in baseline['tracked_outside'].items():
        assert digest(ROOT / name) == sha, ('tracked file outside scope changed', name)
    game = {p.relative_to(ROOT).as_posix(): digest(p) for p in (ROOT / 'game').rglob('*') if p.is_file()}
    assert game == baseline['game'], 'game/ changed'
    assert all(digest(HERE / 'tone-before/pixel' / name) == sha for name, sha in baseline['pixels'].items())
    aggregates = {clip: pooled([value for fid, value in ref_stats.items() if fid.rsplit('_', 1)[0] == clip])
                  for clip in references.CLIPS}
    gifs = verify_previews()
    return dict(reference_frames=ref_stats, reference_clips=aggregates, new_frames=frames,
                reference_audit=references.AUDIT, target=target,
                gifs=gifs,
                validation=dict(frame_count=len(frames), material_checks=len(frames) * 5 * 2,
                                maximum_p10_median_error=maximum, alpha_unchanged=True,
                                cyan_unchanged=True, visible_weapon_unchanged=True,
                                outline_unchanged=True, palette_unchanged=True,
                                source_and_output_reproduction=True,
                                gifs_verified=len(gifs), timeline_unchanged=True,
                                tracked_files_outside_scope_unchanged=len(baseline['tracked_outside']),
                                game_files_unchanged=len(game), branch=baseline['branch'], head=baseline['head']))


def table(rows, distributions=True):
    lines = ['| Frame/strip | Material sample | Pixel count | P10 | Median | P90 |' + (' Index:pixel count |' if distributions else ''),
             '|---|---|---:|---:|---:|---:|' + ('---|' if distributions else '')]
    for fid, values in rows:
        for name, s in values.items():
            line = f"| {fid} | {name} | {s['n']} | {s['p10']:.3f} | {s['median']:.3f} | {s['p90']:.3f} |"
            if distributions:
                line += ' ' + ', '.join(f'{i}:{n}' for i, n in s['palette'].items()) + ' |'
            lines.append(line)
    return lines


def mask_sheet():
    colors = {1: (100, 160, 255), 2: (230, 130, 50), 3: (190, 100, 220),
              4: (245, 230, 100), 5: (240, 140, 160)}
    idle, labels = tone.idle_reference()
    examples = [('idle0', idle, labels)]
    for path in sorted((HERE / 'tone-before/body').glob('*.png')):
        image = Image.open(path).convert('RGBA')
        examples.append((path.stem, image, tone.materials(image)))
    sheet = Image.new('RGB', (1600, 1500), (37, 42, 48))
    draw = ImageDraw.Draw(sheet)
    draw.text((12, 12), 'Frozen samples: blue=dark cloth; orange=leather; purple=boots; yellow=scarf/light cloth; pink=skin', fill='white')
    for i, (fid, image, labels) in enumerate(examples):
        a = np.array(image)
        for key, color in colors.items():
            a[labels == key, :3] = color
        for offset, view in enumerate((image, Image.fromarray(a))):
            box = image.getbbox()
            crop = view.crop(box)
            large = crop.resize((crop.width * 2, crop.height * 2), Image.Resampling.NEAREST)
            x, y = i % 4 * 400 + offset * 195, i // 4 * 360 + 70
            sheet.paste(large, (x + (195 - large.width) // 2, y + 275 - large.height), large)
        draw.text((i % 4 * 400 + 12, i // 4 * 360 + 45), fid + ' / original and sample mask', fill='white')
    sheet.save(HERE / 'tone-mask-check.png')


def write_report(data):
    validation = data['validation']
    lines = ['# Align new frame tones to idle: quantification and verification (2026-11-04)', '',
             '## Results', '',
             f"For 15 new frames and 5 materials, all {validation['material_checks']} P10 and median checks fall within the required idle0 ±4 range. Maximum absolute deviation is {validation['maximum_p10_median_error']:.3f} levels of 8-bit luminance.",
             'Correction only remaps body pixels within the existing palette, then reattaches the original weapon at its original position. Shape, alpha, black outlines, cyan light strips and every weapon pixel are unchanged.', '',
             '## Method and limitations', '',
             '- Read native 120 art-px frames directly. 120 denotes standing character height, distinct from canvas height. Strips are not rescaled.',
             '- Luminance uses original Rec.601 encoded values Y = 0.299R + 0.587G + 0.114B, range 0–255. P10/P50/P90 use numpy\'s default linear quantiles.',
             '- The target is committed idle frame 0. Statistics additionally cover all 12 idle frames, all 48 run frames, 8/7/8 frames of attack_1/2/3 and all 5 deflect frames. Strip totals pool pixels without duration weighting. Repeated drawings are included at their actual strip positions.',
             '- The five classes are reproducible color/spatial samples rather than per-pixel semantic segmentation. Dark clothing includes neutral grays and low-saturation gray-brown #12. Brown is sampled below the hairline, outside skin neighborhoods and boot soles. Boots sample neutral/brown pixels in the body\'s lowest 16 px, which may exclude a raised second boot. Light scarf fabric samples warm light upper-body colors and may include same-colored shoulder fabric. Skin samples peach #1 and warm colors within its two-pixel neighborhood. See `tone_correct.materials` and `tone-mask-check.png`.',
             '- All new frame masks are computed from pre-correction, weaponless bodies and frozen for before/after statistics, preventing color changes from reclassifying pixels. Unsampled areas such as hair and light knee pads retain original pixels.',
             '- Idle weapon uses the existing exact 149-pixel mask and verifies translated pixels are identical in all breathing frames. Run uses a conservative rectangle around the uppermost cyan light that can exclude nearby clothing. Attack/deflect uses any alpha coverage from the original weapon transform and sampling grid, conservatively excluding hand occlusions. Their remaining body color samples exclude the weapon and occluded areas.',
             '- Committed sources are strips referenced by `game/assets/characters/elias/manifest.json`. The attack/deflect copies under `assets/.../godot/` are older and were not substituted. All 28 attack/deflect frame positions were checked against existing sampled outputs for dimensions, alpha and every opaque RGBA value.', '',
             '## Correction method', '',
             'In `compose_move.py`, call `tone_correct.apply_body` after body downsampling and palette quantization but before weapon compositing. For each frame, use the same material rules to map the original P10/P50/P90 piecewise monotonically to the corresponding idle0 quantiles, then choose the nearest luminance in that family\'s original palette. Where quantized levels merge quantiles, prioritize the median, then P10 (for example pre-correction rs2 P50=P90). Report P90 without treating it as a ±4 acceptance target. Preserve gray and leather boot color families independently. No hand drawing, dithering, filtering or new colors.',
             'Pre-correction source pixels are in `tone-before/pixel/` and rebuildable weaponless bodies in `tone-before/body/`. Reporting and verification use this fixed baseline.', '',
             '## st1 before/after and idle0', '']
    lines += table([('idle0 target', data['target']), ('st1 before', data['new_frames']['st1']['before']),
                    ('st1 after', data['new_frames']['st1']['after'])], False)
    lines += ['', '## Attacks and deflect: report only', '',
              'For each full strip, the table shows pooled material sample median/P10 differences from idle0. Positive is brighter. Absolute differences above 4 indicate a comparable brightness/darkness issue for that statistic. All strips and their sources remain unchanged.', '',
              '| Strip | Dark clothing Δmedian / ΔP10 | Brown Δmedian / ΔP10 | Boots Δmedian / ΔP10 | Light scarf fabric Δmedian / ΔP10 | Skin Δmedian / ΔP10 |',
              '|---|---:|---:|---:|---:|---:|']
    for clip in references.CLIPS:
        values = data['reference_clips'][clip]
        cells = []
        for name in tone.NAMES.values():
            d50 = values[name]['median'] - data['target'][name]['median']
            d10 = values[name]['p10'] - data['target'][name]['p10']
            cells.append(f'{d50:+.3f} / {d10:+.3f}')
        lines.append('| ' + clip + ' | ' + ' | '.join(cells) + ' |')
    lines += ['', '## Palette indices', '',
              'Actual `pal_v6.png` indices are 0–28. The following 29/30 are report-only aliases for the hardcoded black outline/cyan light. All distributions are pixel counts. Divide by the row pixel count for proportions. Transparent pixels are excluded.', '',
              '| Index | RGB | Y |', '|---:|---|---:|']
    for i, color in enumerate(list(tone.PALETTE) + [tone.OUTLINE, tone.CYAN]):
        lines.append(f'| {i} | {tuple(int(v) for v in color)} | {np.array(color) @ tone.LUMA:.3f} |')
    lines += ['', '## All new frames: fixed-mask statistics and index distributions', '']
    lines += table([(fid + ' ' + stage, values[key]) for fid, values in data['new_frames'].items()
                    for key, stage in [('before', 'Before'), ('after', 'After')]])
    lines += ['', '## Committed strip totals: statistics and index distributions', '']
    lines += table(data['reference_clips'].items())
    lines += ['', '## Committed strips by frame: statistics and index distributions', '', '<details>', '<summary>Expand all 88 reference frames</summary>', '']
    lines += table(data['reference_frames'].items())
    lines += ['', '</details>', '', '## Verification and reproduction', '',
              f"- All 15 frames reconstructed pixel-identically from fixed body sources and original weapon positions. Alpha, outer outlines, every cyan pixel and visible weapon pixels exactly match the pre-correction frames.",
              f"- SHA-256 for all {validation['game_files_unchanged']} files under `game/` and {validation['tracked_files_outside_scope_unchanged']} tracked files outside `final_move/` matches the task-start baseline.",
              f"- Branch `{validation['branch']}` and HEAD `{validation['head']}` unchanged. No commit, push or branch switch.",
              '- `make_move_previews.py` rebuilds six GIFs. The report script decodes each, expands merged frames to individual ticks, compares each with RGB rendered from current PNGs and verifies cumulative timing plus 4× duration for slow motion. All action sequences, trajectories and timings match pre-correction.',
              '- The six columns in `detail-compare.png` are idle / corrected st1 / original st1 / run / rs2 / j3. `move-sheet.png` covers all new frames.', '',
              'Run from the repository root in the following order (use the existing environment without installing dependencies or network access):', '', '```powershell',
              "& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/compose_move.py'",
              "& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/detail_compare.py' --final",
              "& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/make_move_previews.py'",
              "& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/tone_report.py'",
              '```', '', '`tone_report.py --check` verifies only, without writing a report. `tone_correct.py --check-before` should fail to demonstrate the original deviations. With no arguments it verifies expected correction curve values.', '']
    (HERE / 'tone-report.md').write_text(tone.english_material_names('\n'.join(lines)), encoding='utf-8')
    (HERE / 'tone-validation.json').write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    mask_sheet()


if __name__ == '__main__':
    result = measure()
    if '--check' not in sys.argv:
        write_report(result)
    print(json.dumps(result['validation'], ensure_ascii=False, indent=2))
