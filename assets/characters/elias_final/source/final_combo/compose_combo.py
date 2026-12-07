"""Offline fixed Arc Cutter composite. Run with sprite-gen's venv Python -B.

Edit tool_track.json / head_path.json, then rerun this file. All grip/hand coordinates are in
the unscaled, component-cropped body frame; angles are clockwise degrees.
Only the listed output PNG/GIF files and derived metadata in the track change.
"""
import hashlib
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.dont_write_bytecode = True
import normalize_combo as norm
import head_path as hp

HERE = Path(__file__).resolve().parent
ROOT = norm.ROOT
BG = '#262A32'
ORIGINAL_IDS = list(norm.LANDMARKS)
HOLDS = {'a6': ['h1a'], 'b6': ['h2a']}
IDS = [fid for original in ORIGINAL_IDS for fid in [original, *HOLDS.get(original, [])]]
PERSPECTIVE = {'b3', 'b4', 'b5'}
BEHIND = {'a5', 'a6', 'b2', *HOLDS['a6']}
TICKS = [4, 2, 3, 4, 3, 3, 7, 3, 2, 2, 2, 3, 7, 3, 3, 6, 4, 2, 6, 8, 9]
LUNGES = [0, 2, 5, 9, 12, 12, 12, 14, 18, 21, 22, 22, 22, 22, 22, 22, 24, 29, 35, 36, 36]
assert len(IDS) == len(TICKS) == len(LUNGES) == 21 and sum(TICKS) == 86


def build_master():
    """Return the one right-facing RGBA tool and source-space measurements.

    Only the leather under t1's glove is restored. The exposed, ribbed leather
    is reflected in alternating strips, following key_A_cut's handle profile.
    Blade, cyan lamp, hub, receiver and end cap retain their t1 source pixels.
    """
    combo_dir = HERE
    src = Image.open(combo_dir / 'picks/combo_t.png').convert('RGBA')
    assert src.size == (2172, 724), 'Tool extraction annotations require original t row'
    a = np.array(src)
    rgb = a[..., :3].astype(int)
    chroma = ((np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1] > 60)
              & (rgb[..., 0] > 100) & (rgb[..., 2] > 100))
    a[chroma] = 0
    # Remove only magenta fringe contamination, leaving cyan and painted colors.
    spill = np.maximum(np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1], 0)
    for channel in (0, 2):
        a[..., channel] = np.maximum(a[..., channel].astype(int) - spill, 0)
    cut = Image.fromarray(a)

    # Complete head, wheel and receiver, ending just before the obscuring hand.
    tool = Image.new('RGBA', src.size)
    tool.paste(cut.crop((16, 244, 162, 320)), (16, 244))
    # The exposed leather at the right of the hand supplies its own outline,
    # highlights and ribbing. Alternating reflection gives matching boundaries.
    leather = cut.crop((210, 284, 220, 304))
    for index, x in enumerate(range(162, 218, leather.width)):
        strip = leather.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if index % 2 else leather
        strip = strip.crop((0, 0, min(strip.width, 218-x), strip.height))
        tool.alpha_composite(strip, (x, 284))
    # The thumb covers a wider leather section. Use key_A's unobscured leather
    # there, rectified along its 19-degree handle, retaining t1's outer edges.
    key = Image.open(combo_dir.parent.parent / 'design/identity/key_A_cut.png').convert('RGBA')
    c, s = math.cos(math.radians(19)), math.sin(math.radians(19))
    patch = key.transform((20, 31), Image.Transform.AFFINE,
                          (c, -s, 420-c*10+s*18, s, c, 792-s*10-c*18),
                          resample=Image.Resampling.BICUBIC).resize((14, 18), Image.Resampling.LANCZOS)
    pa = np.array(patch)
    pa[:, 0, 3] = 80
    pa[:, -1, 3] = 80
    pa[:, 1, 3] = 170
    pa[:, -2, 3] = 170
    tool.alpha_composite(Image.fromarray(pa), (166, 285))
    # Preserve the original cap, while excluding the bare forearm on its right.
    cap_mask = Image.new('L', src.size)
    ImageDraw.Draw(cap_mask).polygon(
        [(218, 285), (225, 284), (230, 286), (232, 291),
         (232, 301), (230, 306), (222, 306), (218, 303)], fill=255)
    ca = np.array(cut)
    ca[..., 3] = np.minimum(ca[..., 3], np.asarray(cap_mask))
    tool.alpha_composite(Image.fromarray(ca))
    bbox = tool.getbbox()
    tool = tool.crop(bbox).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    # Source grip lies at the middle of the complete leather, not the glove.
    grip_source = (190.0, 294.0)
    grip = [bbox[2] - grip_source[0], grip_source[1] - bbox[1]]
    metadata = {
        'source': 'picks/combo_t.png', 'source_frame': 1,
        'source_crop_xyxy': list(bbox), 'size_px': list(tool.size),
        'grip': grip, 'length_px': tool.width,
        'handle_x_px': [bbox[2] - 218, bbox[2] - 162],
        'hub_center_px': [bbox[2] - 145.0, 292.0 - bbox[1]],
        'hub_diameter_px': 28.0,
        'blade_thickness_px': 19.0,
        'repair': 'Only handle x162:218,y284:304; mirrored t1 leather x210:220,y284:304; rectified key_A leather centered (420,792) patches x166:180,y285:303',
    }
    assert tool.getbbox() == (0, 0, tool.width, tool.height)
    # Unrepaired blade/hub pixels are exactly those in the input artwork.
    mirrored = tool.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    assert np.array_equal(np.asarray(mirrored.crop((0, 0, 162-bbox[0], tool.height))),
                          np.asarray(cut.crop((bbox[0], bbox[1], 162, bbox[3]))))
    return tool, metadata



