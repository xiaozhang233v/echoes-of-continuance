"""Offline kneepad visibility edit of fix18; all output stays beside this file.

Run from source/ with the repository sprite-gen Python, using -B. No art is
generated or resampled: method 1 edits only reviewed kneepad RGB pixels.
"""
import hashlib
import json
import math
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE, SOURCE = OUT.parent, OUT.parent.parent
ROOT = SOURCE.parents[3]
BASE = HERE / 'fix18'
sys.path[:0] = [str(HERE), str(HERE / 'fix19')]
import detail_compare as dc
import check_tracks as tracker  # Measurements only; no fix19/20 image input.

# Reuse the exact, round-trip checked GIF encoder without importing build jobs.
save_pair = dc.functions(HERE / 'fix16/build_fix16.py', {'save_pair'},
                        dict(np=np, Image=Image, OUT=OUT, hashlib=hashlib))['save_pair']
ALLOWED = set(range(4, 9)) | set(range(25, 33))
BG = (38, 42, 50)
TEXT = (215, 221, 228)
# Coordinates are fix18's native 228x135 art pixels, not enlarged preview pixels.
# Each donor is original pants RGB on the same leg. Alpha is never touched.
REGIONS = {
    5: [(0, [(127,88),(131,88),(134,91),(134,96),(131,101),(126,102),(124,98),(124,92)], (125,87))],
    27: [(0, [(120,91),(124,91),(126,94),(124,98),(121,102),(117,103),(115,99),(116,95)], (118,88))],
    28: [(0, [(122,87),(126,87),(126,93),(124,94),(122,92)], (122,90)),
         (1, [(120,90),(125,90),(126,94),(124,99),(121,103),(117,101),(116,96),(117,93)], (116,104))],
    29: [(0, [(127,80),(131,81),(132,85),(131,90),(128,94),(125,92),(123,88),(123,84)], (123,81)),
         (1, [(120,91),(124,92),(125,96),(124,101),(121,104),(118,103),(116,99),(117,95)], (115,106))],
}


def read(path):
    return json.loads(Path(path).read_text(encoding='utf-8'))


def write(name, data):
    (OUT / name).write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')


def load_frames(folder):
    return [Image.open(folder / f'run48_{i}.png').convert('RGBA') for i in range(48)]


def recolor(old, index):
    before = np.asarray(old)
    result = before.copy()
    records, allowed = [], np.zeros(before.shape[:2], dtype=bool)
    for branch, polygon, donor in REGIONS.get(index, []):
        stencil = Image.new('1', old.size)
        ImageDraw.Draw(stencil).polygon(polygon, fill=1)
        rgb = result[..., :3].astype(float)
        # >110 also removes the beige edge, which >145 alone leaves flashing.
        mask = (np.asarray(stencil) & (result[..., 3] > 0)
                & (rgb @ [.299, .587, .114] > 110))
        donor_rgb = before[donor[1], donor[0], :3]
        assert before[donor[1], donor[0], 3] == 255
        assert float(donor_rgb @ [.299, .587, .114]) < 110
        result[mask, :3] = donor_rgb
        allowed |= np.asarray(stencil)
        ys, xs = np.where(mask)
        records.append(dict(frame=index, drawing=f'run48_{index}', pad_branch=branch + 1,
                            method='visibility_recolor', coordinate_space='native_art_px',
                            polygon=polygon, translation=[0, 0], donor_xy=donor,
                            donor_rgba=before[donor[1], donor[0]].tolist(),
                            recolored_pixels=int(mask.sum()),
                            changed_xy=[[int(x), int(y)] for x, y in zip(xs, ys)]))
    diff = np.any(before != result, axis=2)
    assert not np.any(diff & ~allowed)
    assert np.array_equal(before[..., 3], result[..., 3]), 'Silhouette/hole changed'
    assert np.array_equal(before[:80], result[:80]), 'Upper body changed'
    assert np.array_equal(before[105:], result[105:]), 'Feet changed'
    return Image.fromarray(result), records, int(diff.sum())


