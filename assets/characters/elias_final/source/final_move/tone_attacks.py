"""Offline, native-pixel attack tone previews; never export into game/.

Run the existing sprite-gen Python with -B. Armed idle and the first five stow
drawings skip dark-clothing correction; all other v3 outputs stay read-only.
"""
import ast
import hashlib
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import tone_correct as tone
import tone_references as references

HERE, SOURCE, ROOT, GAME = tone.HERE, tone.HERE.parent, tone.ROOT, tone.GAME
OUT = HERE / 'tone-attacks'
CLIPS = ('attack_1', 'attack_2', 'attack_3', 'deflect')
BG = (37, 42, 48)
sys.dont_write_bytecode = True
sys.path.insert(0, str(SOURCE / 'final_combo'))
import compose_combo as combo
import compose_deflect as deflect


def read(path):
    return json.loads(path.read_text(encoding='utf-8'))


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def atlas_frames(manifest, clip):
    record = manifest['clips'][clip]
    w, h = record['frame_size']
    sheet = Image.open(GAME / record['sheet']).convert('RGBA')
    assert sheet.size == (w * len(record['frames']), h)
    return [sheet.crop((i*w, 0, (i+1)*w, h)) for i in range(len(record['frames']))]


def weapon_masks(manifest):
    """Existing transform support, plus one pixel, minus fully opaque hands.

    Only the interior of the original foreground hand layer can be restored.
    Polygon corners with transparent body pixels must still exclude the weapon.
    """
    refs = references.load_references()
    bodies = {}
    for group in ('a', 'b', 't', 'c'):
        bodies.update(combo.split_body(group))
    for group in ('b', 'c'):
        bodies.update(combo.split_body(group, replacement=True))
    for group in ('a', 'b'):
        bodies.update(combo.split_body(group, hold=True))
    config = read(SOURCE / 'final_combo/deflect/tool_track.json')
    deflect_bodies = deflect.split_bodies(SOURCE / 'final_combo/deflect' / config['body_source'])
    tracks = {'combo': read(SOURCE / 'final_combo/tool_track.json'),
              'deflect': read(SOURCE / 'final_combo/deflect/compose-report.json')}
    metas = {kind: read(SOURCE / 'out_final_bh120/frames' / f'{kind}_meta.json') for kind in tracks}
    sample = references._functions(SOURCE / 'pix_rows.py', {'down', 'cyan_mask'}, dict(np=np, Image=Image))
    result, audit, hand_masks = {}, {}, {}
    for clip in CLIPS:
        for i, item in enumerate(manifest['clips'][clip]['frames']):
            drawing = item['drawing']
            if drawing in result:
                continue
            image, support = refs[f'{clip}_{i:02d}']
            kind, fid = drawing.split('_', 1)
            track, meta = tracks[kind], metas[kind][drawing]
            row = next(r for r in track['frames'] if r['id'] == fid)
            body, origin, _ = (bodies if kind == 'combo' else deflect_bodies)[fid]
            assert origin == row['body_crop_origin'], drawing
            mask = Image.new('L', body.size)
            for polygon in row['hand_polygons']:
                ImageDraw.Draw(mask).polygon([tuple(p) for p in polygon], fill=255)
            hand = np.array(body)
            hand[..., 3] = np.minimum(hand[..., 3], np.asarray(mask))
            hand = combo.norm.resize_uniform(Image.fromarray(hand), row['body_calibration']['factor'])
            layer = Image.new('RGBA', tuple(meta['source_size']))
            offset = np.array(row['body_offset_px']) + [0, (row.get('head_adjustment') or {}).get('dy_px', 0)]
            layer.alpha_composite(hand, tuple(int(v) for v in offset))
            cov, _, _ = sample['down'](np.asarray(layer), 1 / track['source_px_per_art_px'])
            left, top, right, bottom = meta['crop']
            native = np.pad(cov >= 1 - 1e-6, 1)[top:bottom, left:right]
            hands = np.zeros(support.shape, dtype=bool)
            x0, y0, x1, y1 = image.getbbox()
            hands[y0:y1, x0:x1] = native
            # A full native sample belongs to the hand. Keep a 1-pixel guard at
            # its boundary so the weapon/material antialias mixture is excluded.
            hands &= ~tone.grow(~hands)
            expanded = tone.grow(support)
            excluded = expanded & ~hands
            ix = tone.indices(image)
            assert not np.any(hands & (ix == 30)), (drawing, 'cyan inside hand core')
            result[drawing] = excluded
            hand_masks[drawing] = hands
            audit[drawing] = dict(tool_support_pixels=int(support.sum()),
                                  excluded_opaque_pixels=int((excluded & (ix >= 0)).sum()),
                                  recovered_hand_pixels=int((hands & expanded & (ix >= 0)).sum()))
    return result, audit, hand_masks