def split_body(row, replacement=False, hold=False):
    """Same key and connected-component grouping as normalize_combo.split_row.

    Its path is fixed to the armed rows, so reuse the component helpers here.
    """
    path = HERE / (f'hold/raw/combo_{row}hold_body_c1.png' if hold
                   else f'{row}fix/raw/combo_{row}fix_body_c{2 if row == "c" else 1}.png' if replacement
                   else f'body/raw/combo_{row}_body_c1.png')
    src = Image.open(path).convert('RGBA')
    assert src.size == ((2146, 733) if replacement else (2172, 724)), 'Review annotations for new artwork'
    a = np.array(src)
    rgb = a[..., :3].astype(int)
    key = (np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1] > 60) & (rgb[..., 0] > 100) & (rgb[..., 2] > 100)
    cyan = (rgb[..., 1] > rgb[..., 0] + 35) & (rgb[..., 2] > rgb[..., 0] + 35) & (rgb[..., 1] > 140)
    a[key] = 0
    assert np.all(a[..., 3][cyan] == 255), 'Cyan light lost'
    cut = Image.fromarray(a)
    components = norm.connected_components(cut)
    large = sorted((c for c in components if c['area'] > 1000), key=lambda c: c['center_x'])
    assert len(large) == (4 if hold else 3 if replacement else 4 if row == 't' else 6)
    groups = [[c] for c in large]
    for c in components:
        if c['area'] > 1000:
            continue
        x0, y0, x1, y1 = c['bbox']
        distances = [math.hypot(max(b['bbox'][0]-x1, x0-b['bbox'][2], 0),
                                max(b['bbox'][1]-y1, y0-b['bbox'][3], 0)) for b in large]
        groups[int(np.argmin(distances))].append(c)
    assert sum(c['area'] for g in groups for c in g) == np.count_nonzero(a[..., 3])
    return {(HOLDS[f'{row}6'][i-2] if hold else f'{row}{i}'):
                        (norm.component_group_image(cut, groups[i-1], padding=0),
                         [min(c['bbox'][j] for c in groups[i-1]) for j in (0, 1)],
                         src.width / 2048) for i in ([2] if hold or replacement else norm.ROWS[row])}


