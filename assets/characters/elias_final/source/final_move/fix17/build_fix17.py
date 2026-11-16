"""Offline fix16 preview adapter: neighboring tone references and stop attachments."""
import contextlib
import hashlib
import io
import json
import shutil
import subprocess
import sys
from copy import deepcopy
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
BASE = HERE / 'fix16'
sys.path.insert(0, str(BASE))
import build_fix16 as base

np, Image, tone, cm, ROOT = base.np, base.Image, base.tone, base.cm, base.ROOT
read, write, image = base.read, base.write, base.image
for module in (base, base.base, base.base.prior, base.base.prior.prior,
               base.base.prior.prior.previous, base.old):
    module.OUT = OUT
TONED = ('jr1', 'jr2', 'ja1', 'rsA', 'rsB', 'stA')
STOP = ('stA', 'stB')
CHANGED = set(TONED) | set(STOP)


def neighbor_reference(fid, drawings):
    """Use stored material masks; sample only surviving body pixels, never weapons."""
    samples, masks, sources = [], [], []
    for neighbor in base.MARKS[fid]['adj']:
        if neighbor in ('L1', 'L2', 'L3', 'F1'):
            folder = 'fix15' if neighbor == 'F1' else 'fix6'
            label_path = HERE / folder / 'source' / f'{neighbor}-material-labels.png'
            labels = np.array(Image.open(label_path))
            body = image(HERE / folder / 'source' / f'{neighbor}-body-corrected.png')
            label_source = label_path.relative_to(HERE).as_posix()
        else:
            body_path = HERE / 'tone-before/body' / f'{neighbor}.png'
            body = image(body_path)
            labels = tone.materials(body, fid=neighbor)
            label_source = body_path.relative_to(HERE).as_posix() + ' / original tone.materials'
        current = drawings[neighbor]
        valid = (np.asarray(current)[..., 3] > 0) & (np.asarray(body)[..., 3] > 0)
        omitted = int(((labels > 0) & ~valid).sum())
        # fix8 removed a few matching old weapon pixels from L1/L3. Do not
        # feed transparent RGB into the material distribution at those holes.
        labels[~valid] = 0
        if neighbor in ('L1', 'L2', 'L3', 'F1'):
            assert np.array_equal(np.asarray(current)[labels > 0], np.asarray(body)[labels > 0]), (neighbor, 'Reference body pixels changed')
        samples.append(np.asarray(current))
        masks.append(labels)
        sources.append(dict(id=neighbor, material_mask_source=label_source,
                            omitted_absent_pixels=omitted,
                            materials=tone.stats(current, labels) | tone.stats(current, labels, tone.HAIR)))
    pooled = Image.fromarray(np.concatenate(samples, axis=1))
    labels = np.concatenate(masks, axis=1)
    return pooled, labels, dict(neighbors=sources,
                               target=tone.stats(pooled, labels) | tone.stats(pooled, labels, tone.HAIR))


def corrected_body(fid, row, drawings):
    reference, reference_labels, audit = neighbor_reference(fid, drawings)
    labels = np.array(Image.open(BASE / 'source' / f'{fid}-material-labels.png'))
    source = image(BASE / 'source' / f'{fid}-tone-input.png')
    original = tone.head_box, tone.materials, tone.idle_reference
    tone.head_box = lambda *args, **kwargs: row['head_box']
    tone.materials = lambda *args, **kwargs: labels.copy()
    tone.idle_reference = lambda: (reference, reference_labels)
    try:
        corrected, actual_labels, record = tone.correct(source, fid, exclude=np.zeros(labels.shape, dtype=bool))
    finally:
        tone.head_box, tone.materials, tone.idle_reference = original
    assert np.array_equal(labels, actual_labels), (fid, 'Material mask changed')
    assert np.array_equal(np.asarray(source)[..., 3], np.asarray(corrected)[..., 3])
    return corrected, record, audit, reference, reference_labels