def verify_pixels(before, after, exclusion, labels, face=None, face_reference=None):
    a, b = np.asarray(before), np.asarray(after)
    ix, ox = tone.indices(before), tone.indices(after)
    assert before.size == after.size
    assert np.array_equal(a[..., 3], b[..., 3]), 'Alpha changed'
    assert np.array_equal(a[exclusion], b[exclusion]), 'Weapon/guard pixels changed'
    for name, value in [('outline', 29), ('cyan', 30)]:
        assert np.array_equal(ix == value, ox == value), name + ' mask changed'
        assert np.array_equal(a[ix == value], b[ix == value]), name + ' pixels changed'
    assert np.array_equal(a[labels == 0], b[labels == 0]), 'Unclassified pixels changed'
    if face is not None:
        assert np.array_equal(np.asarray(face_reference)[face], b[face]), 'Face pixels changed'


def deviations(record, target):
    result = {}
    for group, names, keys in [('body', tone.NAMES, ('p10', 'median')),
                               ('hair', tone.HAIR, ('p10', 'median', 'p90', 'mean'))]:
        for name in names.values():
            before = record['hair_before' if group == 'hair' else 'before'][name]
            after = record['hair_after' if group == 'hair' else 'after'][name]
            result[name] = dict(n=after['n'],
                before={k: before[k] - target[name][k] for k in keys},
                after={k: after[k] - target[name][k] for k in keys})
    return result


def transition_inputs(manifest, target):
    """Reuse native weapon registration; only annotated transitions may change."""
    from compose_move import PR, ndimage
    source = SOURCE / 'build_all.py'
    tree = ast.parse(source.read_text(encoding='utf-8'))
    cfg = next(ast.literal_eval(node.value) for node in tree.body if isinstance(node, ast.Assign)
               and any(isinstance(t, ast.Name) and t.id == 'COMBO_HELD' for t in node.targets))
    code = references._functions(source, {'combo_clean', 'combo_pixel', 'combo_point',
                                         'pixelate_combo_master', 'combo_held_weapon'},
              dict(np=np, Image=Image, ImageDraw=ImageDraw, json=json, HERE=SOURCE, PR=PR,
                   ndimage=ndimage, COMBO_DENSITY=5.993983926191674, COMBO_HELD=cfg, BH=120))
    master, grip = code['pixelate_combo_master']()
    # Return the same master instead of recomputing its palette for every frame.
    code['pixelate_combo_master'] = lambda: (master, grip)
    result = {}
    for clip in ('idle_armed', 'stow'):
        for index, (item, image) in enumerate(zip(manifest['clips'][clip]['frames'], atlas_frames(manifest, clip))):
            drawing = item['drawing']
            original = Image.open(SOURCE/'out_final_bh120/frames'/f'{drawing}.png').convert('RGBA')
            rebuilt, ox, oy = code['combo_held_weapon'](original, drawing)
            bounds = image.getbbox()
            a, b = np.asarray(rebuilt), np.asarray(image.crop(bounds))
            assert a.shape == b.shape and np.array_equal(a[..., 3], b[..., 3]), drawing
            assert np.array_equal(a[a[..., 3] > 0], b[a[..., 3] > 0]), (drawing, 'reference registration')
            mask = np.zeros((image.height, image.width), dtype=bool)
            hand_core = np.zeros_like(mask)
            setting = cfg.get('armed' if drawing.startswith('armed_b') else drawing)
            process = clip == 'idle_armed' or index < 5
            assert bool(setting) == process, (drawing, 'Unexpected weapon annotation coverage')
            if setting:
                point, angle, _, fingers = setting
                if drawing.startswith('armed_b'):
                    cyan = PR.cyan_mask(np.asarray(original)); cyan[:75] = False
                    yy, xx = np.nonzero(cyan)
                    dx, dy = round(float(xx.mean())-39.2222222222), round(float(yy.mean())-85.7777777778)
                    point = (point[0]+dx, point[1]+dy)
                    fingers = [(x+dx, y+dy) for x, y in fingers]
                shift = np.array(bounds[:2]) - [ox, oy]
                dx, dy = np.array(point) + shift
                c, s = np.cos(np.radians(angle)), np.sin(np.radians(angle))
                gx, gy = grip
                tool = master.transform(image.size, Image.Transform.AFFINE,
                    (c, s, gx-c*dx-s*dy, -s, c, gy+s*dx-c*dy), resample=Image.Resampling.NEAREST)
                mask = tone.grow(np.asarray(tool)[..., 3] > 0)
                finger_mask = Image.new('L', image.size)
                ImageDraw.Draw(finger_mask).polygon([(int(x+shift[0]), int(y+shift[1])) for x, y in fingers], fill=255)
                hand = np.asarray(finger_mask) > 0
                hand_core = hand & ~tone.grow(~hand)
                mask &= ~hand_core
                method = 'COMBO_HELD native transform + one-pixel guard; foreground finger core restored'
            else:
                # These seven committed drawings have no tool annotations.
                # Deliberately overexclude the upper-back lamp neighbourhood.
                ix = tone.indices(image)
                yy, xx = np.nonzero(ix == 30)
                assert len(xx), drawing
                upper = yy <= yy.min() + 10
                x0, x1 = int(xx[upper].min())-10, int(xx[upper].max())+11
                y0, y1 = int(yy[upper].min())-22, int(yy[upper].max())+12
                mask[max(0,y0):min(image.height,y1), max(0,x0):min(image.width,x1)] = True
                method = 'Unannotated legacy stow: conservative upper-back cyan bounding region; uncertain hair/skin samples'
            labels = tone.materials(image, exclude=mask)
            values = {}
            for names in (tone.NAMES, tone.HAIR):
                for key, name in names.items():
                    n = int((labels == key).sum())
                    if n == 0:
                        values[name] = dict(n=0, limitation='empty visible sample')
                    else:
                        # stats uses the HAIR dictionary identity to include mean.
                        values[name] = tone.stats(image, labels, {key: name})[name]
                        if key in tone.HAIR:
                            values[name]['mean'] = float((np.asarray(image)[..., :3] @ tone.LUMA)[labels == key].mean())
                        values[name]['delta'] = {k: values[name][k]-target[name][k]
                                                for k in ('p10', 'median') if k in values[name]}
            result[drawing] = dict(clip=clip, mask_method=method, stats=values, process=process,
                                   image=image, exclusion=mask, hand_mask=hand_core)
    assert sum(row['process'] for row in result.values()) == 17
    assert sum(not row['process'] for row in result.values()) == 7
    return result