def calibrate(bodies, records, idle_head_roi=(108, 14, 128, 33)):
    density = norm.K * json.loads((norm.SOURCE / 'scale_final_v3.json').read_text())['stow']
    manifest = json.loads((ROOT / 'game/assets/characters/elias/manifest.json').read_text(encoding='utf-8'))
    clip = manifest['clips']['idle_armed']
    w, h = clip['frame_size']
    idle_path = ROOT / 'game/assets/characters/elias' / clip['sheet']
    idle = Image.open(idle_path).convert('RGBA').crop((0, 0, w, h))
    key = Image.open(norm.DESIGN / 'identity/key_A_cut.png').convert('RGBA')
    tpl = Image.fromarray(norm.gray(key)[103:282, 400:640].astype(np.float32))
    templates = [(angle, tpl.rotate(angle, Image.Resampling.BICUBIC, fillcolor=.83))
                 for angle in (-24, -12, 0, 12, 24)]
    ref = norm.head_match(idle.resize((w*8, h*8), Image.Resampling.NEAREST),
                          [v*8 for v in idle_head_roi], templates, 8/norm.K)
    target = ref['scale'] / 8 * density
    results = {}
    annotations = {r['id']: r for r in records}
    for fid, (body, origin, ratio) in bodies.items():
        roi = (annotations[fid]['head_roi'] if 'head_roi' in annotations[fid]
               else norm.landmarks_local(fid, origin, ratio)[0])
        if fid == 'a2':
            continue
        before = norm.head_match(body, roi, templates, (roi[3]-roi[1])/190)
        factor = target / before['scale']
        for attempt in range(3):
            scaled = norm.resize_uniform(body, factor)
            after = norm.head_match(scaled, [v*factor for v in roi], templates, target)
            error = (after['scale']/target - 1) * 100
            if abs(error) <= 2 or attempt == 2:
                break
            factor *= target / after['scale']
        results[fid] = dict(factor=factor, head_before=before, head_after=after, head_error_pct=error)
        assert abs(error) <= 2, (fid, error)
        print(f'{fid}: body factor {factor:.6f}; head template error {error:+.2f}%', flush=True)
    if 'a2' in bodies:
        results['a2'] = dict(factor=(results['a1']['factor']+results['a3']['factor'])/2,
                             method='mean(a1.factor, a3.factor); head occluded, not measured')
    return density, idle, results, idle_path


def affine(image, matrix, grip, destination, size):
    inverse = np.linalg.inv(matrix)
    shift = np.asarray(grip) - inverse @ np.asarray(destination)
    coefficients = (inverse[0, 0], inverse[0, 1], shift[0],
                    inverse[1, 0], inverse[1, 1], shift[1])
    return image.transform(size, Image.Transform.AFFINE, coefficients, Image.Resampling.BICUBIC)


def tool_transform(record, scale):
    angle = math.radians(record['angle'])
    rotation = np.array([[math.cos(angle), -math.sin(angle)], [math.sin(angle), math.cos(angle)]])
    return rotation, rotation @ np.diag([scale*record['length_scale'], scale*record['width_scale']])


def render_tool(master, master_grip, record, scale, grip, size, density):
    rotation, matrix = tool_transform(record, scale)
    output = Image.new('RGBA', size)
    if record['width_scale'] < 1:
        # Sample gray/rust from the master blade's upper/lower metal rims.
        source = np.array(master)
        gray = np.median(source[8:14, 112:158, :3], axis=(0, 1))
        rust = np.median(source[56:65, 180:200, :3], axis=(0, 1))
        side = source.copy()
        blend = np.clip((np.arange(master.width)-166)/14, 0, 1)[:, None]
        metal = gray*(1-blend) + rust*blend
        side[:, 71:, :3] = metal[71:]  # Metal starts beyond the leather handle.
        rgb = source[..., :3].astype(int)
        cyan = (rgb[..., 1] > rgb[..., 0]+35) & (rgb[..., 2] > rgb[..., 0]+35) & (rgb[..., 1] > 140)
        # Fade 15% per art-pixel layer, not per high-resolution raster step.
        steps = math.ceil(5*density)
        normal = rotation[:, 1] * (1 if rotation[1, 1] >= 0 else -1)
        for step in range(steps, 0, -1):
            shaded = side.copy()
            shaded[..., :3] = (side[..., :3]*.85**(step/density)).astype(np.uint8)
            shaded[cyan, :3] = source[cyan, :3]
            layer = affine(Image.fromarray(shaded), matrix, master_grip,
                           np.asarray(grip)+normal*step, size)
            if step == steps:
                # One output-pixel outline, only underneath the bottom face.
                outline = Image.new('RGBA', size, tuple((gray*.2).astype(int))+(255,))
                outline.putalpha(layer.getchannel('A').filter(ImageFilter.MaxFilter(3)))
                output.alpha_composite(outline)
            output.alpha_composite(layer)
        assert steps/density >= 5
    output.alpha_composite(affine(master, matrix, master_grip, grip, size))
    if record['id'] not in PERSPECTIVE:
        ys, xs = np.nonzero(np.asarray(output)[..., 3] > 127)
        along_axis = xs*rotation[0, 0] + ys*rotation[1, 0]
        raster_length = (float(np.ptp(along_axis))+1)/density
        assert abs(raster_length-46) <= .5, (record['id'], raster_length)
        record['raster_length_art_px'] = raster_length
    return output, matrix


