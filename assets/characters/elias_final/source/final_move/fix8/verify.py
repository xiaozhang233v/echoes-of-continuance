"""Read-only fix8 pixel/timing audit; unresolved design constraints exit 1."""
import ast
import hashlib
import importlib.util
import json
import sys
from pathlib import Path
from types import SimpleNamespace

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
ROOT = HERE.parents[4]
sys.path.insert(0, str(HERE))
import numpy as np
from PIL import Image
import make_move_previews as preview
import tone_correct as tone
import vfx_airflow

ORDER = ['j1'] + [f'L{i}' for i in range(1, 6)] + [f'D{i}' for i in range(1, 6)] + ['j6']


def read(name, folder=OUT):
    return json.loads((folder / name).read_text(encoding='utf-8'))


def rgba(path):
    return Image.open(path).convert('RGBA')


def label(mask, structure):
    """Independent 8-neighbor dilation, unlike the builder's queue traversal."""
    assert np.array_equal(structure, np.ones((3, 3)))
    labels = np.zeros(mask.shape, dtype=int)
    count = 0
    while (mask & (labels == 0)).any():
        group = np.zeros_like(mask)
        group[tuple(np.argwhere(mask & (labels == 0))[0])] = True
        while True:
            p = np.pad(group, 1)
            grown = np.logical_or.reduce([p[y:y+mask.shape[0], x:x+mask.shape[1]]
                                          for y in range(3) for x in range(3)]) & mask
            if np.array_equal(grown, group):
                break
            group = grown
        count += 1
        labels[group] = count
    return labels, count


def reference_nape():
    source = ROOT / '.scratch/jump-ref/nape_reference.py'
    node = next(n for n in ast.parse(source.read_text(encoding='utf-8')).body
                if isinstance(n, ast.FunctionDef) and n.name == 'nape')
    scope = {'np': np, 't': tone,
             'ni': SimpleNamespace(label=label, sum=lambda mask, labels, ids:
                                   np.array([mask[labels == i].sum() for i in ids]))}
    exec(compile(ast.Module(body=[node], type_ignores=[]), str(source), 'exec'), scope)
    return scope['nape']


