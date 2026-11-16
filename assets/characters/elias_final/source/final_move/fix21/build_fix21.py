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
    point = lambda p: '遮挡' if p['state']=='occluded' else '改色隐藏' if p['state']=='recolored' else '('+', '.join(f'{v:.2f}' for v in p['point'])+')'
    lines=['# fix21：旧跑姿护垫可见性修正','',
           '仅生成预览；采用任务方法1（护垫亮色改为同腿相邻裤子颜色）。未进入方法2，无小腿平移、重采样或新姿势。',
           '帧号采用文件名的0起始索引：run48_5即索引5。允许范围4–8、25–32；实际仅改5、27、28、29。',
           '第27帧一并隐藏：若只隐藏28/29，27→30可见端点相距16.415 px，除以3 tick仍为5.472；延长到27–29后，26→30的端点平均为3.945 px/tick。',
           f'共修改{result["total_changed_pixels"]}个原生美术像素的RGB，另外{result["unchanged_frames"]}帧文件字节完全不变。全部48帧alpha、轮廓、腿部接缝和脚的位置完全不变。','',
           '## 护垫量测与限制','',
           f'相邻可见护垫中心最大位移：**{before["max_visible_step"]:.6f} → {after["max_visible_step"]:.6f} px/tick**；大于5 px的相邻对由{len(before["failures"])}处降到0处，包含47→0循环接缝。',
           '位置以固定亮度Y>145、RGB极差<75、至少3像素的四连通亮斑质心为准；修前修后使用同一阈值和选点。改色选区采用Y>110以覆盖米色边缘，不改透明度。',
           '两条曲线是按画面连续性标记的护垫分支；腿交叠之后的解剖身份不能单凭亮斑确定。fix18第4/5帧左侧实际可见的小片护垫已计入，未沿用旧检查器把它们记为遮挡的标记。',
           '改色隐藏与自然遮挡分别标记为null，不虚构中间坐标。≤5 px是相邻可见亮斑的检查结果；跨隐藏区间只核对端点距离/间隔tick，不能证明不可见的真实膝盖每tick位移。未声称已验证运行手感。','',
           '| 分支 | 可见段起始帧 | 连续帧数（含循环） |','|---|---:|---:|']
    for run in after['visible_runs']:
        lines.append(f'| {run["branch"]} | {run["start"]} | {run["length"]} |')
    lines += ['', '每次可见至少3帧：通过。', '', '| 分支 | 隐藏区间两端 | 相隔tick | 端点距离/tick |','|---|---|---:|---:|']
    for row in after['hidden_gap_endpoints']:
        lines.append(f'| {row["branch"]} | {row["from_frame"]}→{row["to_frame"]} | {row["elapsed_ticks"]} | {row["distance_per_elapsed_tick"]:.6f} |')
    lines += ['', '## 48帧位置表（原生美术px）','', '| 帧 | FIX18 分支1 | NEW 分支1 | FIX18 分支2 | NEW 分支2 |','|---:|---|---|---|---|']
    for i in range(48):
        values=[point(data['rows'][i]['knees'][branch]) for branch in range(2) for data in (before,after)]
        lines.append(f'| {i} | '+' | '.join(values)+' |')
    lines += ['', '## 修改记录与保护核验','', '| 帧 | 分支 | 方法 | 平移 | 改色像素数 | 同腿取色坐标 |','|---:|---:|---|---|---:|---|']
    for edit in edits:
        lines.append(f'| {edit["frame"]} | {edit["pad_branch"]} | 可见性改色 | (0,0) | {edit["recolored_pixels"]} | {edit["donor_xy"]} |')
    lines += ['', '完整手工多边形、每个像素坐标、取色RGBA见edits.json；重叠选区按顺序计数，不重复计算。',
              '- 未改帧逐文件比较；已改帧逐RGBA比较，差异只能落在记录的护垫多边形内。',
              '- 所有alpha不变，因此没有增加空洞、改变轮廓或断腿；头、躯干、手臂、武器及支撑脚均与fix18相同。',
              f'- game/全部{result["protected_file_counts"]["game"]}个文件SHA-256及文件清单与本轮开始时相同。source/中fix21以外{result["protected_file_counts"]["source"]}个文件同样不变。',
              '- 当前分支和HEAD与开始时一致；没有提交、推送、切分支，也没有联网、使用AI生成图、使用computer-use或浏览器。','',
              '## 输出和复现','',
              '- run_compare.gif / run_compare_slow4.gif：两列NOW当前游戏实际条图、NEW本轮fix21；48帧循环重复两次（96 tick），每2 tick采一帧，30/40 ms交替，末帧额外停500 ms再循环。slow4所有时长×4。',
              '- run_ground.gif及额外的run_ground_slow4.gif：同样两列，地面按6.14 art px/tick向左滚动，渲染时整数取整，两个循环内不重置。',
              '- run-knees.png：索引2–9、24–33，FIX18/NEW对照，最近邻4倍；knee-track.png：FIX18/NEW的两只护垫x/y曲线。',
              '- frames/含48张原生分辨率PNG；review/含48张完整角色4倍逐帧对照。GIF已逐帧重解码核对RGB哈希、帧数与时长。',
              '- tracks.json保存完整位置、相邻距离、可见段及隐藏区间端点；timing.json保存未改变的run时序和地面偏移。',
              '- 视觉检查记录见visual-review.md（本轮实际打开后记录）。','',
              '在assets/characters/elias_final/source/运行：','```powershell',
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
