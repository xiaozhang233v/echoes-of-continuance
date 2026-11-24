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
    lines = ['| 帧/条图 | 材质取样 | 像素数 | P10 | 中位数 | P90 |' + (' 索引:像素数 |' if distributions else ''),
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
    lines = ['# 新帧色调对齐 idle：量化与验证（2026-11-04）', '',
             '## 结论', '',
             f"15 个新帧、5 类材质的 P10 和中位数共 {validation['material_checks']} 项检查全部落在 idle0 ±4 的要求内；最大绝对偏差 {validation['maximum_p10_median_error']:.3f} 个 8 位亮度级。",
             '修正只作用于身体像素的现有调色板映射，之后按原位置贴回原武器。未改形状、alpha、黑描边、青色灯带或任何武器像素。', '',
             '## 口径与限制', '',
             '- 直接读取原生 120 art-px 帧；120 是站姿人物高度，不是画布高度。没有对条图再次缩放。',
             '- 亮度采用原管线的 Rec.601 编码值 Y = 0.299R + 0.587G + 0.114B，范围 0–255；P10/P50/P90 使用 numpy 默认线性分位数。',
             '- 校正目标固定为已提交 idle 第 0 帧；统计另外覆盖 idle 全 12 帧、run 全 48 帧、attack_1/2/3 的 8/7/8 帧，以及 deflect 全 5 帧。条图合计按像素合并，不按播放时长加权，重复绘图按条图实际帧位保留。',
             '- 五类是可复现的颜色/空间取样，不是逐像素语义分割。深色衣裤包含中性灰和低饱和灰褐色 #12；棕色组在发际以下、排除皮肤邻域和靴底取样；靴子取身体最下方 16 px 中的中性/棕色（抬高的另一只靴子不一定入样）；围巾浅布取上半身暖浅色，可能包含同色肩部布片；皮肤取桃色 #1 及两像素邻域内的暖色。详见 `tone_correct.materials` 和 `tone-mask-check.png`。',
             '- 所有新帧的掩膜从修前、无武器身体计算，并冻结用于修前/修后统计，避免颜色改变导致重分类。非取样区（如头发、浅色护膝）保持原像素。',
             '- idle 武器用已有 149 像素精确掩膜，并验证全部呼吸帧的平移像素一致；run 用最上方青色灯周围的保守矩形，可能一并排除邻近衣物；攻击/弹开用原武器变换和采样网格的任意 alpha 覆盖区，保守排除手部遮挡。因此攻击/弹开结果是剩余身体颜色样本，不将武器和遮挡区混入。',
             '- 已提交来源是 `game/assets/characters/elias/manifest.json` 指向的条图；`assets/.../godot/` 的攻击/弹开副本是旧版本，未拿来替代。28 个攻击/弹开帧位均核对了现有采样产物的尺寸、alpha 和全部不透明 RGBA。', '',
             '## 修正方法', '',
             '在 `compose_move.py` 的身体下采样及调色板量化后、武器贴入前调用 `tone_correct.apply_body`。每帧按相同材质规则，将修前 P10/P50/P90 单调分段映射到 idle0 的对应分位数，再选择原调色板里该色族最近的亮度。量化色阶导致分位点重合时，优先满足中位数、其次 P10（例如 rs2 的修前 P50=P90）；P90 如实记录，不作为 ±4 验收项。靴子的灰色和皮革色族分别保留。无手绘、无抖动、无滤波、无新颜色。',
             '修前源像素保存在 `tone-before/pixel/`；可重建的无武器身体保存在 `tone-before/body/`。报告和验证使用这份固定基线。', '',
             '## st1 修前/修后与 idle0', '']
    lines += table([('idle0 目标', data['target']), ('st1 修前', data['new_frames']['st1']['before']),
                    ('st1 修后', data['new_frames']['st1']['after'])], False)
    lines += ['', '## 攻击与弹开：只报告', '',
              '以下为完整条图中各材质样本合并后的中位数/P10相对 idle0 的差值。正数表示更亮；超过 4 表示该统计量有同类偏亮/偏暗问题。所有条图及其源文件保持原样。', '',
              '| 条图 | 深色衣裤 Δ中位数 / ΔP10 | 棕色 Δ中位数 / ΔP10 | 靴子 Δ中位数 / ΔP10 | 围巾浅布 Δ中位数 / ΔP10 | 皮肤 Δ中位数 / ΔP10 |',
              '|---|---:|---:|---:|---:|---:|']
    for clip in references.CLIPS:
        values = data['reference_clips'][clip]
        cells = []
        for name in tone.NAMES.values():
            d50 = values[name]['median'] - data['target'][name]['median']
            d10 = values[name]['p10'] - data['target'][name]['p10']
            cells.append(f'{d50:+.3f} / {d10:+.3f}')
        lines.append('| ' + clip + ' | ' + ' | '.join(cells) + ' |')
    lines += ['', '## 调色板索引', '',
              '`pal_v6.png` 的真实索引是 0–28；下列 29/30 是报告专用别名：硬编码黑描边/青色灯。所有分布是像素计数；除以该行像素数即可得到占比。透明像素不计入。', '',
              '| 索引 | RGB | Y |', '|---:|---|---:|']
    for i, color in enumerate(list(tone.PALETTE) + [tone.OUTLINE, tone.CYAN]):
        lines.append(f'| {i} | {tuple(int(v) for v in color)} | {np.array(color) @ tone.LUMA:.3f} |')
    lines += ['', '## 全部新帧：固定掩膜统计和索引分布', '']
    lines += table([(fid + ' ' + stage, values[key]) for fid, values in data['new_frames'].items()
                    for key, stage in [('before', '修前'), ('after', '修后')]])
    lines += ['', '## 已提交条图合计：统计和索引分布', '']
    lines += table(data['reference_clips'].items())
    lines += ['', '## 已提交条图逐帧：统计和索引分布', '', '<details>', '<summary>展开全部 88 个参考帧</summary>', '']
    lines += table(data['reference_frames'].items())
    lines += ['', '</details>', '', '## 验证与复现', '',
              f"- 全部 15 帧从固定身体源和原武器位置逐像素重建一致；alpha、外描边、所有青色像素、可见武器像素均与修前完全相同。",
              f"- `game/` 的 {validation['game_files_unchanged']} 个文件及 `final_move/` 之外的 {validation['tracked_files_outside_scope_unchanged']} 个已跟踪文件，SHA-256 与任务开始基线一致。",
              f"- 分支 `{validation['branch']}`、HEAD `{validation['head']}` 保持不变；未提交、未推送、未切换分支。",
              '- 六个 GIF 由 `make_move_previews.py` 重建；报告脚本再逐个解码，对合并存储的帧展开到每一 tick，逐一核对当前 PNG 渲染出的 RGB，验证累计时长及慢速版 4 倍时长。全部动作序列、轨迹和时序与修前一致。',
              '- `detail-compare.png` 六列为 idle / st1 修后 / st1 修前 / run / rs2 / j3；`move-sheet.png` 覆盖全部新帧。', '',
              '从仓库根目录按以下顺序执行（使用现有环境，不安装依赖、不联网）：', '', '```powershell',
              "& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/compose_move.py'",
              "& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/detail_compare.py' --final",
              "& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/make_move_previews.py'",
              "& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/tone_report.py'",
              '```', '', '`tone_report.py --check` 只验证，不写报告。`tone_correct.py --check-before` 应失败，展示原始偏差；不带参数校验修正曲线的预期数值。', '']
    (HERE / 'tone-report.md').write_text('\n'.join(lines), encoding='utf-8')
    (HERE / 'tone-validation.json').write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    mask_sheet()


if __name__ == '__main__':
    result = measure()
    if '--check' not in sys.argv:
        write_report(result)
    print(json.dumps(result['validation'], ensure_ascii=False, indent=2))