def measure(frames, new=False):
    rows = []
    for i, im in enumerate(frames):
        seeds = list(tracker.KNEES[i])
        # The old checker overlooked these real, small rear-pad fragments.
        if i == 4:
            seeds[1] = (114, 104)
        if i == 5:
            seeds[1] = (116, 100)
        recolored = {r[0] for r in REGIONS.get(i, [])} if new else set()
        for branch in recolored:
            seeds[branch] = None
        pads, candidates = tracker.choose_knees(im, seeds, [1] if i in (26, 27) else [])
        for branch in recolored:
            pads[branch] = dict(point=None, state='recolored', reason='Reviewed pad highlight replaced with same-leg pants RGB')
        assert all(p['state'] != 'unknown' for p in pads), (i, pads)
        rows.append(dict(frame=i, knees=pads, knee_candidates=candidates))
    distances, gaps, runs = [], [], []
    for branch in range(2):
        visible = [i for i in range(48) if rows[i]['knees'][branch]['point'] is not None]
        for n, i in enumerate(visible):
            j = visible[(n + 1) % len(visible)]
            ticks = (j - i) % 48
            distance = math.dist(rows[i]['knees'][branch]['point'], rows[j]['knees'][branch]['point'])
            record = dict(branch=branch + 1, from_frame=i, to_frame=j, elapsed_ticks=ticks,
                          distance=distance, distance_per_elapsed_tick=distance / ticks)
            (distances if ticks == 1 else gaps).append(record)
        starts = [i for i in visible if (i - 1) % 48 not in visible]
        if not starts:
            runs.append(dict(branch=branch + 1, start=0, length=48))
        for start in starts:
            length = 1
            while (start + length) % 48 in visible:
                length += 1
            runs.append(dict(branch=branch + 1, start=start, length=length))
    return dict(rows=rows, adjacent_distances=distances, hidden_gap_endpoints=gaps, visible_runs=runs,
                max_visible_step=max(r['distance'] for r in distances),
                failures=[r for r in distances if r['distance'] > 5],
                shortest_appearance=min(r['length'] for r in runs),
                method='Fixed Y>145 and RGB spread<75; >=3-pixel four-connected component centroid selected with reviewed seeds.',
                identity='Two image-space pad branches; anatomical identity cannot be proven across leg overlap. Hidden points remain null.',
                gap_limit='Endpoint distance / elapsed ticks is a bound, not a measurement of hidden intermediate knees.')