def front_foot(image):
    """Front boot's toe and sole, measured on the actual scaled alpha raster."""
    alpha = np.asarray(image)[..., 3] > 127
    y, x = np.nonzero(alpha[round(image.height*.85):, image.width//2:])
    assert len(x), 'Front foot must be visible'
    return np.array([int(x.max()) + image.width//2,
                     int(y.max()) + round(image.height*.85)])


def compose(body, origin, ratio, record, factor, master, metadata, density, size, x_offset=None,
            planted_foot=None, head_adjustment=None):
    scaled = norm.resize_uniform(body, factor)
    if planted_foot is not None:
        offset = (np.asarray(planted_foot) - front_foot(scaled)).tolist()
        assert np.array_equal(front_foot(scaled) + offset, planted_foot)
    else:
        hip = norm.LANDMARKS[record['id']][1][2:]
        root = (np.asarray(record['body_hip'])*factor if 'body_hip' in record
                else [(hip[j]*ratio-origin[j])*factor for j in (0, 1)])
        offset = [round(90*density-root[0]), round(158*density-scaled.height)]
        if x_offset is not None:
            offset[0] = x_offset
        if record['id'] == 'c2':
            # The new crop has one transparent row after resampling; anchor the sole.
            sole = int(np.nonzero(np.asarray(scaled)[..., 3] > 127)[0].max())
            offset[1] = round(158*density)-1-sole
    body_layer = Image.new('RGBA', size)
    body_layer.alpha_composite(scaled, tuple(offset))
    dy = head_adjustment['dy_px'] if head_adjustment else 0
    if head_adjustment:
        body_layer = hp.warp_body(body_layer, head_adjustment)
    grip = np.asarray(record['grip'])*factor + offset
    grip[1] += dy
    scale = 46*density/metadata['length_px']
    tool, matrix = render_tool(master, metadata['grip'], record, scale, grip, size, density)
    if record['id'] == 'c2':
        assert np.array_equal(record['grip'], np.mean(record['hand_centers'], axis=0))
        # Both overlapping fists must land on the leather, not the hub or blade.
        for center in record['hand_centers']:
            tool_point = (np.asarray(metadata['grip'])
                          + np.linalg.solve(matrix, (np.asarray(center)-record['grip'])*factor))
            assert metadata['handle_x_px'][0] <= tool_point[0] <= metadata['handle_x_px'][1]
            assert 38 <= tool_point[1] <= 58, tool_point
    if record['layer'] == 'behind':
        output = Image.alpha_composite(tool, body_layer)
    else:
        output = Image.alpha_composite(body_layer, tool)
    if record['layer'] == 'front' or record['id'] == 'b2':
        mask = Image.new('L', body.size)
        draw = ImageDraw.Draw(mask)
        for polygon in record['hand_polygons']:
            draw.polygon([tuple(p) for p in polygon], fill=255)
        hand = np.array(body)
        hand[..., 3] = np.minimum(hand[..., 3], np.asarray(mask))
        hands = norm.resize_uniform(Image.fromarray(hand), factor)
        hand_offset = (offset[0], offset[1]+dy)
        output.alpha_composite(hands, hand_offset)
        # Verify visible, opaque hand pixels really survived on the top layer.
        hand_layer = Image.new('RGBA', size)
        hand_layer.alpha_composite(hands, hand_offset)
        ha, oa = np.asarray(hand_layer), np.asarray(output)
        opaque = ha[..., 3] == 255
        assert np.array_equal(ha[opaque], oa[opaque]), record['id']
    bbox = output.getbbox()
    assert bbox and 0 < bbox[0] < bbox[2] < size[0] and 0 < bbox[1] < bbox[3] < size[1], (record['id'], bbox)
    return output, matrix, grip.tolist(), offset


def font(size):
    path = Path('C:/Windows/Fonts/msyh.ttc')
    return ImageFont.truetype(str(path), size) if path.exists() else ImageFont.load_default()


def previews(outputs, records, idle, density, previous_ids):
    zoom = 2
    cell = (400, 350)
    rows = [ORIGINAL_IDS[:6], ['a6', *HOLDS['a6'], 'b2'], ORIGINAL_IDS[6:11],
            ['b6', *HOLDS['b6'], 't2'], ORIGINAL_IDS[11:14], ORIGINAL_IDS[14:]]
    sheet = Image.new('RGB', (7*cell[0], len(rows)*cell[1]+48), BG)
    draw = ImageDraw.Draw(sheet)
    draw.text((12, 10), 'Fixed Arc Cutter | 21 frames / 86 ticks | 46 art px | 2x preview', font=font(18), fill='white')
    by_id = {r['id']: r for r in records}
    for row_index, row in enumerate(rows):
        y = row_index*cell[1]+48
        box = idle.getbbox()
        ref = idle.crop(box).resize(((box[2]-box[0])*zoom, (box[3]-box[1])*zoom), Image.Resampling.NEAREST)
        sheet.paste(ref, ((cell[0]-ref.width)//2, y+316-ref.height), ref)
        draw.text((12, y+6), 'idle_armed', font=font(16), fill='white')
        for column, record in enumerate((by_id[fid] for fid in row), 1):
            fid = record['id']
            mini = norm.resize_uniform(outputs[fid], zoom/density)
            sheet.paste(mini, (column*cell[0], y), mini)
            label = f"{fid}  {TICKS[IDS.index(fid)]} ticks  {record['layer']}" + ('  P' if fid in PERSPECTIVE else '')
            draw.text((column*cell[0]+10, y+6), label, font=font(16), fill='white')
            if record.get('limitation'):
                draw.text((column*cell[0]+10, y+28), record['limitation'], font=font(12), fill='#ffcf86')
    sheet.save(HERE / 'composed-sheet.png')
    normal, slow8 = [], []
    durations = []
    elapsed = previous_ms = 0
    for record, ticks, lunge in zip(records, TICKS, LUNGES):
        fid = record['id']
        frame = Image.new('RGB', (480, 350), BG)
        mini = norm.resize_uniform(outputs[fid], zoom/density)
        frame.paste(mini, (round(lunge*zoom), 0), mini)
        normal.append(frame)
        labelled8 = frame.copy()
        ImageDraw.Draw(labelled8).text((12, 10), f'{fid} | {ticks} ticks | slow x8', font=font(18), fill='white')
        slow8.append(labelled8)
        elapsed += ticks
        next_ms = round(elapsed/60*100)*10  # GIF has 10-ms time units.
        durations.append(next_ms-previous_ms)
        previous_ms = next_ms
    for name, frames, delays in [('combo_fixed.gif', normal, durations),
                                 ('combo_fixed_slow8.gif', slow8, [d*8 for d in durations])]:
        # Keep the original palette across corrections and reruns.
        with Image.open(HERE/name) as old:
            palette = old.copy()
            assert old.n_frames in (len(previous_ids), len(IDS))
        values = palette.getpalette()
        values[765:768] = [38, 42, 50]
        palette.putpalette(values)
        encoded = []
        for i, frame in enumerate(frames):
            quantized = frame.quantize(palette=palette, dither=Image.Dither.NONE)
            indices = np.array(quantized)
            indices[np.all(np.asarray(frame) == (38, 42, 50), axis=2)] = 255
            quantized = Image.fromarray(indices)
            quantized.putpalette(values)
            encoded.append(quantized)
        encoded[0].save(HERE/name, save_all=True, append_images=encoded[1:],
                        duration=delays, loop=0, disposal=2, optimize=False)
        reread = Image.open(HERE/name)
        assert reread.n_frames == len(IDS)
        for i, delay in enumerate(delays):
            reread.seek(i)
            assert reread.info['duration'] == delay
            assert reread.convert('RGB').getpixel((0, 349)) == (38, 42, 50)
            assert np.array_equal(np.asarray(reread.convert('RGB')),
                                  np.asarray(encoded[i].convert('RGB'))), (name, records[i]['id'])
        baseline = json.loads((HERE/'cfix/c2-fix-baseline.json').read_text(encoding='utf-8'))
        assert delays == baseline['gif_durations_ms'][name]
        for i, fid in enumerate(IDS):
            if fid != 'c2':
                reread.seek(i)
                assert hashlib.sha256(reread.convert('RGB').tobytes()).hexdigest() == baseline['gif_rgb_sha256'][name][fid], (name, fid)
    assert elapsed == 86 and sum(durations) == round(86/60*100)*10
    return durations


def check_tools(master, metadata, records, density, save_preview=True):
    scale = 46*density/metadata['length_px']
    size, anchor = (560, 320), (110, 160)
    canonical = None
    metrics = {}
    for record in records:
        rotation, matrix = tool_transform(record, scale)
        restored = np.linalg.inv(np.diag([record['length_scale'], record['width_scale']])) @ rotation.T @ matrix
        assert np.allclose(restored, np.eye(2)*scale, atol=1e-12)
        # Round away numerical cos/sin noise before identical raster sampling.
        tool = affine(master, np.round(restored, 12), metadata['grip'], anchor, size)
        if canonical is None:
            canonical = tool
        assert np.array_equal(np.asarray(tool), np.asarray(canonical)), record['id']
        if record['id'] not in PERSPECTIVE:
            assert record['length_scale'] == record['width_scale'] == 1.0
            singular = np.linalg.svd(matrix, compute_uv=False)
            assert np.allclose(singular, [scale, scale], atol=1e-12)
            length = metadata['length_px']*np.linalg.norm(matrix[:, 0])/density
            hub = metadata['hub_diameter_px']*singular/density
            blade = metadata['blade_thickness_px']*np.linalg.norm(matrix[:, 1])/density
            assert abs(length-46) <= .5
            assert np.allclose(hub, metadata['hub_diameter_px']*scale/density)
            assert math.isclose(blade, metadata['blade_thickness_px']*scale/density, abs_tol=1e-10)
            metrics[record['id']] = dict(length_art_px=length, hub_art_px=hub.tolist(), blade_art_px=blade)
    if not save_preview:
        return metrics
    result = Image.new('RGB', (1120, 640), BG)
    tool = canonical.resize((1120, 640), Image.Resampling.LANCZOS)
    result.paste(tool, (0, 0), tool)
    draw = ImageDraw.Draw(result)
    draw.text((20, 16), '19 tools aligned at grip; undo rotation + perspective', font=font(21), fill='white')
    draw.text((20, 50), f'19/19 identical pixels; {len(metrics)} rigid frames = 46.000 art px', font=font(20), fill='#87e0bd')
    draw.line((210, 320, 230, 320), fill='#ffcf86', width=2)
    draw.line((220, 310, 220, 330), fill='#ffcf86', width=2)
    draw.text((20, 594), ' '.join(IDS), font=font(18), fill='white')
    result.save(HERE/'tool-check.png')
    return metrics


def main():
    hp.self_check()
    track_path = HERE/'tool_track.json'
    track = json.loads(track_path.read_text(encoding='utf-8'))
    correction_baseline = json.loads((HERE/'cfix/c2-fix-baseline.json').read_text(encoding='utf-8'))
    previous_ids = [r['id'] for r in track['timing']['frames']]
    removed_ids = {'h1b', 'h1c', 'h2b', 'h2c'}
    records = track['frames'] = [r for r in track['frames'] if r['id'] not in removed_ids]
    assert [r['id'] for r in records] == IDS
    for reference, deltas in [('a6', (6,)), ('b6', (-8,))]:
        for source_frame, (fid, delta) in enumerate(zip(HOLDS[reference], deltas), 2):
            record = records[IDS.index(fid)]
            assert record['settle_from'] == reference and record['source_frame'] == source_frame
            assert record['angle_delta'] == delta
            assert record['body_source'] == f'hold/raw/combo_{reference[0]}hold_body_c1.png'
    for record in records:
        fid = record['id']
        assert record['layer'] == ('behind' if fid in BEHIND else 'front')
        assert len(record['grip']) == 2 and all(math.isfinite(v) for v in record['grip'])
        assert math.isfinite(record['angle'])
        assert 0 < record['length_scale'] <= 1 and 0 < record['width_scale'] <= 1
        if fid not in PERSPECTIVE:
            assert record['length_scale'] == record['width_scale'] == 1
    source_paths = [HERE/'body/raw'/f'combo_{r}_body_c1.png' for r in norm.ROWS]
    source_paths.append(HERE/'bfix/raw/combo_bfix_body_c1.png')
    source_paths.append(HERE/'cfix/raw/combo_cfix_body_c2.png')
    source_paths += [HERE/'hold/raw'/f'combo_{r}hold_body_c1.png' for r in ('a', 'b')]
    source_paths += [HERE/'picks'/f'combo_{r}.png' for r in norm.ROWS]
    source_paths += [norm.DESIGN/'identity/key_A_cut.png', norm.SOURCE/'scale_final_v3.json',
                     ROOT/'game/assets/characters/elias/manifest.json']
    hashes = {p: hashlib.sha256(p.read_bytes()).hexdigest() for p in source_paths}
    bodies = {fid: frame for row in norm.ROWS for fid, frame in split_body(row).items()}
    bodies.update(split_body('b', replacement=True))
    bodies.update(split_body('c', replacement=True))
    for row in ('a', 'b'):
        bodies.update(split_body(row, hold=True))
    density, idle, calibration, idle_path = calibrate(bodies, records)
    hashes[idle_path] = hashlib.sha256(idle_path.read_bytes()).hexdigest()
    master, metadata = build_master()
    with Image.open(HERE/'tool_master.png') as previous_master:
        assert np.array_equal(np.asarray(master), np.asarray(previous_master.convert('RGBA')))
    assert master.mode == 'RGBA' and master.getextrema()[3] == (0, 255)
    track['master'] = metadata | dict(path='tool_master.png', size_px=list(master.size),
                                    shared_scale=46*density/metadata['length_px'], target_length_art_px=46)
    track['source_px_per_art_px'] = density
    size = tuple(math.ceil(v*density) for v in (200, 175))
    track['output_size_px'] = list(size)
    outputs = {}
    annotations = {r['id']: r for r in records}
    c2 = annotations['c2']
    assert c2['body_source'] == 'cfix/raw/combo_cfix_body_c2.png' and c2['source_frame'] == 2
    assert math.isclose(c2['angle'], (annotations['t4']['angle']+annotations['c3']['angle'])/2)
    b2, b3 = annotations['b2'], annotations['b3']
    alignment = b2['rear_foot_alignment']
    # Match the rear toe's horizontal world position, including GIF lunges.
    reference_x = (b3['body_offset_px'][0]
                   + alignment['b3_toe'][0]*calibration['b3']['factor']
                   + (LUNGES[IDS.index('b3')]-LUNGES[IDS.index('b2')])*density)
    b2_x = round(reference_x - alignment['b2_toe'][0]*calibration['b2']['factor'])
    alignment['world_x_error_px'] = b2_x + alignment['b2_toe'][0]*calibration['b2']['factor'] - reference_x
    assert abs(alignment['world_x_error_px']) <= .5
    unchanged = 0
    original_hashes = track['original_composed_rgba_sha256']
    # Extend the existing 19-frame baseline to both retained settle frames.
    for fid in IDS:
        if fid not in original_hashes:
            with Image.open(HERE/'composed'/f'{fid}.png') as previous:
                original_hashes[fid] = hashlib.sha256(previous.convert('RGBA').tobytes()).hexdigest()
    assert set(original_hashes) == set(IDS)
    for record in records:
        fid = record['id']
        body, origin, ratio = bodies[fid]
        assert record['body_crop_origin'] == origin, 'Body changed: re-annotate grip and hand masks'
        planted_foot = None
        if fid not in ORIGINAL_IDS:
            reference = record['settle_from']
            base = annotations[reference]
            base_factor = calibration[reference]['factor']
            planted_foot = (front_foot(norm.resize_uniform(bodies[reference][0], base_factor))
                            + base['body_offset_px'])
            assert LUNGES[IDS.index(fid)] == LUNGES[IDS.index(reference)]
            assert math.isclose(record['angle'], base['angle'] + record['angle_delta'])
            if record['layer'] == 'behind':
                # Carry a6's hidden grip estimate with the same visible belt landmark.
                follow = record['grip_follow']
                delta = (np.asarray(base['grip']) - follow['reference_anchor']) * base_factor
                record['grip'] = (np.asarray(follow['body_anchor']) + delta/calibration[fid]['factor']).tolist()
        output, matrix, grip, offset = compose(body, origin, ratio, record, calibration[fid]['factor'],
                                              master, metadata, density, size,
                                              x_offset=b2_x if fid == 'b2' else None,
                                              planted_foot=planted_foot)
        output_path = HERE/'composed'/f'{fid}.png'
        if fid != 'c2':
            assert hashlib.sha256(output.tobytes()).hexdigest() == original_hashes[fid], fid
            unchanged += 1
        if fid not in ORIGINAL_IDS:
            record['front_foot_output_px'] = planted_foot.tolist()
            record['front_foot_error_px'] = (front_foot(norm.resize_uniform(body, calibration[fid]['factor']))
                                              + offset - planted_foot).tolist()
            assert record['front_foot_error_px'] == [0, 0]
        outputs[fid] = output
        record['body_calibration'] = calibration[fid]
        record['output_grip_px'] = grip
        record['body_offset_px'] = offset
        record['tool_matrix'] = matrix.tolist()
    assert unchanged == 20
    # Regenerate the immutable baseline on every run; corrections never stack.
    baseline = outputs.copy()
    config = json.loads((HERE/'head_path.json').read_text(encoding='utf-8'))
    assert config['max_dy_art_px'] == 5, 'Task limit is fixed at 5 art px'
    assert [r['id'] for r in config['frames']] == IDS
    head_templates = hp.templates(norm)
    head_rows = []
    for record, frame in zip(records, config['frames']):
        fid = record['id']
        before = hp.measure(baseline[fid], record, density, norm, head_templates)
        change = hp.adjustment(frame, before, density)
        body, origin, ratio = bodies[fid]
        planted_foot = record.get('front_foot_output_px') if fid not in ORIGINAL_IDS else None
        output, matrix, grip, offset = compose(
            body, origin, ratio, record, calibration[fid]['factor'], master, metadata, density, size,
            x_offset=b2_x if fid == 'b2' else None, planted_foot=planted_foot,
            head_adjustment=change)
        assert np.array_equal(matrix, record['tool_matrix']), 'Weapon scaling changed'
        assert offset == record['body_offset_px'], 'Body horizontal/ground anchor changed'
        original_grip = np.asarray(record['output_grip_px'])
        assert np.allclose(np.asarray(grip)-original_grip, [0, change['dy_px']])
        if fid == 'c2':
            assert frame['target_center_y_art_px'] == 61.0
            assert not change['clipped'] and abs(change['applied_dy_art_px']) <= 5
            for image in (baseline[fid], output):
                sole = int(np.nonzero(np.asarray(image)[..., 3] > 127)[0].max())
                assert sole == round(158*density)-1, sole
            output.save(HERE/'composed'/f'{fid}.png')
        else:
            # Compare the FINAL head-corrected pixels with the pre-fix snapshot.
            assert hashlib.sha256(output.tobytes()).hexdigest() == correction_baseline['composed_rgba_sha256'][fid], fid
        with Image.open(HERE/'composed'/f'{fid}.png') as reread:
            assert np.array_equal(np.asarray(output), np.asarray(reread))
            after = hp.measure(reread, record, density, norm, head_templates, change['dy_px'])
        assert abs(after['center_y_art_px']-before['center_y_art_px']-change['applied_dy_art_px']) < 1e-8, fid
        if fid == 'c2':
            assert abs(after['center_y_art_px']-frame['target_center_y_art_px']) <= .5/density
        outputs[fid] = output
        record['output_grip_px'] = grip
        record['head_adjustment'] = change
        head_rows.append(dict(id=fid, before=before, after=after, **change))
        print(f"{fid}: head dy {change['applied_dy_art_px']:+.3f} art px; legs x{change['leg_scale_y']:.3f}", flush=True)
    for base, holds in HOLDS.items():
        sequence = [base, *holds]
        assert len({outputs[fid].tobytes() for fid in sequence}) == 2, 'Settle must keep moving'
    track['checks'] = dict(nonperspective_dimensions=check_tools(master, metadata, records, density, save_preview=False),
                           canonical_overlay_identical=len(IDS), head_match_limit_percent=2,
                           verified_baseline_frames=unchanged, fixed_boot_frames=len(IDS), planted_settle_frames=2,
                           a2_body_scale_interpolated=True, a2_head_y_template_measured=True,
                           minimum_sidewall_art_px=5,
                           all_required_two_hand_grips_satisfied=False,
                           unmet_two_hand_grips={'c3': 'Source has no second fist to extract',
                                                'c5': 'Source second hand is off the fixed handle'},
                           c2_fix=dict(unchanged_final_frames=20, unchanged_frames_per_gif=20,
                                       both_fists_on_handle=True, ground_art_px=158,
                                       target_head_center_y_art_px=61.0),
                           visual_cautions=['c2: source fists overlap within one glove silhouette',
                                            't4: open secondary hand does not follow handle axis'])
    track['gif_durations_ms'] = previews(outputs, records, idle, density, previous_ids)
    head_report = hp.report(head_rows, TICKS, baseline, outputs, density)
    track['checks']['head_path'] = {k: head_report[k] for k in ('before', 'after', 'clipped_frames')}
    track['timing'] = dict(fps=60, total_ticks=sum(TICKS),
                          frames=[dict(id=fid, ticks=ticks, lunge=lunge)
                                  for fid, ticks, lunge in zip(IDS, TICKS, LUNGES)])
    for path, expected in hashes.items():
        assert hashlib.sha256(path.read_bytes()).hexdigest() == expected, path
    track['source_sha256'] = {p.relative_to(ROOT).as_posix(): digest for p, digest in hashes.items()}
    for fid in removed_ids:
        (HERE/'composed'/f'{fid}.png').unlink(missing_ok=True)
    assert {p.stem for p in (HERE/'composed').glob('*.png')} == set(IDS)
    track_path.write_text(json.dumps(track, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    print(f'Done: {len(IDS)} frames / {sum(TICKS)} ticks; {unchanged} baseline frames verified; '
          f'2 planted front feet; master {master.size}; 46 art px', flush=True)


if __name__ == '__main__':
    main()