def preview(image, size=(228, 160), scale=6, pivot=None):
    frame = Image.new('RGB', size, BG)
    if pivot is None:
        bounds = image.getbbox()
        crop = image.crop(bounds)
        frame.paste(crop, ((size[0] - crop.width)//2, size[1] - crop.height - 4), crop)
    else:
        frame.paste(image, (size[0]//2-pivot[0], size[1]-4-pivot[1]), image)
    return frame.resize((size[0]*scale, size[1]*scale), Image.Resampling.NEAREST)


def comparison(manifest, sources, outputs, idle):
    cell = (228 * 6, 160 * 6 + 26)
    sheet = Image.new('RGB', (cell[0] * 3, cell[1] * 18 + 35), BG)
    draw = ImageDraw.Draw(sheet)
    draw.text((10, 10), '6x nearest / idle0 | original tone baseline | corrected v2; stow: first 5 only', fill='white')
    row = 0
    for clip in (*CLIPS, 'idle_armed', 'stow'):
        frames = [f for f in manifest['clips'][clip]['frames'] if f['drawing'] in outputs]
        for index in (0, len(frames)//2, len(frames)-1):
            drawing = frames[index]['drawing']
            y = 35 + row * cell[1]
            for column, (name, image) in enumerate([('idle0', idle), (drawing+' before', sources[drawing]),
                                                    (drawing+' corrected', outputs[drawing])]):
                draw.text((column*cell[0]+8, y+5), f'{clip} [{index}] {name}', fill='white')
                sheet.paste(preview(image), (column*cell[0], y+26))
            row += 1
    sheet.save(OUT / 'attack-tone-compare.png')


def review_sheets(manifest, outputs, clips=(*CLIPS, 'idle_armed', 'stow')):
    """All manifest frames, paired with raw sources; unprocessed stow stays raw."""
    sizes = {}
    for clip in clips:
        record = manifest['clips'][clip]
        originals = atlas_frames(manifest, clip)
        width, height, columns = 456, 688, 4
        sheet = Image.new('RGB', (width*columns, 30+height*((len(originals)+columns-1)//columns)), BG)
        draw = ImageDraw.Draw(sheet)
        draw.text((8, 8), f'{clip} / all manifest frames in order / 2x nearest / raw above current', fill='white')
        for index, (item, original) in enumerate(zip(record['frames'], originals)):
            drawing = item['drawing']
            x, y = index % columns * width, 30 + index // columns * height
            current = outputs.get(drawing, original)
            changed = drawing in outputs
            assert changed == (clip != 'stow' or index < 5), (clip, index, 'Unexpected preview coverage')
            draw.text((x+8, y+5), f'[{index}] {drawing} / {item["ticks"]} ticks / raw', fill='white')
            draw.text((x+8, y+349), 'corrected preview' if changed else 'untouched / no weapon track', fill='white')
            sheet.paste(preview(original, scale=2, pivot=record['pivot']), (x, y+24))
            sheet.paste(preview(current, scale=2, pivot=record['pivot']), (x, y+368))
        name = f'{clip}-review.png' if clip in CLIPS else f'transition-review-{int(clip == "stow")}.png'
        path = OUT / name
        sheet.save(path)
        with Image.open(path) as saved:
            assert saved.size == sheet.size and saved.convert('RGB').tobytes() == sheet.tobytes(), name
        sizes[name] = sheet.size
    return sizes


def gif(name, sequence, outputs, manifest, factor=1, check=False):
    frames = [preview(outputs[item['drawing']], scale=3,
                      pivot=manifest['clips']['deflect' if item['drawing'].startswith('deflect_') else 'attack_1']['pivot'])
              for item in sequence]
    colors = sorted({c for im in frames for _, c in im.getcolors(256)})
    assert len(colors) <= 256
    palette = [v for c in colors for v in c] + [0] * (768 - len(colors)*3)
    lookup = np.zeros(1 << 24, dtype=np.uint8)
    for i, (r, g, b) in enumerate(colors):
        lookup[(r << 16) | (g << 8) | b] = i
    encoded = []
    for im in frames:
        a = np.asarray(im, dtype=np.uint32)
        p = Image.fromarray(lookup[(a[..., 0] << 16) | (a[..., 1] << 8) | a[..., 2]])
        p.putpalette(palette)
        assert p.convert('RGB').tobytes() == im.tobytes()
        encoded.append(p)
    ticks = np.cumsum([0] + [item['ticks'] for item in sequence])
    boundaries = [round(int(t)*100/60)*10*factor for t in ticks]
    durations = np.diff(boundaries).tolist()
    path = OUT / (name + '.gif')
    if not check:
        encoded[0].save(path, save_all=True, append_images=encoded[1:], duration=durations,
                        loop=0, disposal=2, optimize=False)
    with Image.open(path) as decoded:
        elapsed = 0
        for i in range(decoded.n_frames):
            decoded.seek(i)
            source = boundaries.index(elapsed)
            assert decoded.convert('RGB').tobytes() == frames[source].tobytes()
            elapsed += decoded.info['duration']
        assert elapsed == boundaries[-1]
    return dict(ticks=int(ticks[-1]), durations_ms=durations, duration_ms=elapsed,
                sequence=[dict(drawing=f['drawing'], ticks=f['ticks']) for f in sequence])


def hand_comparison(sources, outputs, hand_masks):
    rows = [(fid, mask) for fid, mask in hand_masks.items() if mask.any()]
    sheet = Image.new('RGB', (912, len(rows) * 250 + 30), BG)
    draw = ImageDraw.Draw(sheet)
    draw.text((8, 8), '6x nearest / original tone baseline | corrected v2 / original hand-mask bounds + 8px', fill='white')
    for row, (fid, mask) in enumerate(rows):
        yy, xx = np.nonzero(mask)
        box = (int(xx.min())-8, int(yy.min())-8, int(xx.max())+9, int(yy.max())+9)
        for col, image in enumerate((sources[fid], outputs[fid])):
            crop = image.crop(box)
            scale = min(6, 440 // crop.width, 220 // crop.height)
            zoom = crop.resize((crop.width*scale, crop.height*scale), Image.Resampling.NEAREST)
            draw.text((col*456+8, row*250+34), f'{fid} {scale}x', fill='white')
            sheet.paste(zoom, (col*456+8, row*250+55), zoom)
    sheet.save(OUT / 'hand-tone-review.png')


def write_report(data):
    rows = data['drawings']
    maximum = lambda row, names: max(abs(v) for name in names for v in row['deviations'][name]['after'].values())
    transitions = {fid: row for fid, row in rows.items() if 'v4_previous' in row}
    isolated_misses = [(fid, row['polish']['after']['isolated'] - row['v4_previous']['polish']['after']['isolated'])
                       for fid, row in transitions.items()
                       if row['polish']['after']['isolated'] > row['v4_previous']['polish']['after']['isolated']]
    lines = ['<!-- attack-polish-report:start -->', '## Attacks, armed idle and stow: version-four scoped correction', '',
        f"- Rechecked {len(rows)} frames. This pass updated only 12 idle_armed frames, the first 5 stow frames and 3 affected comparison images. The 26 new attack/deflect and 15 movement frame files retain their pre-run SHA-256 hashes. The final 7 stow frames were left unprocessed.",
        '- Dark clothing in 17 transitions skips exact matching and luminance capping entirely to preserve original game pixels. Exact scarf matching and brown, boot, skin and hair mappings are unchanged. The other 41 frames retain version-three dark clothing processing.',
        '- This pass compares measured version-three validation.json values before and after. The later metrics table for all 43 frames retains its version-two v3_baseline comparison. Comparison images use the original color-correction baseline. All measurements use fixed source material masks.',
        '- The 17 transitions still lock the skin palette colors visible on the face and preserve same-category, same-color pixels throughout each frame. Faces in 26 attacks/deflects retain their original color-correction baseline. Skin deviations in two specified stow transitions are report-only if already present before correction with every skin pixel unchanged.',
        f"- Dimensions, alpha, outline, cyan light strips, protected weapon area, unclassified regions, face and saved-pixel readback assertions passed. All non-dark-clothing pixels of the 17 frames match pre-run output pixel for pixel. There are {len(data['failures'])} failures against ±4 plus {len(data['skin_report_only'])} pre-existing report-only skin deviations; {len(data['goal_misses'])} scarf acceptance failures; {len(data['cap_misses'])} dark clothing standard deviation/isolated-pixel failures against version two.",
        f"- Maximum dark clothing standard deviation {max(r['polish']['after']['dark']['std'] for r in rows.values()):.3f}. Isolated pixels total {sum(r['previous_polish']['isolated'] for r in rows.values())} → {sum(r['polish']['after']['isolated'] for r in rows.values())}.",
        f"- Across the 17 frames all {sum(r['v4_dark_source_pixels'] for r in transitions.values())} dark clothing pixels match original game art pixel for pixel. Every median deviation returned from -9.886 to 0. Maximum dark clothing standard deviation is {max(r['polish']['after']['dark']['std'] for r in transitions.values()):.3f}.",
        f"- Against version three, isolated pixel counts increased in {len(isolated_misses)} frames (below), missing the no-increase requirement. Restoring original dark clothing pixels preserves these measurements without additional despiking.",
        f"- Froze and checked SHA-256 for {len(data['source_sha256'])} protected files, covering remaining final_move outputs and all of game/, out_final_bh120/ and final_combo/. The inventory is unchanged.",
        '- `tone-attacks/validation.json` retains its original version-three bytes as scoped. It is a historical record and does not reflect current metrics/hashes for the 17 version-four frames. This report records version-four measurements and output hashes. Gray hair remains report-only.', '',
        '### 17 frames this pass: version three → version four', '',
        '| drawing | Dark clothing pixels matching the game | Dark clothing P10 deviation | Dark clothing median deviation | Dark clothing σ | Isolated pixels |',
        '|---|---:|---:|---:|---:|---:|']
    for fid, row in transitions.items():
        prior = row['v4_previous']
        before, after = prior['deviations'][tone.NAMES[1]]['after'], row['deviations'][tone.NAMES[1]]['after']
        lines.append(f"| {fid} | {row['v4_dark_source_pixels']} | {before['p10']:+.3f} → {after['p10']:+.3f} | {before['median']:+.3f} → {after['median']:+.3f} | {prior['polish']['after']['dark']['std']:.3f} → {row['polish']['after']['dark']['std']:.3f} | {prior['polish']['after']['isolated']} → {row['polish']['after']['isolated']} |")
    lines += ['', 'Isolated pixel increases this pass:' + '; '.join(f'{fid} +{increase}' for fid, increase in isolated_misses) + '.', '',
        '### Per-frame metrics', '',
        'Each cell shows measured version two → current (current minus idle0). σ is luminance standard deviation, B−R is mean blue minus red. Dark clothing σ ≤16.5. Only scarf has required maximum absolute per-color proportion difference ≤0.01 and absolute B−R difference ≤1.5. Dark clothing per-color differences are informational. Count isolated pixels over the full image with four opaque neighbors and each luminance difference >30. No frame may increase.', '',
        '| drawing | Dark clothing σ | Dark clothing B−R | Scarf σ | Scarf B−R | Maximum per-color dark clothing difference (report) | Maximum per-color scarf difference | Isolated pixels before → after |',
        '|---|---:|---:|---:|---:|---:|---:|---:|']
    for fid, row in rows.items():
        p = row['polish']
        cells = [f"{row['previous_polish'][group][metric]:.2f} → {p['after'][group][metric]:.2f} ({p['idle_delta'][group][metric]:+.2f})"
                 for group, metric in [('dark','std'),('dark','blue_red'),('scarf','std'),('scarf','blue_red')]]
        cells += [f"{row['distribution_errors'][tone.NAMES[key]]['palette_max']:.6f}" for key in (1, 4)]
        cells += [f"{row['previous_polish']['isolated']} → {p['after']['isolated']}"]
        lines.append(f"| {fid} | " + ' | '.join(cells) + ' |')
    lines += ['', '### Quantile and warm-hair acceptance', '',
              '| drawing | Maximum five-category P10/median deviation (including report-only skin) | Maximum deviation of four warm-hair metrics | Maximum deviation of four gray-hair metrics (report) |',
              '|---|---:|---:|---:|']
    for fid, row in rows.items():
        lines.append(f"| {fid} | {maximum(row, tone.NAMES.values()):.3f} | {maximum(row, [tone.HAIR[6]]):.3f} | {maximum(row, [tone.HAIR[7]]):.3f} |")
    lines += ['', 'Mandatory acceptance failures:' + ('None.' if not data['failures'] else ''), '']
    lines += [f"- {fid}: {name} {key} relative to idle0 {value:+.3f}." for fid, name, key, value in data['failures']]
    lines += ['', 'Dark clothing standard deviation/isolated-pixel failures:' + ('None.' if not data['cap_misses'] else ''), '']
    lines += [f'- {fid}: {name} {metric} = {value:+.6f}.' for fid, name, metric, value in data['cap_misses']]
    lines += ['', 'The isolated-pixel list above uses the version-two baseline and includes existing deviations in frozen attack frames. For version three to four, use the 17-frame table. No despiking step, mask adjustment or relaxed acceptance.']
    lines += ['', 'Existing report-only skin items:' + ('None.' if not data['skin_report_only'] else ''), '']
    lines += [f"- {row['drawing']}: skin {row['metric']} relative to idle0 {row['before']:+.3f} → {row['after']:+.3f}. All {row['pixels']} skin pixels are pixel-identical."
              for row in data['skin_report_only']]
    lines += ['', 'Failures against scarf per-color proportion ≤0.01 and blue-minus-red difference ≤1.5:' + ('None.' if not data['goal_misses'] else ''), '']
    lines += [f'- {fid}: {name} {metric} = {value:+.6f}.' for fid, name, metric, value in data['goal_misses']]
    for fid, name, metric, _ in data['goal_misses']:
        if metric != 'palette_max':
            continue
        scarf_key = tone.NAMES[4]
        sample, target = rows[fid]['after'][scarf_key], data['target'][scarf_key]
        lines.append(f'- {fid} has {sample["n"]} pixels in {name} against {target["n"]} target pixels. Used the specified floor sampling without adjusting allocation or loosening thresholds. Out-of-tolerance colors:')
        for color in sorted(sample['palette'].keys() | target['palette'].keys(), key=int):
            actual, expected = sample['palette'].get(color, 0), target['palette'].get(color, 0)
            delta = actual / sample['n'] - expected / target['n']
            if abs(delta) > .01 + 1e-9:
                lines.append(f'  - #{color}: {actual}/{sample["n"]} versus {expected}/{target["n"]}, proportion difference {delta:+.6f}.')
    lines += ['', '### Last 7 stow frames: untreated luminance differences', '',
        'For each material, the reference is the combined mean of all pixels in the first 5 corrected stow frames. Table values subtract this from the original means of the final 7. Those 7 have no weapon tracking and retain the original conservative head/back exclusion region. Occlusion makes hair/skin samples especially uncertain. Empty samples are shown as —.', '',
        '| drawing | Dark clothing | Brown | Boots | Scarf | Skin |', '|---|---:|---:|---:|---:|---:|']
    for fid, row in data['transitions'].items():
        if row['process']:
            continue
        cells = [f"{row['stats'][name]['delta_corrected_first5_mean']:+.3f}" if row['stats'][name]['n'] else '—'
                 for name in tone.NAMES.values()]
        lines.append(f"| {fid} | " + ' | '.join(cells) + ' |')
    lines += ['', 'Combined luminance baseline for first 5:' + '; '.join(f"{name} {values['mean']:.3f}" for name, values in data['stow_first5'].items()) + '.', '',
        '### Outputs and checks', '',
        '- `attack-tone-compare.png`: first/middle/last of six clips; stow uses only its first 5 corrected frames. `hand-tone-review.png`: before/after hands and adjacent details.',
        '- `attack_1-review.png`, `attack_2-review.png`, `attack_3-review.png`, `deflect-review.png`, `transition-review-0.png` and `transition-review-1.png` retain full manifest frame order. Each cell shows the original frame above and current preview below. The last 7 stow frames show the source in both positions and are marked untreated.',
        '- Three attack GIFs retain original file bytes. Decoding checked colors and cumulative duration per frame. Four attack/deflect review sheets, hand comparisons, movement comparisons and six movement GIFs retain original bytes.',
        '- Only attack-tone-compare.png, transition-review-0.png and transition-review-1.png were updated this pass, retaining original layouts and untreated areas. Static inspection does not establish flicker-free real-time playback.',
        '- Discrete gray-hair palette deviations, two existing skin deviations and luminance differences in the last 7 untreated stow frames remain outside this pass\'s scope.',
        '- Recheck/rebuild: run `-B tone_attacks.py` with repository Python to write only the 17 specified frames, 3 comparison sheets and this report, asserting other file hashes unchanged. Inherited isolated-pixel/scarf failures still report a nonzero exit. `-B tone_correct.py --polish-check` performs read-only verification of 15 movement frames, 6 GIFs and original back weapon assertions.', '',
        '### Version-four SHA-256 hashes for 17 output frames', '', '| drawing | SHA-256 |', '|---|---|']
    lines += [f"| {fid} | {row['output_sha256']} |" for fid, row in transitions.items()]
    lines += ['<!-- attack-polish-report:end -->', '']
    path = HERE / 'tone-report.md'
    previous = path.read_text(encoding='utf-8')
    start, end = '<!-- attack-polish-report:start -->', '<!-- attack-polish-report:end -->'
    block = tone.english_material_names('\n'.join(lines))
    if start in previous:
        prefix, rest = previous.split(start, 1)
        _, suffix = rest.split(end, 1)
        content = prefix + block + suffix.lstrip('\n')
    else:
        content = previous.rstrip() + '\n\n' + block
    content = content.replace('# Final movement frame polish, version three — 2026-11-04', '# Final movement frame polish, version four — 2026-11-04', 1)
    content = content.replace('This report covers the current offline preview without game integration. Before values are the version-two outputs on disk at the start of this task, with per-frame metrics and pixel hashes frozen in v3_baseline and protected against reruns. Before/legacy baseline in the comparison images still means the original three-quantile correction baseline.',
        'This report covers the current offline preview without game integration. Version four changes only dark clothing in 17 armed idle/stow frames; results are in the latter half. Movement sections retain version three\'s method and version two→three values. The 15 movement frames and related outputs are byte-identical. v3_baseline is the historical version-two baseline.', 1)
    path.write_text(content, encoding='utf-8')


def main():
    previous = read(OUT / 'validation.json')  # Preserve this v3 evidence byte-for-byte.
    previous_rows = previous['drawings']
    manifest = read(GAME / 'manifest.json')
    selected = [f['drawing'] for clip, count in [('idle_armed', 12), ('stow', 5)]
                for f in manifest['clips'][clip]['frames'][:count]]
    assert len(set(selected)) == 17
    allowed = {OUT/'frames'/f'{fid}.png' for fid in selected}
    allowed |= {OUT/name for name in ('attack-tone-compare.png', 'transition-review-0.png', 'transition-review-1.png')}
    allowed.add(HERE/'tone-report.md')
    roots = (HERE, ROOT/'game', SOURCE/'out_final_bh120', SOURCE/'final_combo')
    files_before = {p for root in roots for p in root.rglob('*') if p.is_file()}
    protected = files_before - allowed
    hashes = {p.relative_to(ROOT).as_posix(): digest(p) for p in protected}
    exclusions, audit, hand_masks = weapon_masks(manifest)
    idle, idle_labels = tone.idle_reference()
    target = tone.stats(idle, idle_labels) | tone.stats(idle, idle_labels, tone.HAIR)
    idle_metrics = tone.polish_metrics(idle, idle_labels)
    transitions = transition_inputs(manifest, target)
    sources, outputs, records, cap_misses = {}, {}, {}, []
    for clip in (*CLIPS, 'idle_armed', 'stow'):
        for item, image in zip(manifest['clips'][clip]['frames'], atlas_frames(manifest, clip)):
            drawing = item['drawing']
            if drawing in outputs:
                assert records[drawing]['source_rgba_sha256'] == hashlib.sha256(image.tobytes()).hexdigest(), ('Shared drawing mismatch', drawing)
                continue
            transition = transitions.get(drawing)
            if transition and not transition['process']:
                continue
            exclusion = transition['exclusion'] if transition else exclusions[drawing]
            hand = transition['hand_mask'] if transition else hand_masks[drawing]
            legacy, old_labels, _ = tone.correct(image, exclude=exclusion, hand_mask=hand, polish=False)
            corrected, labels, record = tone.correct(image, exclude=exclusion, hand_mask=hand,
                                                      skip_dark=transition is not None)
            assert np.array_equal(old_labels, labels), (drawing, 'Material labels changed')
            assert not np.any((labels >= 6) & hand), (drawing, 'Hand classified as hair')
            face = tone.face_mask(image, labels, exclude=exclusion)
            before = image if transition else legacy
            if transition:
                pixels = np.array(corrected)
                record['face_restored_pixels'] = int(np.any(pixels[face] != np.asarray(image)[face], axis=-1).sum())
                ix = tone.indices(image)
                locked = np.zeros_like(face)
                locked_colors = {}
                for key in np.unique(labels[face & (labels > 0)]):
                    colors = np.unique(ix[face & (labels == key)])
                    locked_colors[int(key)] = colors.tolist()
                    locked |= (labels == key) & np.isin(ix, colors)
                record['face_color_lock'] = dict(source_palette=locked_colors, pixels=int(locked.sum()),
                                                extra_pixels=int((locked & ~face).sum()),
                                                restored_pixels=int(np.any(pixels[locked] != np.asarray(image)[locked], axis=-1).sum()))
                pixels[locked | face] = np.asarray(image)[locked | face]
                corrected = Image.fromarray(pixels)
                for color in np.unique(ix[labels == 5]):
                    assert len(np.unique(pixels[(labels == 5) & (ix == color)], axis=0)) == 1, (drawing, 'Skin palette split')
                record['after'] = tone.stats(corrected, labels)
                record['hair_after'] = tone.stats(corrected, labels, tone.HAIR)
                record['polish']['before'] = tone.polish_metrics(image, labels)
                record['polish']['after'] = tone.polish_metrics(corrected, labels)
            verify_pixels(image, corrected, exclusion, labels, face, before)
            path = OUT/'frames'/f'{drawing}.png'
            baseline = tone.polish_baseline(previous_rows[drawing], path, labels)
            record['v3_baseline'] = baseline
            cap_misses += tone.dark_cap_failures(drawing, corrected, labels, baseline)
            saved = Image.open(path).convert('RGBA')
            if transition:
                dark = labels == 1
                assert drawing in selected
                assert np.array_equal(np.asarray(corrected)[dark], np.asarray(image)[dark]), (drawing, 'Dark clothing differs from game')
                assert np.array_equal(np.asarray(corrected)[~dark], np.asarray(saved)[~dark]), (drawing, 'Non-dark v3 pixels changed')
                assert record['after'][tone.NAMES[1]]['median'] == target[tone.NAMES[1]]['median'], (drawing, 'Dark median differs from idle0')
                record['v4_dark_source_pixels'] = int(dark.sum())
                record['v4_previous'] = previous_rows[drawing]
                corrected.save(path)
            else:
                assert saved.tobytes() == corrected.tobytes(), (drawing, 'Attack pixels changed')
                assert digest(path) == previous_rows[drawing]['output_sha256'], (drawing, 'Attack file hash changed')
            assert Image.open(path).convert('RGBA').tobytes() == corrected.tobytes(), (drawing, 'Saved pixels differ')
            sources[drawing], outputs[drawing] = before, corrected
            record['deviations'] = deviations(record, target)
            record['distribution_errors'] = tone.distribution_errors(record['after'], target)
            record['previous_polish'] = baseline['metrics']
            record['skin_pixels_unchanged'] = bool(np.array_equal(np.asarray(image)[labels == 5],
                                                                np.asarray(corrected)[labels == 5]))
            record['mask'] = dict(method=transition['mask_method']) if transition else audit[drawing]
            record['face_protected_pixels'] = int(face.sum())
            record['face_reference'] = 'original' if transition else 'pre_polish_correction'
            record['source_rgba_sha256'] = hashlib.sha256(image.tobytes()).hexdigest()
            record['output_sha256'] = digest(path)
            record['polish']['idle_delta'] = {group: {key: record['polish']['after'][group][key] - idle_metrics[group][key]
                                                    for key in ('mean', 'std', 'blue_red')} for group in ('dark', 'scarf')}
            records[drawing] = record
    assert len(records) == 43, ('Expected 26 attack + 17 transition drawings', len(records))
    move_frames = list((HERE/'pixel').glob('*.png'))
    assert len(move_frames) == 15
    comparison(manifest, sources, outputs, idle)
    review_sheets(manifest, outputs, clips=('idle_armed', 'stow'))
    sequence = [item for clip in CLIPS[:3] for item in manifest['clips'][clip]['frames']]
    timing = {name: gif(name, sequence if name.startswith('combo') else manifest['clips']['deflect']['frames'], outputs, manifest, factor, check=True)
              for name, factor in [('combo_tone', 1), ('combo_tone_slow4', 4), ('deflect_tone', 1)]}
    assert timing == previous['timing'], 'Attack GIF timing changed'
    assert timing['combo_tone_slow4']['duration_ms'] == timing['combo_tone']['duration_ms'] * 4
    for path, sha in hashes.items():
        assert digest(ROOT/path) == sha, path
    first5 = [records[f['drawing']]['after'] for f in manifest['clips']['stow']['frames'][:5]]
    stow_reference = {name: dict(n=sum(row[name]['n'] for row in first5),
                                mean=sum(row[name]['mean']*row[name]['n'] for row in first5)/sum(row[name]['n'] for row in first5))
                      for name in tone.NAMES.values()}
    for row in transitions.values():
        for key in ('image', 'exclusion', 'hand_mask'):
            del row[key]
        if not row['process']:
            for name in tone.NAMES.values():
                if row['stats'][name]['n']:
                    row['stats'][name]['delta_corrected_first5_mean'] = row['stats'][name]['mean'] - stow_reference[name]['mean']
    failures, skin_report_only, goal_misses = [], [], []
    for fid, row in records.items():
        for name, values in row['deviations'].items():
            if name == tone.HAIR[7]:
                continue
            for key, value in values['after'].items():
                if abs(value) <= 4 + 1e-9:
                    continue
                before = values['before'][key]
                if (fid in ('tw_armed__stow_0_2', 'tw_stow_0__stow_1_m') and name == tone.NAMES[5]
                        and abs(before) > 4 + 1e-9 and abs(value - before) <= 1e-9
                        and row['skin_pixels_unchanged']):
                    skin_report_only.append(dict(drawing=fid, metric=key, before=before, after=value,
                                                 pixels=values['n']))
                else:
                    failures.append((fid, tone.MATERIAL_LABELS[name], key, float(value)))
        for name, errors in row['distribution_errors'].items():
            if name != tone.NAMES[4]:
                continue
            for key, limit in (('palette_max', .01), ('blue_red', 1.5)):
                if abs(errors[key]) > limit + 1e-9:
                    goal_misses.append((fid, tone.MATERIAL_LABELS[name], key, errors[key]))
    data = dict(task='move-polish-v4-2026-11-04', target=target, idle_metrics=idle_metrics, drawings=records, timing=timing,
                source_sha256=hashes, transitions=transitions, stow_first5=stow_reference,
                distinct_drawings=len(records), failures=failures, goal_misses=goal_misses, cap_misses=cap_misses,
                skin_report_only=skin_report_only, unchanged_stow_drawings=7)
    write_report(data)
    assert {p for root in roots for p in root.rglob('*') if p.is_file()} == files_before, 'File inventory changed'
    for path, sha in hashes.items():
        assert digest(ROOT/path) == sha, (path, 'Protected file hash changed')
    print(json.dumps(dict(drawings=len(records), failures=failures, goal_misses=goal_misses,
                          cap_misses=cap_misses,
                          dark_source_identical=17, unchanged_move_frames=len(move_frames),
                          unchanged_attack_drawings=26, unchanged_files=len(hashes),
                          skin_report_only=skin_report_only,
                          untouched_stow=7, combo_ticks=timing['combo_tone']['ticks'],
                          deflect_ticks=timing['deflect_tone']['ticks']), ensure_ascii=True))
    assert not failures, ('Attack tone acceptance failed; see saved report', failures)
    assert not cap_misses, ('Dark clothing acceptance failed; see saved report', cap_misses)
    assert not goal_misses, ('Attack distribution acceptance failed; see saved report', goal_misses)


if __name__ == '__main__':
    main()