def attach(fid, body, record):
    master = image(HERE / 'back_tool_pixel.png')
    record.pop('body_pixel_sha256', None)
    if fid not in STOP:
        with contextlib.redirect_stdout(io.StringIO()):
            return cm.place_back_tool(master, body, record, record['back_tool_top_left'])
    anchor = np.rint(np.array(record['hair_centroid_px']) + [-21, -8]).astype(int)
    candidates = sorted(((dx, dy) for dx in range(-6, 7) for dy in range(-6, 7)),
                        key=lambda p: (p[0] ** 2 + p[1] ** 2, abs(p[0]) + abs(p[1]), p))
    trials = []
    for delta in candidates:
        at = (anchor + delta).tolist()
        trial = deepcopy(record)
        try:
            with contextlib.redirect_stdout(io.StringIO()):
                full = cm.place_back_tool(master, body, trial, at)
        except AssertionError:
            # Only a recorded attachment failure is a search rejection.
            assert trial.get('visibility', {}).get('failures'), (fid, at, 'Unexpected failure')
            trials.append(dict(delta=list(delta), visibility=trial['visibility']))
            continue
        record.update(trial)
        record.pop('rejected_diagnostic', None)
        record.update(back_tool_top_left=at, anchor_adjustment_px=list(delta),
                      attachment_trials=trials, search_radius_px=6, trimmed_pixels=0)
        return full
    # Both supplied stop bodies pass the original assertions within this grid.
    # A future changed source must be reviewed before adding the fix10 fallback.
    raise AssertionError((fid, 'No original-assertion solution within +/-6', trials))


def build_frames():
    for folder in ('source', 'frames'):
        shutil.copytree(BASE / folder, OUT / folder, dirs_exist_ok=True)
    state = read(BASE / 'build-state.json')
    _, drawings = base.load_art(read(base.preview.GAME / 'manifest.json'))
    references = {}
    for fid in base.MARKS:
        if fid not in CHANGED:
            continue
        row = state['mids'][fid]
        if fid in TONED:
            body, row['tone'], audit, reference, labels = corrected_body(fid, row, drawings)
            references[fid] = audit
            reference.save(OUT / 'source' / f'{fid}-reference.png')
            Image.fromarray(labels).save(OUT / 'source' / f'{fid}-reference-labels.png')
            body.save(OUT / 'source' / f'{fid}-body-corrected.png')
        else:
            body = image(BASE / 'source' / f'{fid}-body-corrected.png')
        full = attach(fid, body, row['record'])
        full.save(OUT / 'frames' / f'{fid}.png')
    write('tone-reference.json', references)
    write('build-state.json', state)
    return state['mids']


