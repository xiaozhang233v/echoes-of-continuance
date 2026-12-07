"""Offline deflect preview. Run with sprite-gen's venv Python -B.

Only deflect/ outputs are written. --measure prints uncorrected head positions
and saves a baseline review sheet for editing deflect/head_path.json.
"""
import hashlib
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
import compose_combo as cc

HERE = Path(__file__).resolve().parent
OUT = HERE / 'deflect'
norm, hp = cc.norm, cc.hp
IDS = [f'd{i}' for i in range(1, 6)]


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def split_bodies(path):
    source = Image.open(path).convert('RGBA')
    assert source.size == (2172, 724), 'Re-annotate new source artwork'
    pixels = np.array(source)
    rgb = pixels[..., :3].astype(int)
    key = ((np.minimum(rgb[..., 0], rgb[..., 2])-rgb[..., 1] > 60)
           & (rgb[..., 0] > 100) & (rgb[..., 2] > 100))
    pixels[key] = 0
    cut = Image.fromarray(pixels)
    components = norm.connected_components(cut)
    large = sorted((c for c in components if c['area'] > 1000), key=lambda c: c['center_x'])
    assert len(large) == 5
    groups = [[c] for c in large]
    for component in components:
        if component['area'] > 1000:
            continue
        x0, y0, x1, y1 = component['bbox']
        distances = [math.hypot(max(c['bbox'][0]-x1, x0-c['bbox'][2], 0),
                                max(c['bbox'][1]-y1, y0-c['bbox'][3], 0)) for c in large]
        groups[int(np.argmin(distances))].append(component)
    assert sum(c['area'] for group in groups for c in group) == np.count_nonzero(pixels[..., 3])
    return {fid: (norm.component_group_image(cut, group, padding=0),
                  [min(c['bbox'][j] for c in group) for j in (0, 1)], source.width/2048)
            for fid, group in zip(IDS, groups)}


def rear_contact(scaled):
    """Rear boot's bottom toe; the raised front boot never sets the ground."""
    alpha = np.asarray(scaled)[..., 3] > 127
    alpha[:, round(scaled.width*.47):] = False
    y, _ = np.nonzero(alpha)
    sole = int(y.max())
    _, x = np.nonzero(alpha[sole-3:sole+1])
    return np.array([int(x.max()), sole])


def sheet(outputs, records, idle, density, name):
    zoom, cell = 3, (600, 565)
    result = Image.new('RGB', (6*cell[0], cell[1]+60), cc.BG)
    draw = ImageDraw.Draw(result)
    draw.text((20, 12), 'Deflect | 5 frames / 16 ticks | shared 46 art px tool | 3x',
              font=cc.font(24), fill='white')
    # Same art-pixel scale and ground line as the composed frames.
    box = idle.getbbox()
    reference = idle.resize((idle.width*zoom, idle.height*zoom), Image.Resampling.NEAREST)
    result.paste(reference, (0, 60+round((158-box[3])*zoom)), reference)
    draw.text((15, 70), 'idle_armed', font=cc.font(22), fill='white')
    for column, record in enumerate(records, 1):
        frame = norm.resize_uniform(outputs[record['id']], zoom/density)
        result.paste(frame, (column*cell[0], 60), frame)
        draw.text((column*cell[0]+15, 70),
                  f"{record['id']} | {record['ticks']} ticks | {record['angle']:+g} deg",
                  font=cc.font(22), fill='white')
    result.save(OUT/name)


def gifs(outputs, ticks, density):
    normal, slow = [], []
    elapsed = previous_ms = 0
    delays = []
    for fid, duration in zip(IDS, ticks):
        image = Image.new('RGB', (600, 525), cc.BG)
        mini = norm.resize_uniform(outputs[fid], 3/density)
        image.paste(mini, (0, 0), mini)
        normal.append(image)
        labelled = image.copy()
        ImageDraw.Draw(labelled).text((12, 12), f'{fid} | {duration} ticks | slow x8',
                                      font=cc.font(22), fill='white')
        slow.append(labelled)
        elapsed += duration
        next_ms = round(elapsed/60*100)*10
        delays.append(next_ms-previous_ms)
        previous_ms = next_ms
    # One palette for all five frames prevents color flicker.
    atlas = Image.new('RGB', (600*5, 525))
    for i, image in enumerate(slow):
        atlas.paste(image, (600*i, 0))
    palette = atlas.quantize(colors=255, method=Image.Quantize.MEDIANCUT)
    values = palette.getpalette()
    values[765:768] = [38, 42, 50]
    palette.putpalette(values)
    for name, frames, durations in [('deflect.gif', normal, delays),
                                    ('deflect_slow8.gif', slow, [d*8 for d in delays])]:
        encoded = []
        for frame in frames:
            quantized = frame.quantize(palette=palette, dither=Image.Dither.NONE)
            indices = np.array(quantized)
            indices[np.all(np.asarray(frame) == (38, 42, 50), axis=2)] = 255
            quantized = Image.fromarray(indices)
            quantized.putpalette(values)
            encoded.append(quantized)
        encoded[0].save(OUT/name, save_all=True, append_images=encoded[1:],
                        duration=durations, loop=0, disposal=2, optimize=False)
        with Image.open(OUT/name) as saved:
            assert saved.n_frames == 5 and saved.info['loop'] == 0
            for i, duration in enumerate(durations):
                saved.seek(i)
                assert saved.info['duration'] == duration
                assert np.array_equal(np.asarray(saved.convert('RGB')), np.asarray(encoded[i].convert('RGB')))
    return delays


