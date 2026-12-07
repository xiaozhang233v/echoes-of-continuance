"""Preview-only fix3 alignment, contact sheets and 60 Hz playback. Never exports game assets.

Use the repository sprite-gen Python with -B. Run --align before vfx_combo.py,
then --previews after compose_move.py --fix3 and make_move_previews.py --fix3.
"""
import argparse
import hashlib
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
SOURCE = HERE.parent
ROOT = SOURCE.parents[3]
GAME = ROOT / 'game/assets/characters/elias'
OUT = HERE / 'fix3'
TONE = HERE / 'tone-attacks/frames'
ATTACKS = ('attack_1', 'attack_2', 'attack_3')
BG, GROUND, TEXT = (38, 42, 50), (107, 117, 125), (225, 230, 235)


def read(path):
    return json.loads(path.read_text(encoding='utf-8'))


def write(name, data):
    (OUT / name).write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')


def protected_check():
    baseline = read(OUT / 'protected-inputs.json')
    for name, digest in baseline.items():
        assert hashlib.sha256((ROOT / name).read_bytes()).hexdigest() == digest, name
    return len(baseline)


def align():
    manifest = read(GAME / 'manifest.json')
    meta = read(SOURCE / 'out_final_bh120/frames/combo_meta.json')
    audit = read(OUT / 'alignment-audit.json')
    rows, images = {}, {}
    for key, item in meta.items():
        image = Image.open(TONE / (key + '.png')).convert('RGBA')
        box = image.getbbox()
        measured = audit['rows'][key]
        old = measured['old_sampler_offset']
        target = 26 if key == 'combo_c6' else 22
        shift = target - old[0]
        rows[key] = dict(old_composed_offset=old, composed_offset=[target, old[1]],
                         translation=[shift, 0], old_bbox=list(box),
                         hip_composed_x=measured['hip_before'][0]-old[0],
                         hip_source=measured['hip_method'])
        images[key] = image
    # Retain the complete 210px source rectangle, including transparent margins.
    # Equal extension also keeps the character pivot at the canvas centre.
    padding = max(abs(r['translation'][0]) for r in rows.values())
    size, pivot = [210 + 2 * padding, 151], [105 + padding, 149]
    (OUT / 'frames').mkdir(exist_ok=True)
    for key, row in rows.items():
        row['translation'][0] += padding
        dx, dy = row['translation']
        image = images[key]
        canvas = Image.new('RGBA', size)
        canvas.paste(image, (dx, dy))
        original = np.asarray(image)
        after = np.asarray(canvas)
        yy, xx = np.nonzero(original[..., 3])
        assert np.all((xx + dx >= 0) & (xx + dx < size[0]))
        assert np.array_equal(original[yy, xx], after[yy + dy, xx + dx])
        assert np.count_nonzero(original[..., 3]) == np.count_nonzero(after[..., 3])
        assert canvas.getbbox()[3] == image.getbbox()[3], key
        row['hip_before_relative'] = row['hip_composed_x'] + row['old_composed_offset'][0] - 105
        row['hip_after_relative'] = row['hip_composed_x'] + row['composed_offset'][0] - 105
        row['new_bbox'] = list(canvas.getbbox())
        row['pixel_count'] = len(xx)
        canvas.save(OUT / 'frames' / (key + '.png'))
    data = dict(frame_size=size, pivot=pivot, pad_x=padding, frames=rows,
                offset_space='padded area-sampler canvas, before source crop; +1 sampler x is already included in hip_composed_x',
                deflect=audit['deflect'], idle=dict(hip_relative_x=audit['manual_idle_hip'][0]-105,
                    method='visible hip centre, reviewed in pelvis-audit.png', uncertainty_px=audit['manual_uncertainty_px']))
    write('alignment.json', data)
    clips = {}
    for name in ATTACKS:
        clip = manifest['clips'][name].copy()
        clip.update(frame_size=size, pivot=pivot,
                    frame_files=['frames/' + f['drawing'] + '.png' for f in clip['frames']])
        assert clip['frames'] == manifest['clips'][name]['frames']
        assert clip['events'] == manifest['clips'][name]['events']
        clips[name] = clip
    write('attack-clips.json', dict(tick_rate=60, clips=clips))
    print('Aligned', len(rows), 'unchanged pixel drawings; canvas', size, 'pivot', pivot)
    return data