def check_outputs():
    integrity = base.old.protected_check()
    protected = {p.relative_to(ROOT).as_posix() for folder in (ROOT / 'game', HERE)
                 for p in folder.rglob('*') if p.is_file() and not p.is_relative_to(OUT)}
    assert protected == set(read(OUT / 'baseline.json')), 'Protected file inventory changed'
    for name, args in [('branch', ['branch', '--show-current']), ('head', ['rev-parse', 'HEAD'])]:
        assert subprocess.check_output(['git', *args], cwd=ROOT, encoding='utf-8').strip() == (OUT / f'initial-{name}.txt').read_text(encoding='utf-8').strip()
    timing, prior = read(OUT / 'timing.json'), read(BASE / 'timing.json')
    state, old_state = read(OUT / 'build-state.json'), read(BASE / 'build-state.json')
    assert state['mids'] == timing['mids']
    for key in ('tick_rate', 'old_clips', 'new_clips', 'physics', 'timelines'):
        assert timing[key] == prior[key], (key, 'Timing or pose changed')
    assert {k: v for k, v in state.items() if k != 'mids'} == {k: v for k, v in old_state.items() if k != 'mids'}
    _, drawings = base.load_art(read(base.preview.GAME / 'manifest.json'))
    reference_audit = read(OUT / 'tone-reference.json')
    for path in (BASE / 'source').iterdir():
        if path.name not in {f'{fid}-body-corrected.png' for fid in TONED}:
            assert path.read_bytes() == (OUT / 'source' / path.name).read_bytes(), path.name
    assert {p.name for p in (OUT / 'frames').iterdir()} == {p.name for p in (BASE / 'frames').iterdir()}
    unchanged = []
    for fid in base.MARKS:
        row, before = state['mids'][fid], old_state['mids'][fid]
        assert {k: v for k, v in row.items() if k not in ('record', 'tone')} == {k: v for k, v in before.items() if k not in ('record', 'tone')}
        mutable = {'body_pixel_sha256'}
        if fid in STOP:
            mutable |= {'pixel_tool', 'visibility', 'rejected_diagnostic', 'attachment_trials',
                        'back_tool_top_left', 'anchor_adjustment_px', 'search_radius_px', 'trimmed_pixels'}
        assert {k: v for k, v in row['record'].items() if k not in mutable} == {k: v for k, v in before['record'].items() if k not in mutable}, (fid, 'Pose metadata changed')
        if fid not in CHANGED:
            assert (OUT / 'frames' / f'{fid}.png').read_bytes() == (BASE / 'frames' / f'{fid}.png').read_bytes()
            assert row == before
            unchanged.append(fid)
            continue
        body = image(OUT / 'source' / f'{fid}-body-corrected.png')
        if fid in TONED:
            expected, audit, refs, reference, labels = corrected_body(fid, before, drawings)
            assert expected.tobytes() == body.tobytes()
            assert json.loads(json.dumps(audit)) == row['tone']
            assert refs == reference_audit[fid]
            assert reference.tobytes() == image(OUT / 'source' / f'{fid}-reference.png').tobytes()
            assert np.array_equal(labels, np.array(Image.open(OUT / 'source' / f'{fid}-reference-labels.png')))
        else:
            assert row['tone'] == before['tone']
        trial = deepcopy(before['record'])
        expected = attach(fid, body, trial)
        assert trial == row['record']
        actual = image(OUT / 'frames' / f'{fid}.png')
        assert expected.tobytes() == actual.tobytes()
        assert actual.size == image(BASE / 'frames' / f'{fid}.png').size
        tone.indices(actual)
        if fid not in STOP:
            assert np.array_equal(np.array(actual)[..., 3], np.array(image(BASE / 'frames' / f'{fid}.png'))[..., 3])
        assert not row['record']['visibility']['failures']
    assert Image.open(OUT / 'new-frames.png').size == (2052, 5850)
    for meta in timing['files']:
        prior_meta = next(m for m in prior['files'] if m['file'] == meta['file'])
        assert {k: v for k, v in meta.items() if k != 'decoded_rgb_sha256'} == {k: v for k, v in prior_meta.items() if k != 'decoded_rgb_sha256'}
        factor = meta['speed_divisor']
        delays = [(30 if i % 2 == 0 else 40) * factor for i in range(meta['stored_frames'])]
        delays[-1] += 500 * factor
        assert meta['durations_ms'] == delays
        with Image.open(OUT / meta['file']) as gif:
            assert gif.n_frames == meta['stored_frames'] and gif.info['loop'] == 0
            for i, delay in enumerate(delays):
                gif.seek(i)
                assert gif.info['duration'] == delay
                assert hashlib.sha256(gif.convert('RGB').tobytes()).hexdigest() == meta['decoded_rgb_sha256'][i]
        if meta['file'].startswith('deflect'):
            assert (OUT / meta['file']).read_bytes() == (BASE / meta['file']).read_bytes()
    actual = base.acceptance(timing)
    assert actual == timing['acceptance']
    result = dict(integrity=integrity, structural_checks='passed', acceptance=actual,
                  unchanged_frames_byte_identical=unchanged, timing_unchanged=True,
                  deflect_gifs_byte_identical=True, accepted=not actual['failures'])
    write('verification.json', result)
    print(json.dumps(dict(integrity=integrity, structural_checks='passed',
                          acceptance_failures=actual['failures']), ensure_ascii=True), flush=True)
    return result