def check_weapons(track):
    master = rgba(HERE / 'back_tool_pixel.png')
    m = np.asarray(master)
    mask = m[..., 3] > 0
    cut = np.zeros_like(mask)
    cut[np.nonzero(mask.any(1))[0][-2:]] = True
    cut &= mask
    h, w = mask.shape
    old = read('back_track.json', HERE / 'fix7')['back_tool_positions']
    nape = reference_nape()
    records = {r['id']: r for r in track['frames']}
    assert set(records) == set(ORDER)
    assert track['fixed_offset_px'] == [-21, -8]
    failures, offsets = [], []
    for fid in ORDER:
        body = np.array(rgba(HERE / 'fix7/frames' / (fid + '.png')))
        ox, oy = old[fid]
        sub = body[oy:oy+h, ox:ox+w]
        sub[np.all(sub == m, axis=2) & mask] = 0
        centroid = np.array(nape(Image.fromarray(body))[:2])
        base = np.rint(centroid + [-21, -8]).astype(int)
        r = records[fid]
        assert np.allclose(r['hair_centroid_px'], centroid, rtol=0, atol=1e-12), fid
        assert r['initial_top_left'] == base.tolist(), fid
        assert r['body_pixel_sha256'] == hashlib.sha256(body.tobytes()).hexdigest(), fid
        at = np.array(r['pixel_tool']['top_left'])
        assert r['pixel_tool']['scale'] == 1 and r['pixel_tool']['angle_degrees'] == 0
        radius, minimum = (6, 60) if fid == 'j1' else (8 if fid == 'D2' else 3, 70)
        assert np.max(np.abs(at - base)) <= radius, fid

        def measure(pos):
            x, y = pos
            b = body[y:y+h, x:x+w, 3] > 0
            return int((mask & ~b).sum()), int((cut & ~b).sum())

        def attached(pos):
            if fid != 'D2':
                return True
            x, y = pos
            b = body[..., 3] > 0
            covered = b[y:y+h, x:x+w]
            overlap = mask & covered
            if overlap.sum() < 6 or overlap[h//2:].sum() < 6:
                return False
            weapon = np.zeros_like(b)
            weapon[y:y+h, x:x+w] = mask
            return all(label(a, np.ones((3, 3)))[1] == 1
                       for a in (mask, mask & ~covered, weapon | b))

        bv, bc = measure(base)
        candidates = []
        for dy in range(-radius, radius + 1):
            for dx in range(-radius, radius + 1):
                v, c = measure(base + [dx, dy])
                if v >= minimum and c == 0 and attached(base + [dx, dy]):
                    candidates.append((dx*dx + dy*dy, abs(dx) + abs(dy), dx, dy))
        visible, exposed = measure(at)
        if bv >= minimum and bc == 0 and attached(base):
            assert np.array_equal(at, base), (fid, 'Passing fixed position moved')
        elif candidates:
            assert tuple(at-base) == min(candidates)[2:], (fid, 'Not nearest valid position', at.tolist(), min(candidates))
            assert visible >= minimum and exposed == 0
        else:
            assert np.array_equal(at, base), (fid, 'Unresolved pose moved')
            print(f'{fid}: NO VALID PLACEMENT in {(2*radius+1)**2} allowed candidates')
        assert visible >= minimum, (fid, visible)
        assert r['visibility']['visible_pixels'] == visible
        assert r['visibility']['exposed_cut_end_pixels'] == exposed
        if fid == 'D2':
            assert attached(at), 'D2 attachment failed'
            x, y = at
            lower = int((mask & (body[y:y+h, x:x+w, 3] > 0))[h//2:].sum())
            assert r['visibility']['lower_half_overlap_pixels'] == lower
            assert r['allowed_adjustment_px'] == radius
            assert r['valid_candidates_within_bounds'] == len(candidates)
            assert r['local_adjustment_px'] == (at-base).tolist()
            assert all(r['tests'].values()) and r['acceptance'] == 'PASSED'
            print(f'D2 attachment: lower overlap={lower}; all components connected; {len(candidates)}/289 valid candidates')
        if exposed:
            failures.append({'id': fid, 'check': 'cut_end_hidden', 'actual': exposed, 'expected': 0,
                             'allowed_candidates': (2*radius+1)**2, 'valid_candidates': len(candidates)})
        weapon = Image.new('RGBA', (200, 175))
        weapon.alpha_composite(master, tuple(int(v) for v in at))
        assert np.count_nonzero(np.asarray(weapon)[..., 3]) == mask.sum()
        expected = Image.alpha_composite(weapon, Image.fromarray(body))
        assert np.array_equal(np.asarray(rgba(OUT / 'frames' / (fid + '.png'))), np.asarray(expected)), fid
        if fid not in ('j1', 'D2'):
            offsets.append(at - centroid)
        print(f'{fid}: at={at.tolist()} adjustment={(at-base).tolist()} visible={visible} exposed_cut={exposed}; exact body/master pixels')
    spread = np.ptp(offsets, axis=0)
    assert np.all(spread <= 3), ('Centroid-relative position spread', spread)
    assert failures == track['mandatory_failures'], ('Unreported failures', failures)
    assert np.allclose(track['regular_relative_offset_spread_px'], spread, rtol=0, atol=1e-12)
    assert track['relative_offset_spread_excluded_frames'] == ['j1', 'D2']
    print('Centroid-relative spread excluding authorized j1/D2 exceptions:', spread.tolist())
    return failures


def check_pose_sheet(track, drawings):
    sheet = rgba(OUT / 'pose-sheet.png')
    meta = track['pose_sheet']
    assert meta['scale'] == 3 and meta['columns'] == 6 and meta['rows'] == 2
    assert list(sheet.size) == meta['canvas_size_px']
    cell_w, cell_h = meta['cell_size_px']
    extent = meta['source_extent_relative_to_rounded_centroid']
    width, height = extent[2]-extent[0], extent[3]-extent[1]
    records = {r['id']: r for r in track['frames']}
    for i, row in enumerate(meta['frames']):
        fid = row['id']
        assert fid == ORDER[i]
        anchor = np.rint(records[fid]['hair_centroid_px']).astype(int)
        origin = (anchor + extent[:2]).tolist()
        assert row['crop_origin_px'] == origin
        assert np.max(np.abs(np.array(records[fid]['hair_centroid_px'])-anchor)) <= .5
        crop = drawings[fid].crop((origin[0], origin[1], origin[0]+width, origin[1]+height))
        expected = Image.new('RGB', crop.size, preview.BG)
        expected.paste(crop, (0, 0), crop)
        expected = expected.resize((width*3, height*3), Image.Resampling.NEAREST)
        x, y = (i%6)*cell_w, (i//6)*cell_h+28
        actual = sheet.crop((x, y, x+width*3, y+height*3)).convert('RGB')
        # The one-pixel cell border is presentation-only, outside padded artwork.
        assert np.array_equal(np.asarray(actual)[1:, 1:], np.asarray(expected)[1:, 1:]), fid
    print('Pose sheet: all 12 complete poses, centroid alignment, exact nearest-neighbor 3x')


def check_gifs(timing, drawings, airflow):
    for name, clip in timing['clips'].items():
        for file in clip['files']:
            factor = file['speed_divisor']
            ticks = clip['ticks']
            delays = [(round((i+1)*100/60)-round(i*100/60))*10*factor for i in range(len(ticks))]
            elapsed, index = 0, 0
            with Image.open(OUT / file['file']) as gif:
                assert gif.n_frames == file['stored_frames']
                for stored in range(gif.n_frames):
                    gif.seek(stored)
                    actual = np.asarray(gif.convert('RGB'))
                    stop = elapsed + gif.info['duration']
                    while elapsed < stop:
                        tick = ticks[index]
                        canvas = Image.new('RGBA', tuple(clip['canvas_art_size']))
                        effect = tick['vfx']
                        layers = [(drawings[tick['id']], [60 + round(tick['slide_x_px']),
                                                          172 - round(tick['render_height_px'])])]
                        if effect:
                            layers.insert(0, (airflow[effect['frame_index']], effect['render_top_left_px']))
                        for sprite, at in layers:
                            if sprite.getbbox():
                                x0, y0, x1, y1 = sprite.getbbox()
                                assert 0 <= at[0]+x0 <= at[0]+x1 <= canvas.width
                                assert 0 <= at[1]+y0 <= at[1]+y1 <= canvas.height
                            canvas.alpha_composite(sprite, tuple(at))
                        content = np.asarray(canvas.resize(tuple(clip['output_size_px']), Image.Resampling.NEAREST))
                        scene = np.empty(actual.shape, dtype=np.uint8)
                        scene[:] = preview.BG
                        scene[662:664, 44:actual.shape[1]-42] = preview.GROUND
                        mask = content[..., 3] > 0
                        scene[mask] = content[..., :3][mask]
                        assert np.array_equal(actual[80:], scene[80:]), (file['file'], tick['tick'], 'Decoded scene mismatch')
                        elapsed += delays[index]
                        index += 1
                    assert elapsed == stop, 'GIF duration splits a tick'
            assert index == len(ticks) == file['tick_count']
            assert elapsed == sum(delays) == file['duration_ms']
            print(f"{file['file']}: {index} ticks / {elapsed} ms; every decoded scene exact and unclipped")


def main():
    protected = read('session-protected-inputs.json')
    changed = [name for name, digest in protected.items()
               if hashlib.sha256((ROOT / name).read_bytes()).hexdigest() != digest]
    assert not changed, changed
    print(f'Protected inputs unchanged: {len(protected)} files, including game/ and fix7/')
    track = read('back_track.json')
    failures = check_weapons(track)
    timing, prior = read('timing.json'), read('timing.json', HERE / 'fix7')
    assert (OUT / 'pose-origin.json').read_bytes() == (HERE / 'fix7/pose-origin.json').read_bytes()
    for key in ('physics', 'clip_specifications', 'pose_origin', 'rendering'):
        assert timing[key] == prior[key], key
    for name, clip in timing['clips'].items():
        assert {k: v for k, v in clip.items() if k != 'files'} == {
            k: v for k, v in prior['clips'][name].items() if k != 'files'}, (name, 'Timeline changed')
    assert timing['vfx']['spawns'] == prior['vfx']['spawns']
    assert timing['weapon_acceptance_failures'] == failures
    assert set(timing['review_notes']) == {f['id'] for f in failures}
    spec = importlib.util.spec_from_file_location('previous_audit', HERE / 'fix7/verify.py')
    old_audit = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(old_audit)
    old_audit.OUT = OUT
    old_audit.read.__defaults__ = (OUT,)
    vfx, airflow = old_audit.check_airflow()
    for key, value in prior['vfx']['manifest'].items():
        if key != 'checks':
            assert vfx[key] == value, key
    assert timing['vfx']['manifest'] == vfx
    assert [im.tobytes() for im in airflow] == [im.tobytes() for im in vfx_airflow.render_frames()]
    vfx_airflow.self_check(airflow)
    print('Airflow: exact palette/size/pivot/timing, deterministic 7 frames, fixed world position')
    drawings = preview.load_drawings(read('manifest.json', preview.GAME))
    for fid in ORDER:
        drawings[fid] = rgba(OUT / 'frames' / (fid + '.png'))
        assert timing['pixel_sha256'][fid] == hashlib.sha256((OUT / 'frames' / (fid + '.png')).read_bytes()).hexdigest()
    check_pose_sheet(track, drawings)
    check_gifs(timing, drawings, airflow)
    assert (OUT / 'pose-sheet.png').is_file() and track['pose_sheet']['scale'] == 3
    assert any('a' <= c <= 'z' for c in (OUT / 'report.md').read_text(encoding='utf-8')), 'English report missing'
    print('Integrity/timing checks passed. Weapon design acceptance:', 'FAILED' if failures else 'PASS')
    for failure in failures:
        print(json.dumps(failure))
    return bool(failures)


if __name__ == '__main__':
    sys.exit(main())