def previews(old, new):
    manifest = read(ROOT / 'game/assets/characters/elias/manifest.json')
    clip = manifest['clips']['run']
    assert len(clip['frames']) == 48 and all(f['ticks'] == 1 for f in clip['frames'])
    assert all(f['dx'] == 6.14 for f in clip['frames'])
    strip = Image.open(ROOT / 'game/assets/characters/elias' / clip['sheet']).convert('RGBA')
    w, h = clip['frame_size']
    now = [strip.crop((i*w, 0, (i+1)*w, h)) for i in range(48)]
    renders, ground = [], []
    for tick in range(0, 96, 2):
        i = tick % 48
        for scrolling, frames in ((False, renders), (True, ground)):
            canvas = Image.new('RGB', (w*2, 174), BG)
            draw = ImageDraw.Draw(canvas)
            draw.fontmode = '1'
            for col, (label, art) in enumerate((('NOW', now[i]), ('NEW', new[i]))):
                x = col*w
                draw.text((x+10, 8), f'{label} | run48_{i} | tick {tick}', fill=TEXT)
                # Match the current manifest's ground pivot (114,133).
                ground_y = 24 + manifest['character_canvas']['pivot'][1]
                draw.line((x+8, ground_y, x+w-8, ground_y), fill=(69,80,91))
                if scrolling:
                    shift = round(tick * 6.14)
                    for mark in range(-40, w+40, 37):
                        xx = x+(mark-shift) % (w+37)-18
                        if x+8 <= xx < x+w-18:
                            draw.line((xx,ground_y+4,xx+10,ground_y+4), fill=(115,129,139))
                            draw.line((xx+6,ground_y+9,xx+6,ground_y+11), fill=(69,80,91))
                canvas.paste(art, (x,24), art)
            draw.line((w,0,w,173), fill=(69,80,91))
            frames.append(canvas.resize((w*4,348), Image.Resampling.NEAREST))
    files = save_pair('run_compare', renders)
    # The inherited encoder also provides a useful slow ground preview.
    files += save_pair('run_ground', ground)
    for record in files:
        record['sampled_ticks'] = list(range(0,96,2))
        record['drawing_indices'] = [t % 48 for t in range(0,96,2)]
    write('timing.json', dict(clip=clip, tick_count=96, tick_rate=60,
                             ground_art_px_per_tick=6.14,
                             ground_offsets_art_px=[t*6.14 for t in range(96)], files=files))
    (OUT/'review').mkdir(exist_ok=True)
    for i in range(48):
        canvas = Image.new('RGB', (800,496), BG)
        draw = ImageDraw.Draw(canvas)
        for col, (label, art) in enumerate((('FIX18',old[i]),('NEW',new[i]))):
            cut = art.crop((60,18,160,135)).resize((400,468),Image.Resampling.NEAREST)
            canvas.paste(cut,(col*400,28),cut)
            draw.text((col*400+10,8),f'{label} | run48_{i} | 4x',fill=TEXT)
        canvas.save(OUT/'review'/f'frame-{i:02}.png')
    indices = list(range(2,10)) + list(range(24,34))
    canvas = Image.new('RGB',(1152,6*256),BG)
    draw = ImageDraw.Draw(canvas)
    for n,i in enumerate(indices):
        x,y = (n%3)*384,(n//3)*256
        for col,(label,art) in enumerate((('FIX18',old[i]),('NEW',new[i]))):
            cut=art.crop((90,72,138,126)).resize((192,216),Image.Resampling.NEAREST)
            canvas.paste(cut,(x+col*192,y+32),cut)
            draw.text((x+col*192+6,y+10),f'{label} {i} | 4x',fill=TEXT)
    canvas.save(OUT/'run-knees.png')
    return files


def verify(old, new, tracks):
    changed, total = [], 0
    for i in range(48):
        expected, _, pixels = recolor(old[i], i)
        assert expected.tobytes() == new[i].tobytes(), (i, 'Output differs from logged edits')
        if pixels:
            assert i in ALLOWED
            changed.append(dict(frame=i, pixels=pixels))
        else:
            assert (BASE/'frames'/f'run48_{i}.png').read_bytes() == (OUT/'frames'/f'run48_{i}.png').read_bytes()
        total += pixels
    assert not tracks['failures'] and tracks['shortest_appearance'] >= 3
    assert all(r['distance_per_elapsed_tick'] <= 5 for r in tracks['hidden_gap_endpoints'])
    protected = {}
    for name, root, baseline in [('game',ROOT/'game','game-hashes-before.json'),
                                 ('source',SOURCE,'source-hashes-before.json')]:
        snapshot = read(OUT/baseline)
        current = {p.relative_to(ROOT if name=='game' else SOURCE).as_posix():
                   hashlib.sha256(p.read_bytes()).hexdigest()
                   for p in root.rglob('*') if p.is_file() and not p.is_relative_to(OUT)}
        assert current == snapshot, f'{name} content/inventory changed'
        protected[name] = len(current)
    git = {key:subprocess.check_output(['git',*args],cwd=ROOT,encoding='utf-8').strip()
           for key,args in [('branch',['branch','--show-current']),('head',['rev-parse','HEAD'])]}
    assert git == read(OUT/'initial-git.json')
    timing = read(OUT/'timing.json')
    for record in timing['files']:
        with Image.open(OUT/record['file']) as gif:
            assert gif.n_frames == 48 and gif.info['loop'] == 0
            factor = record['speed_divisor']
            for i in range(48):
                gif.seek(i)
                assert gif.info['duration'] == ((30 if i%2==0 else 40)+(500 if i==47 else 0))*factor
                assert hashlib.sha256(gif.convert('RGB').tobytes()).hexdigest() == record['decoded_rgb_sha256'][i]
    result=dict(visible_highlight_checks_passed=True, changed_frames=changed,total_changed_pixels=total,
                unchanged_frames=48-len(changed),outside_polygons_exact=True,alpha_exact=True,
                head_torso_arms_weapon_exact=True,feet_exact=True,protected_file_counts=protected,
                branch_and_head_unchanged=True,gif_roundtrip_exact=True,
                physical_hidden_knee_motion_verified=False,runtime_feel_verified=False)
    write('verification.json',result)
    return result


def report(before, after, result, edits):
    point = lambda p: 'Occluded' if p['state']=='occluded' else 'Hidden by recoloring' if p['state']=='recolored' else '('+', '.join(f'{v:.2f}' for v in p['point'])+')'
    lines=['# fix21: knee-pad visibility correction for the old run','',
           'Preview only, using task method 1: recolor bright pad pixels with adjacent trouser color from the same leg. Method 2 was unnecessary. No lower-leg translation, resampling or new poses.',
           'Frame numbers follow zero-based filenames: run48_5 is index 5. Allowed indices 4–8 and 25–32. Actual edits: 5, 27, 28, 29.',
           'Also hide frame 27: hiding only 28/29 leaves visible endpoints 27→30 separated by 16.415 px, still 5.472 per tick across 3 ticks. Hiding 27–29 reduces average endpoint displacement from 26→30 to 3.945 px/tick.',
           f'Changed RGB on {result["total_changed_pixels"]} native art pixels. The other {result["unchanged_frames"]} frame files are byte-identical. Alpha, contours, leg seams and foot positions match in all 48 frames.','',
           '## Pad measurements and limits','',
           f'Maximum adjacent visible pad-center displacement: **{before["max_visible_step"]:.6f} → {after["max_visible_step"]:.6f} px/tick**. Adjacent pairs above 5 px fell from {len(before["failures"])} to 0, including the 47→0 seam.',
           'Positions are centroids of four-connected bright spots of at least 3 pixels, Y>145 and RGB range<75. Both passes use the same thresholds and selected landmarks. Recolor selection uses Y>110 to include beige edges without changing alpha.',
           'The two curves label visually continuous pad branches. Bright spots alone cannot establish anatomical identity after legs overlap. Small but visible left-hand-side pads in fix18 frames 4/5 are included, correcting previous checker labels that marked them occluded.',
           'Hidden-by-recolor and naturally occluded spots each get a null with their distinct labels. Intermediate coordinates are unknown. ≤5 px applies to adjacent visible spots only. Across a hidden interval, check endpoint distance divided by tick count without inferring per-tick motion of hidden knees. Runtime feel remains unverified.','',
           '| Branch | First visible frame | Consecutive frames (including loop) |','|---|---:|---:|']
    for run in after['visible_runs']:
        lines.append(f'| {run["branch"]} | {run["start"]} | {run["length"]} |')
    lines += ['', 'Each visible run lasts at least 3 frames: passed.', '', '| Branch | Endpoints around hidden interval | Ticks apart | Endpoint distance/tick |','|---|---|---:|---:|']
    for row in after['hidden_gap_endpoints']:
        lines.append(f'| {row["branch"]} | {row["from_frame"]}→{row["to_frame"]} | {row["elapsed_ticks"]} | {row["distance_per_elapsed_tick"]:.6f} |')
    lines += ['', '## Position table for 48 frames (native art px)','', '| Frame | FIX18 branch 1 | NEW branch 1 | FIX18 branch 2 | NEW branch 2 |','|---:|---|---|---|---|']
    for i in range(48):
        values=[point(data['rows'][i]['knees'][branch]) for branch in range(2) for data in (before,after)]
        lines.append(f'| {i} | '+' | '.join(values)+' |')
    lines += ['', '## Edits and preservation checks','', '| Frame | Branch | Method | Translation | Recolored pixels | Same-leg donor coordinates |','|---:|---:|---|---|---:|---|']
    for edit in edits:
        lines.append(f'| {edit["frame"]} | {edit["pad_branch"]} | Visibility recoloring | (0,0) | {edit["recolored_pixels"]} | {edit["donor_xy"]} |')
    lines += ['', 'edits.json records all manual polygons, individual pixel coordinates and donor RGBA. Overlapping selections are counted in order without double-counting.',
              '- Compare unchanged frames file by file and edited frames by RGBA. Differences must lie inside the recorded pad polygons.',
              '- All alpha is unchanged, without new holes, contour changes or broken legs. Head, torso, arms, weapon and support foot match fix18.',
              f'- All {result["protected_file_counts"]["game"]} game/ files retain their starting inventory and SHA-256. All {result["protected_file_counts"]["source"]} source/ files outside fix21 are likewise unchanged.',
              '- Branch and HEAD match the start. No commits, pushes, branch switches, network, AI image generation, computer-use or browser.','',
              '## Outputs and reproduction','',
              '- run_compare.gif / run_compare_slow4.gif: NOW uses actual current game strips and NEW uses fix21. The 48-frame cycle repeats twice (96 ticks), sampling every 2 ticks with alternating 30/40 ms and an extra 500 ms on the final frame before looping. slow4 multiplies all durations by 4.',
              '- run_ground.gif and additional run_ground_slow4.gif: identical columns. Ground scrolls left at 6.14 art px/tick, rounded to integers during rendering, without resetting between loops.',
              '- run-knees.png: FIX18/NEW indices 2–9 and 24–33 at 4× nearest-neighbor. knee-track.png: FIX18/NEW x/y curves for both pads.',
              '- frames/ contains 48 native-resolution PNGs. review/ has 48 full-character comparisons at 4×. GIFs were decoded frame by frame to verify RGB hashes, counts and timing.',
              '- tracks.json stores positions, adjacent distances, visible runs and endpoints across hidden intervals. timing.json retains unchanged run timing and ground offsets.',
              '- See visual-review.md for the visual checks recorded after opening this pass.','',
              'Run from assets/characters/elias_final/source/:','```powershell',
              '& ../../../../output/tools/sprite-gen/.venv/Scripts/python.exe -B final_move/fix21/build_fix21.py',
              '& ../../../../output/tools/sprite-gen/.venv/Scripts/python.exe -B final_move/fix21/build_fix21.py --check','```','']
    (OUT/'report.md').write_text('\n'.join(lines),encoding='utf-8')


def main():
    old=load_frames(BASE/'frames')
    if '--check' in sys.argv:
        new=load_frames(OUT/'frames')
        result=verify(old,new,measure(new,True))
        print(json.dumps(result,ensure_ascii=True))
        return
    (OUT/'frames').mkdir(exist_ok=True)
    edits,new=[],[]
    for i,im in enumerate(old):
        revised,records,count=recolor(im,i)
        path=OUT/'frames'/f'run48_{i}.png'
        if count:
            revised.save(path)
        else:
            shutil.copy2(BASE/'frames'/path.name,path)
        new.append(revised)
        edits.extend(records)
    write('edits.json',dict(base='fix18',frame_numbering='zero-based filename index',
                           coordinate_space='native 228x135 art pixels',edits=edits))
    before,after=measure(old),measure(new,True)
    write('tracks.json',dict(FIX18=before,NEW=after))
    tracker.plot(before,after,OUT/'knee-track.png')
    with Image.open(OUT/'knee-track.png') as im:
        graph=im.convert('RGB')
    d=ImageDraw.Draw(graph)
    d.rectangle((0,0,1199,29),fill='#f5f5f5')
    d.text((25,10),'PAD CENTROIDS | dashed FIX18 / solid NEW | gaps = occluded or recolored',fill='black')
    graph.save(OUT/'knee-track.png')
    previews(old,new)
    result=verify(old,new,after)
    report(before,after,result,edits)
    print(json.dumps(result,ensure_ascii=True))


if __name__=='__main__':
    main()