def position_check(alignment, manifest):
    rows = alignment['frames']
    idle_x = alignment['idle']['hip_relative_x']
    def hx(key, before=False):
        return idle_x if key == 'idle_armed' else rows[key]['hip_before_relative' if before else 'hip_after_relative']
    checks = []
    starts = ['idle_armed', 'combo_h1a', 'combo_h2a']
    sequences = {name: [start] + [f['drawing'] for f in manifest['clips'][name]['frames']] + ['idle_armed']
                 for name, start in zip(ATTACKS, starts)}
    for name, keys in sequences.items():
        for a, b in zip(keys, keys[1:]):
            checks.append(dict(sequence=name, a=a, b=b, before_px=abs(hx(b, True)-hx(a, True)), after_px=abs(hx(b)-hx(a))))
    for name, a, b in [('chain_1_to_2', 'combo_h1a', 'combo_b2'), ('chain_2_to_3', 'combo_h2a', 'combo_t2')]:
        checks.append(dict(sequence=name, a=a, b=b, before_px=abs(hx(b, True)-hx(a, True)), after_px=abs(hx(b)-hx(a))))
    maximum = max(r['after_px'] for r in checks)
    data = dict(threshold_px=6, maximum_before_px=max(r['before_px'] for r in checks), maximum_after_px=maximum,
                root_dx_excluded=True, transitions=checks, passed=maximum <= 6)
    write('position-check.json', data)
    w, h = alignment['frame_size']
    cell_w, cell_h = (w + 20) * 2, (h + 30) * 2
    sheet = Image.new('RGB', (10 * cell_w, 3 * cell_h), BG)
    draw = ImageDraw.Draw(sheet)
    for row, (name, keys) in enumerate(sequences.items()):
        for col, key in enumerate(keys):
            x, y = col * cell_w, row * cell_h
            im, piv = drawing(key, alignment, manifest)
            tile = Image.new('RGB', (w + 20, h + 30), BG)
            td = ImageDraw.Draw(tile)
            origin = (10 + alignment['pivot'][0], 20 + alignment['pivot'][1])
            tile.paste(im, (origin[0]-piv[0], origin[1]-piv[1]), im)
            td.line((0, origin[1], w+19, origin[1]), fill=GROUND)
            hip = round(origin[0] + hx(key))
            td.line((hip, 18, hip, origin[1]-1), fill=(255, 210, 150))
            td.text((3, 3), key.replace('combo_', '') + f' hip={hx(key):+.1f}', fill=TEXT)
            sheet.paste(tile.resize((cell_w, cell_h), Image.Resampling.NEAREST), (x, y))
    sheet.save(OUT / 'position-check.png')
    # A failed acceptance is retained in the report; it must not prevent review
    # of the prescribed +26 c6 pose, whose rear heel is already on the idle heel.
    return data


def drawing(key, alignment, manifest):
    if key == 'idle_armed':
        clip = manifest['clips'][key]
        return Image.open(TONE / (clip['frames'][0]['drawing'] + '.png')).convert('RGBA'), clip['pivot']
    return Image.open(OUT / 'frames' / (key + '.png')).convert('RGBA'), alignment['pivot']


def load_vfx():
    data = read(OUT / 'vfx/manifest.json')
    clips = data.get('clips', data)
    images = {}
    for name in ATTACKS:
        v = clips[name]
        if 'vfx' in v:
            v = v['vfx']; clips[name] = v
        images[name] = {}
        for layer in ('back', 'front'):
            if layer in v:
                path = OUT / v[layer]
                if not path.exists():
                    path = OUT / 'vfx' / Path(v[layer]).name
                image = Image.open(path).convert('RGBA')
                w, h = v['frame_size']
                assert image.size == (w * len(v['frame_ticks']), h)
                images[name][layer] = [image.crop((i*w, 0, (i+1)*w, h)) for i in range(len(v['frame_ticks']))]
    return clips, images


def render(key, alignment, manifest, vfx, effects, name=None, frame_index=0, root_x=0, label=''):
    canvas = Image.new('RGB', (380, 195), BG)
    d = ImageDraw.Draw(canvas)
    origin = (145 + round(root_x), 172)
    d.line((10, 172, 369, 172), fill=GROUND)
    d.text((8, 6), label, fill=TEXT)
    for layer in ('back', 'character', 'front'):
        if layer == 'character':
            image, pivot = drawing(key, alignment, manifest)
        elif name and layer in effects[name]:
            image, pivot = effects[name][layer][frame_index], vfx[name]['pivot']
        else:
            continue
        xy = (origin[0]-pivot[0], origin[1]-pivot[1])
        box = image.getbbox()
        if box:
            assert box[0]+xy[0] >= 0 and box[2]+xy[0] <= canvas.width, (key, layer, box, xy)
            assert box[1]+xy[1] >= 18 and box[3]+xy[1] <= canvas.height, (key, layer, box, xy)
        canvas.paste(image, xy, image)
    return canvas.resize((760, 390), Image.Resampling.NEAREST)