def grip_review(outputs, records):
    result = Image.new('RGB', (400*5, 430), cc.BG)
    for i, record in enumerate(records):
        x, y = record['output_grip_px']
        crop = outputs[record['id']].crop((round(x)-100, round(y)-100, round(x)+100, round(y)+100))
        crop = crop.resize((400, 400), Image.Resampling.NEAREST)
        result.paste(crop, (i*400, 30), crop)
        ImageDraw.Draw(result).text((i*400+12, 3), record['id'], font=cc.font(20), fill='white')
    result.save(OUT/'grip-check.png')


def write_report(report):
    config = json.loads((OUT/'tool_track.json').read_text(encoding='utf-8'))
    density = report['source_px_per_art_px']
    markers = {}
    for annotation, record in zip(config['frames'], report['frames']):
        if 'pelvis_marker' in annotation:
            local_x = annotation['pelvis_marker'][0]*2172/2048-record['body_crop_origin'][0]
            markers[record['id']] = (local_x*record['body_calibration']['factor']+record['body_offset_px'][0])/density
    report['pelvis_measurement'] = dict(method='Approximate source landmark at pelvis center; visual annotation uncertainty about 1-2 art px.',
                                      world_x_art_px=markers, delta_d1_to_d5_art_px=markers['d5']-markers['d1'])
    assert -14 < markers['d5']-markers['d1'] < -9
    (OUT/'compose-report.json').write_text(json.dumps(report, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    lines = ['# High-resolution deflect composite preview', '',
             '- Source: `raw/deflect_body_c2.png`, connected components d1–d5 from left to right. Reuse the same `../tool_master.png`.',
             '- 5 frames, 16 ticks: 2 / 3 / 3 / 4 / 4. No attack or idle frames inserted. The overview starts with idle_armed.',
             '- Weapon length 46 art px, width and height scales both 1.0, all on the front layer. Original fist pixels cover the grip. Clockwise angles: 0 / -120 / -150 / 32 / 24.',
             '- The rear foot stays fixed across all five frames. Head correction changes only upper-body height and vertical leg length. Boot pixels stay fixed.',
             f"- Root motion moves back 11 art px in total. Manual hip landmarks on the source poses show about {-report['pelvis_measurement']['delta_d1_to_d5_art_px']:.2f} px of retreat (about 1–2 px annotation error). The root path and foot-lock compensation are recorded separately to avoid applying displacement twice to the preview.",
             f"- The front foot moves back {-report['front_foot_step_d2_to_d3_art_px']:.2f} art px from d2 to d3.",
             '- Verified uniform master transforms across 5 frames, original fist pixels on top, fixed boots, PNG readback, five decoded GIF frames with correct durations and pixels, and unchanged hashes for the 21 combo frames and related outputs.',
             '- The overview and grip close-ups showed consistent weapon size and grip, with no obvious backward-bending joints.', '',
             '## Unmet criteria', '',
             f"The d5 head center started at y={report['head_path'][-1]['before']['center_y_art_px']:.3f}, versus idle y={report['idle_head_center_y_art_px']:.3f}, requiring a rise of 9.536 art px. The |dy|≤5 limit allowed a rise of only {-report['head_path'][-1]['applied_dy_art_px']:.3f} px (29 high-resolution pixels), leaving it {report['idle_head_residual_art_px']:.3f} px below idle. The correction kept the limit and the original head-to-body proportions.", '',
             '| Frame | Head center y (art px) | Correction dy |', '|---|---:|---:|']
    lines += [f"| {row['id']} | {row['after']['center_y_art_px']:.3f} | {row['applied_dy_art_px']:+.3f} |" for row in report['head_path']]
    lines += ['', 'The head path reverses only twice for recoil, absorption and recovery, with no extra oscillation.',
              f"GIF resolution is 10 ms. Normal durations: {report['gif_durations_ms']} ms. At 8× slow motion: {report['slow8_durations_ms']} ms. Exact ticks are stored in the data.", '',
              'Reproduce offline from the repository root:', '',
              '`& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_combo/compose_deflect.py`', '']
    (OUT/'compose-report.md').write_text('\n'.join(lines), encoding='utf-8')


def main():
    hp.self_check()
    config = json.loads((OUT/'tool_track.json').read_text(encoding='utf-8'))
    head_config = json.loads((OUT/'head_path.json').read_text(encoding='utf-8'))
    combo = json.loads((HERE/'tool_track.json').read_text(encoding='utf-8'))
    protected = list((HERE/'composed').glob('*.png'))
    assert len(protected) == 21
    protected += [HERE/name for name in ('tool_master.png', 'tool_track.json', 'head_path.json',
                                        'combo_fixed.gif', 'combo_fixed_slow8.gif', 'composed-sheet.png')]
    protected += [OUT/config['body_source']]
    baseline = {path: digest(path) for path in protected}
    bodies = split_bodies(OUT/config['body_source'])
    records = []
    for source in config['frames']:
        record = dict(source)
        _, origin, ratio = bodies[record['id']]
        record['body_crop_origin'] = origin
        record['grip'] = (np.asarray(source['grip'])*ratio-origin).tolist()
        record['head_roi'] = [v*ratio-origin[i % 2] for i, v in enumerate(source['head_roi'])]
        record['hand_polygons'] = [(np.asarray(polygon)*ratio-origin).tolist()
                                   for polygon in source['hand_polygons']]
        records.append(record)
    assert [r['id'] for r in records] == IDS == [r['id'] for r in head_config['frames']]
    assert config['ticks'] == [2, 3, 3, 4, 4] and head_config['max_dy_art_px'] == 5
    assert config['root_retreat_art_px'][-1] - config['root_retreat_art_px'][0] == -11
    assert all(r['layer'] == 'front' and r['length_scale'] == r['width_scale'] == 1 for r in records)
    density, idle, calibration, idle_path = cc.calibrate(bodies, records, config['idle_head_roi'])
    baseline[idle_path] = digest(idle_path)
    head_templates = hp.templates(norm)
    idle_big = idle.resize((idle.width*8, idle.height*8), Image.Resampling.NEAREST)
    idle_head = norm.head_match(idle_big, [v*8 for v in config['idle_head_roi']], head_templates, 8/norm.K)
    x, y, w, h = idle_head['box']
    assert np.count_nonzero(np.asarray(idle_big.crop((x, y, x+w, y+h)))[..., 3])/(w*h) > .5
    idle_head_y = (y+h/2)/8 + hp.GROUND-idle.getbbox()[3]
    assert math.isclose(idle_head['scale']/8*density, .57483895513793)
    master = Image.open(HERE/'tool_master.png').convert('RGBA')
    metadata = combo['master']
    size = tuple(combo['output_size_px'])
    outputs, original, rows = {}, {}, []
    print(f'idle head center y={idle_head_y:.6f} art px', flush=True)
    for record, head, ticks, retreat in zip(records, head_config['frames'], config['ticks'], config['root_retreat_art_px']):
        fid = record['id']
        body, origin, ratio = bodies[fid]
        factor = calibration[fid]['factor']
        scaled = norm.resize_uniform(body, factor)
        rear = rear_contact(scaled)
        # Actor root displacement is applied once. The local pose compensates
        # the planted boot, while the front leg steps back in the source pose.
        local_x = config['rear_toe_world_x_art_px']*density-rear[0]-retreat*density
        offset = [round(local_x+retreat*density), round(hp.GROUND*density)-1-int(rear[1])]
        front_anchor = cc.front_foot(scaled)+offset
        record.update(ticks=ticks, root_x_art_px=retreat, body_local_offset_x_px=local_x,
                      body_calibration=calibration[fid], body_offset_px=offset)
        args = (body, origin, ratio, record, factor, master, metadata, density, size)
        before, matrix, grip, actual_offset = cc.compose(*args, planted_foot=front_anchor)
        assert actual_offset == offset
        measured = hp.measure(before, record, density, norm, head_templates)
        print(f"{fid}: uncorrected head y={measured['center_y_art_px']:.6f}; target={head['target_center_y_art_px']}", flush=True)
        boundaries = dict(hip_y_px=round((record['hip_y']*ratio-origin[1])*factor+offset[1]),
                          ankle_y_px=round((record['ankle_y']*ratio-origin[1])*factor+offset[1]))
        change = hp.adjustment(head | boundaries, measured, density)
        final, final_matrix, final_grip, final_offset = cc.compose(*args, planted_foot=front_anchor, head_adjustment=change)
        assert np.array_equal(matrix, final_matrix) and final_offset == offset
        assert np.allclose(np.asarray(final_grip)-grip, [0, change['dy_px']])
        # hp.warp_body checks unchanged boot pixels before the moving foreground
        # tool is composited; comparing whole final rows would include the tool.
        after = hp.measure(final, record, density, norm, head_templates, change['dy_px'])
        after['center_x_art_px'] = (after['box'][0]+after['box'][2]/2)/density
        assert abs(after['center_y_art_px']-measured['center_y_art_px']-change['applied_dy_art_px']) < 1e-8
        record.update(output_grip_px=final_grip, tool_matrix=final_matrix.tolist(),
                      front_foot_world_px=front_anchor.tolist(), rear_toe_world_px=(rear+offset).tolist(),
                      head_adjustment=change)
        # The exact grip sample must land on the leather, underneath opaque glove.
        assert body.getpixel(tuple(round(v) for v in record['grip']))[3] == 255
        assert metadata['handle_x_px'][0] <= metadata['grip'][0] <= metadata['handle_x_px'][1]
        outputs[fid], original[fid] = final, before
        rows.append(dict(id=fid, before=measured, after=after, **change))
    if '--measure' in sys.argv:
        sheet(original, records, idle, density, 'body-review.png')
        return
    ys = [row['after']['center_y_art_px'] for row in rows]
    assert ys[1] < ys[0] and ys[1] < ys[2] < ys[3] and ys[4] < ys[3]
    assert hp.statistics(ys)['reversals'] == 2
    assert head_config['frames'][-1]['target_center_y_art_px'] == idle_head_y
    assert all(abs(row['applied_dy_art_px']) <= 5 for row in rows)
    assert [row['id'] for row in rows if row['clipped']] == ['d5']
    assert len({tuple(record['rear_toe_world_px']) for record in records}) == 1
    assert records[2]['front_foot_world_px'][0] < records[0]['front_foot_world_px'][0]
    assert records[2]['front_foot_world_px'][0] < records[1]['front_foot_world_px'][0]
    metrics = cc.check_tools(master, metadata, records, density, save_preview=False)
    (OUT/'composed').mkdir(exist_ok=True)
    for fid, output in outputs.items():
        output.save(OUT/'composed'/f'{fid}.png')
        with Image.open(OUT/'composed'/f'{fid}.png') as saved:
            assert np.array_equal(np.asarray(saved), np.asarray(output))
    sheet(outputs, records, idle, density, 'deflect-sheet.png')
    grip_review(outputs, records)
    delays = gifs(outputs, config['ticks'], density)
    for path, expected in baseline.items():
        assert digest(path) == expected, path
    report = dict(source_px_per_art_px=density, output_size_px=list(size), master=metadata,
                  total_ticks=sum(config['ticks']), gif_durations_ms=delays,
                  slow8_durations_ms=[d*8 for d in delays], root_retreat_art_px=config['root_retreat_art_px'],
                  root_motion_note=config['root_motion_note'],
                  front_foot_step_d1_to_d3_art_px=(records[2]['front_foot_world_px'][0]-records[0]['front_foot_world_px'][0])/density,
                  front_foot_step_d2_to_d3_art_px=(records[2]['front_foot_world_px'][0]-records[1]['front_foot_world_px'][0])/density,
                  idle_head=idle_head, idle_head_center_y_art_px=idle_head_y,
                  idle_head_residual_art_px=ys[-1]-idle_head_y,
                  limitation='d5 cannot reach measured idle head height within the 5 art px correction limit; preserve the limit and report the residual.',
                  head_path=rows, head_statistics=hp.statistics(ys), tool_dimensions=metrics,
                  unchanged_combo_frames=21, fixed_boot_frames=5, frames=records,
                  protected_sha256={str(p.relative_to(norm.ROOT)): h for p, h in baseline.items()})
    write_report(report)
    print('Done: 5 frames / 16 ticks; 46 art px; fixed rear toe; 21 combo frames unchanged', flush=True)


if __name__ == '__main__':
    main()