def report(timing, result):
    prior = read(BASE / 'timing.json')['acceptance']['frames']
    lines = ['# fix17 补帧预览修正 — 2026-11-15', '',
             '仅输出离线预览；未修改 game/ 或 fix16/，未联网、出图、使用浏览器或 computer-use，未提交、推送或切换分支。', '',
             '## 结果', '',
             '总体验收：' + ('通过。' if result['accepted'] else '**未全部通过。** 武器连接已通过；六帧亮度仍超出 ±4，详见下表。'), '',
             '以 fix16/build_fix16.py 为基础导入其预览、时序和量测函数；直接复用保存的调色输入、材质掩膜及姿势数据。只有 jr1/jr2/ja1/rsA/rsB/stA 的参照与 stA/stB 的武器位置改变。', '',
             '## 亮度', '',
             '每帧参照为指定两邻帧同材质像素的合并分布，按像素数合并，不把两个均值当成分布。L1/L2/L3 使用 fix6 冻结标签，F1 使用 fix15 冻结标签；跑步/急停邻帧使用原 tone-before/body 输入和原分类函数。只采样最终仍存在的身体像素，排除武器及透明像素。新六帧的材质标签、输入图和 head_box 与 fix16 保持不变。', '',
             '完整调用原 tone_correct.correct 默认算法，包含原深衣亮度上限、脸部保护、色板映射和头发处理；只替换 idle_reference 返回的参照。未添加整体提亮、修改算法参数或重新分类新帧。', '',
             '平均亮度口径沿用 fix16：alpha>0 的全部可见像素（含武器），Y=0.299R+0.587G+0.114B；目标是前后两帧各自平均亮度的平均值。', '',
             '| 帧 | 参照 | fix16 亮度 | fix17 亮度 | 邻帧均值目标 | 差值 | ±4 |',
             '|---|---|---:|---:|---:|---:|---|']
    for fid in TONED:
        row = result['acceptance']['frames'][fid]
        lines.append(f"| {fid} | {' + '.join(base.MARKS[fid]['adj'])} | {prior[fid]['mean_luma']:.4f} | {row['mean_luma']:.4f} | {row['target_luma']:.4f} | {row['luma_error']:+.4f} | {'通过' if abs(row['luma_error']) <= 4 else '未通过'} |")
    lines += ['', '只换材质参照并不保证整帧均值匹配：六组相邻帧深衣参照均值为53.93–55.09，原idle为55.14，皮革参照也全部比idle暗。相邻帧整帧更亮，不代表同材质更亮。原深衣上限仍将过亮映射回源亮度减12的近似色阶，六帧分别有732、452、458、726、629、887个像素触发；新旧帧的各材质像素比例也不同。本轮遵守“只换参照，不换算法，不改材质掩膜”的范围，保留未通过的真实结果。tone-reference.json 保存合并分布，build-state.json 保存映射和触发上限的像素数。', '',
              '## 急停武器', '',
              '沿用 fix16 的距离排序，搜索范围仅对 stA/stB 扩大到 ±6 px；找到通过原连接断言的位置后停止，两帧均无需进入 fix10 裁切回退。位置以 200×175 画布左上角为原点，单位为像素。', '',
              '| 帧 | 最终左上角 | 相对原锚点 | 重叠/下半重叠 | 外露截断端像素 | 裁掉像素 | 结果 |',
              '|---|---|---|---|---:|---:|---|']
    for fid in STOP:
        row = timing['mids'][fid]['record']; v = row['visibility']
        lines.append(f"| {fid} | {row['back_tool_top_left']} | {row['anchor_adjustment_px']} | {v['overlap_pixels']}/{v['lower_half_overlap_pixels']} | {v['exposed_cut_end_pixels']} | {row['trimmed_pixels']} | 通过 |")
    lines += ['', '原武器、露出部分、武器与身体合成后的轮廓均为单连通域；身体像素逐像素保持原校色结果。', '',
              '## 输出、验证与范围', '',
              '- jump_compare、run_compare、deflect_compare 各有常速及 _slow4 GIF；常速每2 tick取一帧，30/40 ms交替，末帧额外停500 ms，慢速全部时长乘4。逐帧解码校验 RGB SHA256、帧数及时间。',
              '- new-frames.png：前邻/新帧/后邻，10行，最近邻放大3倍；frames/ 保存10帧；review/ 保存全部 tick 的离线画面页。',
              '- jl2、dm1b、dm2b 的 PNG 字节与 fix16 完全相同；两份 deflect GIF 也字节相同。全部调色输入、材质掩膜、姿势参数及所有时序/轨迹不变。',
              f"- SHA256 复验：game/ {result['integrity']['game_files']} 个文件、game/ 与 final_move/ 既有文件共 {result['integrity']['protected_files']} 个，内容和文件清单均不变；包含 fix16 全部文件。分支和 HEAD 不变。基线是本轮开始时实际文件，不回退原有未提交改动。",
              '- 结构、范围、时序、GIF 及武器连接检查通过；六帧亮度验收未通过，因此 --check 返回1。verification.json 不将失败标为成功。', '',
              '复验命令（仓库根目录）：', '', '```powershell',
              '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix17/build_fix17.py --check', '```', '',
              '## 逐帧目检', '']
    visual = OUT / 'visual-review.md'
    lines.append(visual.read_text(encoding='utf-8') if visual.exists() else '预览已输出，逐帧目检待完成。')
    lines += ['', '仅完成静态帧、离线预览和数值检查，未确认游戏手感。', '']
    (OUT / 'report.md').write_text('\n'.join(lines), encoding='utf-8')


def main():
    base.old.protected_check()
    base.prepare_tone()
    if '--check' not in sys.argv:
        mids = build_frames()
        manifest = read(base.preview.GAME / 'manifest.json')
        timing = base.previews(manifest, base.new_clips(manifest, mids), mids)
        timing['acceptance'] = base.acceptance(timing)
        write('timing.json', timing)
    result = check_outputs()
    report(read(OUT / 'timing.json'), result)
    return result['accepted']


if __name__ == '__main__':
    sys.exit(0 if main() else 1)
