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
    lines = ['# 下落色调与下沉预览 — fix14', '',
             '**验收未通过。** 本轮严格保留既有算法及指定的 6 tick/端点，输出可复查预览；没有把数值失败改成通过。', '',
             '仅离线预览，未运行或接入游戏，未确认游戏手感。未联网、生成新原画、使用浏览器或 computer-use；未提交、推送或切换分支。所有新增文件均在 fix14/。', '',
             '## 改动与验收结果', '',
             '复用 fix13 模块、已保存采样图、tone_correct.correct、武器合成、GIF/逐 tick 拼图生成；不重采样、不改材质掩膜，不增补姿势。修色唯一参数变化是把 idle_reference 临时换为 fix8 的 L4/L5 同材质像素合并分布，finally 恢复。参考帧按 fix8 原 recover_body 去除相同 RGBA 的可见武器像素，再用原 materials 分类。', '',
             'F1/F2 原始帧只改变 RGB，alpha、轮廓、像素位置及武器 RGBA/位置均不变。其余 52 张帧及全部 VFX 按字节复制，fix13 全部输入受哈希保护。', '',
             '| 帧 | 修正前平均亮度 | 修正后平均亮度 | 前 <90 占比 | 后 <90 占比 |',
             '|---|---:|---:|---:|---:|']
    for fid in ('L3', 'L4', 'L5', 'F1', 'F2', 'j6'):
        folder = BASE if fid in ('F1', 'F2') else HERE / 'fix8'
        a = brightness(folder, fid); b = brightness(OUT, fid) if fid in ('F1', 'F2') else a
        lines.append(f"| {fid} | {a['mean']:.6f} | {b['mean']:.6f} | {a['below_90']:.6f} | {b['below_90']:.6f} |")
    lines += ['', '亮度统计采用不透明像素（含背武器），Y=0.299R+0.587G+0.114B。目标平均 85–92、<90 占比 0.61–0.67；两帧均未达标。已有映射中各材质亮度分布原本就接近 L4/L5，而材质像素占比不同；只换参照不会自动匹配整帧平均亮度。未另加统一压暗、改掩膜或改映射算法来凑指标。', '',
              '| 材质 | L4/L5 合并均值 | F1 前/后均值 | F2 前/后均值 | F1/F2 像素数 |', '|---|---:|---:|---:|---:|']
    old_mids = read(BASE / 'build-state.json')['mids']
    for key, name in (tone.NAMES | tone.HAIR).items():
        field = 'after' if key <= 5 else 'hair_after'
        a, b = [old_mids[fid]['tone'][field][name] for fid in ('F1', 'F2')]
        c, d = [timing['mids'][fid]['tone'][field][name] for fid in ('F1', 'F2')]
        lines.append(f"| {name} | {refs['target'][name]['mean']:.3f} | {a['mean']:.3f}/{c['mean']:.3f} | {b['mean']:.3f}/{d['mean']:.3f} | {c['n']}/{d['n']} |")
    lines += ['', '材质统计掩膜保持 fix13 原样；小样本或离散映射误差不单独判失败，完整映射与误差见 tone-reference.json：']
    for e in refs['exceptions']:
        proof = e['existing_mapping']
        detail = f"；原灰发枚举 {proof['mappings_checked']} 种，四项 ±4 可行解 {proof['feasible_mappings']} 个" if 'mappings_checked' in proof else '；原离散映射的残留误差，未更换算法'
        lines.append(f"- {e['id']} / {e['material']}，n={e['n']}，P10/中位数/P90/均值误差=" + '/'.join(f'{v:+.3f}' for v in e['errors'].values()) + detail + '。')
    lines += ['', '## 每 tick lift 与胯部偏移', '',
              '采用任务文字的字面端点：首个 F1 tick 保留原 lift，第 6 tick 到指定终点，即 lift(i)=20.964129856−9.216804461×(i−1)/5。F2 始终为 12 px，F1 共 6 tick，jump_fall 总 12 tick。单跳/二段跳使用同一表。', '',
              '连续胯部偏移=hip_art_y−lift−90.40323237942081（向下为正）。L3/D5 的起始偏移为 0。六帧内有五个间隔，每步 1.843360892 px，超过 1.5；即使把前一帧到 F1 第 1 tick 也计作插值间隔，9.216804461/6=1.536134077 仍超限。因此固定 6 tick、第 6 tick 到端点、≤1.5 三项不能同时满足。未擅自延长时间、改 F2 上限或放宽阈值。', '',
              '| 动作 | tick | 帧 | lift / px | 连续胯部偏移 / px | 连续逐 tick 变化 / px | 栅格相对物理偏移 / px |',
              '|---|---:|---|---:|---:|---:|---:|']
    origins = read(OUT / 'pose-origin.json')
    for name, label in (('NEW', '单跳'), ('double_jump', '二段跳')):
        for r in acceptance['pelvis'][name]['rows']:
            t = timing['jump'][name][r['tick']-1]
            raster = origins['frames'][r['id']]['hip_art_px'][1] - round(t['render_height_px']) + t['height_px'] - origins['reference_hip_art_y']
            lines.append(f"| {label} | {r['tick']} | {r['id']} | {r['lift_px']:.9f} | {r['hip_offset_px']:.9f} | {r['delta_px']:.9f} | {raster:.9f} |")
    lines += ['', '实际栅格相对物理位置的最大逐 tick 变化：' + '；'.join(
        f"{label} {acceptance['pelvis'][name]['max_raster_per_tick_px']:.9f} px"
        for name, label in (('NEW', '单跳'), ('double_jump', '二段跳'))) + '，也未达到 1.5 px。']
    lines += ['', '表中使用沿用的采样前 hip_art_px；采样注册有原有约 1 px 偏差。GIF 沿用 round(height+lift) 的栅格化；jump_fall.png 为 12 格、每格 1 tick 的透明条图，按既有导出规则上移 round(lift)，每格整数位移写入 timing.json。两种取整顺序可能相差 1 px，不把栅格图像宣称为亚像素平滑。', '',
              '## 落地下跳量', '', '| 动作 | tick | fix13 / art px | fix14 / art px |', '|---|---|---:|---:|']
    for name, label in (('NEW', '单跳'), ('double_jump', '二段跳')):
        row = timing['landing'][name]
        lines.append(f"| {label} | {row['fix14']['ticks']} | {row['fix13']['downward_step_px']} | {row['fix14']['downward_step_px']} |")
    lines += ['', '定义沿用 fix13：最后 F2 到首个 j6 的世界脚底变化，世界脚底=330−158−round(render_height)+局部脚底。数值包含物理下落；本轮 F2=12、落地时序不变，因此下跳量不变。', '', '## 逐帧审阅与仍不理想之处', '']
    visual = OUT / 'visual-review.md'
    lines += [visual.read_text(encoding='utf-8') if visual.exists() else '待逐帧打开审阅，暂不声称视觉检查完成。', '', '## 完整性与复现', '',
              f"game/ 全部 {timing['integrity']['game_files']} 个文件和全部 {timing['integrity']['protected_files']} 个受保护输入的文件集合及 SHA-256 均与本轮 baseline.json 一致。包括 fix13 全部输出。分支及 HEAD 与 initial-branch.txt / initial-head.txt 一致；保留仓库既有修改。", '',
              'NOW 读取当前 game/ sprites，逐帧与 fix13 NOW 核对相同；非 F1/F2 tick 的 GIF RGB 不变。slow4 每帧 RGB 相同、时长恰为正常版 4 倍。', '',
              '| 文件 | 帧数 | 时长 / ms |', '|---|---:|---:|']
    for f in timing['files']:
        lines.append(f"| {f['file']} | {f['tick_count']} | {f['duration_ms']} |")
    lines += ['', '```powershell', '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix14/build_fix14.py',
              '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix14/build_fix14.py --check', '```', '',
              '`--check` 先验证文件、图像和时序保持性，再执行 check_acceptance.py 中的严格数字阈值；当前因上述四项失败返回非零。acceptance-before.json 是改动前的失败记录，acceptance.json 是本轮结果。`--report` 仅刷新报告。不自动重置 baseline.json。', '']
    (OUT / 'report.md').write_text('\n'.join(lines), encoding='utf-8')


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