def save_gif(name, frames, factor):
    colors = sorted({color for frame in frames for _, color in frame.getcolors(256)})
    assert len(colors) <= 256
    palette = [v for color in colors for v in color] + [0] * (768 - 3*len(colors))
    lookup = np.zeros(1 << 24, dtype=np.uint8)
    for index, (r, g, b) in enumerate(colors):
        lookup[r << 16 | g << 8 | b] = index
    encoded = []
    for frame in frames:
        rgb = np.asarray(frame, dtype=np.uint32)
        p = Image.fromarray(lookup[rgb[..., 0] << 16 | rgb[..., 1] << 8 | rgb[..., 2]])
        p.putpalette(palette)
        assert p.convert('RGB').tobytes() == frame.tobytes()
        encoded.append(p)
    durations = [(round((i+1)*100/60)-round(i*100/60))*10*factor for i in range(len(frames))]
    path = OUT / (name + '.gif')
    encoded[0].save(path, save_all=True, append_images=encoded[1:], loop=0, duration=durations, optimize=False, disposal=2)
    with Image.open(path) as check:
        elapsed = 0
        boundaries = np.cumsum([0] + durations).tolist()
        for i in range(check.n_frames):
            check.seek(i)
            tick = boundaries.index(elapsed)
            assert check.convert('RGB').tobytes() == frames[tick].tobytes()
            elapsed += check.info['duration']
        assert elapsed == sum(durations)
    return dict(file=path.name, tick_count=len(frames), duration_ms=sum(durations), speed_divisor=factor)


def previews():
    manifest = read(GAME / 'manifest.json')
    alignment = read(OUT / 'alignment.json')
    positions = position_check(alignment, manifest)
    vfx, effects = load_vfx()
    frames, ticks = [], []
    x = 0.0
    for stage, name in enumerate((None, *ATTACKS, None)):
        if name is None:
            frame = render('idle_armed', alignment, manifest, vfx, effects, root_x=x, label='idle_armed')
            frames.extend([frame] * 12)
            ticks.extend([dict(drawing='idle_armed', root_x=x)] * 12)
            continue
        clip = manifest['clips'][name]
        assert vfx[name]['frame_ticks'] == [f['ticks'] for f in clip['frames']]
        limit = clip.get('chain_from', clip['ticks'])
        elapsed = 0
        for i, item in enumerate(clip['frames']):
            for t in range(item['ticks']):
                if elapsed >= limit:
                    break
                # Accumulate exactly the manifest dx over its unchanged tick duration.
                x += item['dx'] / item['ticks']
                frames.append(render(item['drawing'], alignment, manifest, vfx, effects, name, i, x, name+' '+item['drawing']))
                ticks.append(dict(clip=name, drawing=item['drawing'], root_x=x, clip_tick=elapsed))
                elapsed += 1
            if elapsed >= limit:
                break
    assert math.isclose(x, 36, abs_tol=1e-8), x
    assert len(frames) == 12 + 26 + 19 + 41 + 12
    files = [save_gif('combo_fixed', frames, 1), save_gif('combo_fixed_slow4', frames, 4)]
    solo, x = [], 0.0
    for i, item in enumerate(manifest['clips']['attack_1']['frames']):
        for _ in range(item['ticks']):
            x += item['dx'] / item['ticks']
            solo.append(render(item['drawing'], alignment, manifest, vfx, effects, 'attack_1', i, x, item['drawing']))
    files.append(save_gif('attack_1_slow8', solo, 8))
    sheet = Image.new('RGB', (4*760, 6*390), BG)
    for row, name in enumerate(ATTACKS):
        for i, item in enumerate(manifest['clips'][name]['frames']):
            image = render(item['drawing'], alignment, manifest, vfx, effects, name, i, label=name+' '+item['drawing'])
            sheet.paste(image, ((i%4)*760, (row*2+i//4)*390))
    sheet.save(OUT / 'vfx-sheet.png')
    write('preview-check.json', dict(files=files, ticks=ticks, total_root_dx_px=36, ground_y_px=172,
                                     position=positions, protected_files=protected_check()))
    print('Preview pixels/timing/root dx/protected inputs passed; pelvis <=6px:', positions['passed'],
          'maximum:', positions['maximum_after_px'])


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--align', action='store_true')
    parser.add_argument('--previews', action='store_true')
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    if args.align:
        align()
    if args.previews:
        previews()
    if args.check:
        print('Protected input files unchanged:', protected_check())
        result = position_check(read(OUT / 'alignment.json'), read(GAME / 'manifest.json'))
        assert result['passed'], ('Pelvis discontinuity exceeds 6px', result['maximum_after_px'])
