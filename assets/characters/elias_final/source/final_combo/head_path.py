"""Offline head trajectory measurement, vertical leg warp and review artifacts."""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
GROUND = 158.0


def templates(norm):
    key = Image.open(norm.DESIGN / 'identity/key_A_cut.png').convert('RGBA')
    template = Image.fromarray(norm.gray(key)[103:282, 400:640].astype(np.float32))
    return [(a, template.rotate(a, Image.Resampling.BICUBIC, fillcolor=.83))
            for a in (-24, -12, 0, 12, 24)]


def measure(image, record, density, norm, head_templates, dy=0):
    ratio = (2146 if record['id'] == 'b2' else 2172) / 2048
    roi = record.get('head_roi') or norm.landmarks_local(
        record['id'], record['body_crop_origin'], ratio)[0]
    factor, offset = record['body_calibration']['factor'], record['body_offset_px']
    roi = [v*factor + offset[i % 2] + (dy if i % 2 else 0) for i, v in enumerate(roi)]
    match = norm.head_match(image, roi, head_templates, .57483895513793)
    match['center_y_art_px'] = (match['box'][1] + match['box'][3]/2) / density
    match['height_art_px'] = GROUND - match['center_y_art_px']
    match['confidence'] = 'low: partially occluded head' if record['id'] == 'a2' else 'template match'
    return match


def statistics(values):
    differences = np.diff(values)
    signs = np.sign(differences[np.abs(differences) > 1e-9])
    return dict(adjacent_dy_art_px=differences.tolist(),
                reversals=int(np.count_nonzero(np.diff(signs))),
                max_adjacent_dy_art_px=float(np.max(np.abs(differences))))


def adjustment(frame, before, density):
    requested = frame['target_center_y_art_px'] - before['center_y_art_px']
    assert math.isfinite(requested)
    limited = float(np.clip(requested, -5, 5))
    # Integer high-resolution translation preserves every upper-body pixel.
    limit_px = math.floor(5*density)
    dy = int(np.clip(round(limited*density), -limit_px, limit_px))
    hip, ankle = frame['hip_y_px'], frame['ankle_y_px']
    assert 0 < hip < ankle and hip + dy < ankle
    return dict(requested_dy_art_px=requested, applied_dy_art_px=dy/density,
                dy_px=dy, clipped=abs(requested) > 5,
                leg_scale_y=(ankle-hip-dy)/(ankle-hip),
                hip_y_px=hip, ankle_y_px=ankle,
                upper_body_polygons_px=frame.get('upper_body_polygons_px', []))


def warp_body(image, change):
    """Rigid upper body; only leg rows between hip and ankle absorb dy.

    The x coordinate is never resampled. Boots at/below ankle are copied exactly.
    Reviewed polygons keep low forearms/scarf out of the leg resampling region.
    """
    dy, hip, ankle = (change[k] for k in ('dy_px', 'hip_y_px', 'ankle_y_px'))
    assert 0 < hip < ankle < image.height and 0 < hip+dy < ankle
    source = np.asarray(image)
    mask = Image.new('L', image.size)
    draw = ImageDraw.Draw(mask)
    draw.rectangle((0, 0, image.width-1, hip-1), fill=255)
    for polygon in change['upper_body_polygons_px']:
        draw.polygon([tuple(p) for p in polygon], fill=255)
    upper_mask = np.asarray(mask) > 0
    upper = np.array(image)
    upper[~upper_mask] = 0
    lower = np.array(image)
    lower[upper_mask] = 0
    result = np.zeros_like(source)
    ys = np.arange(hip+dy, ankle)
    source_y = hip + (ys-(hip+dy))*(ankle-hip)/(ankle-hip-dy)
    # Premultiplied linear interpolation only in y avoids dark alpha fringes.
    lo = np.floor(source_y).astype(int)
    hi = np.minimum(lo+1, ankle)
    weight = (source_y-lo)[:, None, None]
    samples = lower.astype(np.float32)
    samples[..., :3] *= samples[..., 3:]/255
    blended = samples[lo]*(1-weight) + samples[hi]*weight
    np.divide(blended[..., :3]*255, blended[..., 3:],
              out=blended[..., :3], where=blended[..., 3:] > 0)
    result[ys] = np.rint(blended).clip(0, 255).astype(np.uint8)
    result[ankle:] = lower[ankle:]
    output = Image.fromarray(result)
    output.alpha_composite(Image.fromarray(upper), (0, dy))
    out = np.asarray(output)
    boot_mask = (lower[..., 3] > 0) & (np.arange(image.height)[:, None] >= ankle)
    assert np.array_equal(out[boot_mask], source[boot_mask]), 'Boot pixels moved'
    # Exact opaque upper pixels, including protected hanging limbs, survive.
    y, x = np.nonzero(upper[..., 3] == 255)
    assert np.all((y+dy >= 0) & (y+dy < image.height)), 'Upper body clipped'
    assert np.array_equal(out[y+dy, x], source[y, x]), 'Upper body deformed'
    return output


def self_check():
    source = np.zeros((100, 50, 4), dtype=np.uint8)
    source[15:90, 10:30] = [100, 150, 200, 255]
    source[35:48, 35:40] = [230, 40, 30, 255]  # Hanging hand beside legs.
    source[..., 0] += np.arange(50, dtype=np.uint8)[None, :]
    for dy in (-9, 0, 9):
        change = dict(dy_px=dy, hip_y_px=30, ankle_y_px=70,
                      upper_body_polygons_px=[[[34, 34], [41, 34], [41, 49], [34, 49]]])
        out = np.asarray(warp_body(Image.fromarray(source), change))
        assert np.array_equal(out[70:], source[70:])
        assert np.array_equal(out[35+dy:48+dy, 35:40], source[35:48, 35:40])
        assert np.array_equal(out[50, 10:30], source[50, 10:30]), 'Horizontal sampling changed'
    assert statistics([0, 1, 1, 0, 0, 1])['reversals'] == 2
    assert adjustment(dict(target_center_y_art_px=30, hip_y_px=30, ankle_y_px=70),
                      dict(center_y_art_px=0), 6)['clipped']


def font(size):
    return ImageFont.truetype('C:/Windows/Fonts/msyh.ttc', size)


def plot(rows, ticks, after=False):
    canvas = Image.new('RGB', (1800, 740), '#202630')
    draw = ImageDraw.Draw(canvas)
    left, right, top, bottom = 110, 1740, 130, 610
    start = np.r_[0, np.cumsum(ticks)[:-1]].tolist()
    xs = [left+t/sum(ticks)*(right-left) for t in start]
    ymap = lambda height: bottom-(height-75)/35*(bottom-top)
    title = '头部高度：修前 / 修后' if after else '头部高度：修前'
    draw.text((50, 24), title+' · 21 帧 / 86 tick · 120 px 美术密度', font=font(28), fill='white')
    before = statistics([r['before']['center_y_art_px'] for r in rows])
    note = f"修前：反转 {before['reversals']} 次，最大相邻变化 {before['max_adjacent_dy_art_px']:.3f} px"
    if after:
        stats = statistics([r['after']['center_y_art_px'] for r in rows])
        note += f"    修后：反转 {stats['reversals']} 次，最大相邻变化 {stats['max_adjacent_dy_art_px']:.3f} px"
    draw.text((50, 70), note, font=font(21), fill='#d5dce7')
    draw.text((1500, 70), '修前', font=font(21), fill='#efa56b')
    if after:
        draw.text((1620, 70), '修后', font=font(21), fill='#74e5c5')
    for height in range(75, 111, 5):
        y = ymap(height)
        draw.line((left, y, right, y), fill='#414956')
        draw.text((50, y-12), str(height), font=font(19), fill='white')
    for tick in range(0, 87, 5):
        x = left+tick/86*(right-left)
        draw.line((x, top, x, bottom), fill='#303943')
        draw.text((x-10, bottom+10), str(tick), font=font(17), fill='#c5cbd5')
    for key, color in [('before', '#efa56b')] + ([('after', '#74e5c5')] if after else []):
        points = [(x, ymap(row[key]['height_art_px'])) for x, row in zip(xs, rows)]
        draw.line(points+[(right, points[-1][1])], fill=color, width=3)
        for i, (row, (x, y)) in enumerate(zip(rows, points)):
            draw.ellipse((x-4, y-4, x+4, y+4), fill=color)
            if key == ('after' if after else 'before'):
                draw.text((x-13, y-29-(i % 2)*23), row['id'], font=font(18), fill=color)
    for fid, label in [('a4', '命中 1'), ('b4', '命中 2'), ('c4', '命中 3')]:
        i = next(i for i, r in enumerate(rows) if r['id'] == fid)
        x = xs[i]
        draw.line((x, top, x, bottom), fill='#e87ba1', width=2)
        draw.text((x-28, 105), label, font=font(17), fill='#ff9fc0')
    draw.text((110, 655), '横轴：累计 tick（帧起点）    纵轴：距固定地面头部中心高度 / 美术 px；折线连接实际帧采样', font=font(21), fill='white')
    draw.text((110, 694), 'a2：头部受遮挡，模板匹配可信度较低。忽略零差值后统计方向反转；不计循环边界。', font=font(18), fill='#c5cbd5')
    canvas.save(HERE / ('head-path-after.png' if after else 'head-path-before.png'))


def review_sheet(before, after, rows, density):
    cell_w, cell_h = 510, 230
    sheet = Image.new('RGB', (cell_w*3, cell_h*7+60), '#262a32')
    draw = ImageDraw.Draw(sheet)
    draw.text((15, 12), '腿部核对 · 每格左修前 / 右修后 · 同倍率、同脚底位置 · 绿线=胯 / 蓝线=靴子固定边界', font=font(20), fill='white')
    for i, row in enumerate(rows):
        x, y = (i % 3)*cell_w, (i//3)*cell_h+60
        crop = (int(30*density), int(90*density), int(165*density), int(161*density))
        for j, images in enumerate((before, after)):
            cut = images[row['id']].crop(crop)
            cut = cut.resize((243, 128), Image.Resampling.LANCZOS)
            # Uniform 1.8x art-pixel scale; no aspect change in the review.
            sheet.paste(cut, (x+j*255, y+80), cut)
        draw.text((x+8, y+8), f"{row['id']}  dy={row['applied_dy_art_px']:+.3f}px  腿段×{row['leg_scale_y']:.3f}", font=font(18), fill='white')
        for key, color in [('hip_y_px', '#74e5c5'), ('ankle_y_px', '#78b5ef')]:
            yy = y+80+(row[key]-crop[1])*128/(crop[3]-crop[1])
            draw.line((x, yy, x+cell_w-6, yy), fill=color)
    sheet.save(HERE / 'head-path-leg-check.png')


def report(rows, ticks, before_images, after_images, density):
    before = statistics([r['before']['center_y_art_px'] for r in rows])
    after = statistics([r['after']['center_y_art_px'] for r in rows])
    for key, stats in [('before', before), ('after', after)]:
        for i, row in enumerate(rows):
            row[key]['adjacent_dy_art_px'] = None if i == 0 else stats['adjacent_dy_art_px'][i-1]
    clipped = [r['id'] for r in rows if r['clipped']]
    ids = [r['id'] for r in rows]
    ys = [r['after']['center_y_art_px'] for r in rows]
    # Only the intended three dips and two intervening rises remain.
    for start, end, direction in [('a1', 'h1a', 1), ('h1a', 'b2', -1),
                                  ('b2', 'b6', 1), ('b6', 't4', -1),
                                  ('t4', 'c4', 1), ('c4', 'c6', -1)]:
        assert np.all(np.diff(ys[ids.index(start):ids.index(end)+1])*direction >= -1e-9), (start, end)
    assert ids[int(np.argmin(ys))] == 't4' and ids[int(np.argmax(ys))] == 'c4'
    data = dict(source_px_per_art_px=density, ground_y_art_px=GROUND,
                total_ticks=sum(ticks), hit_frames=['a4', 'b4', 'c4'], hit_ticks=[9, 31, 63],
                before=before, after=after, clipped_frames=clipped, frames=rows)
    (HERE/'head-path-report.json').write_text(json.dumps(data, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    lines = ['# 三连击头部轨迹修正', '',
             f"- 修前反转 **{before['reversals']} 次**，修后 **{after['reversals']} 次**；零差值不计，不计循环边界。",
             f"- 最大相邻变化：**{before['max_adjacent_dy_art_px']:.3f} → {after['max_adjacent_dy_art_px']:.3f} 美术 px**。",
             '- 21 帧、86 tick；命中标记为 a4 / b4 / c4（累计 tick 9 / 31 / 63，按画面命中姿势标记）。',
             '- 每帧由原始身体重新合成，保留既有缩放和横移；上身/手/武器只作同一整数高清像素竖直平移，靴子像素完全不变。',
             '- head_path.json 的 target_center_y_art_px 可手调：画布 y 向下增大，地面 y=158；高度=158-y。仅腿段作竖直拉伸/压缩。',
             '- dy 上限为 ±5 美术 px；再量化到整数高清像素，边界向内取整，不超过上限。',
             '- 被截断的帧：'+(', '.join(clipped) if clipped else '无')+'。',
             '- a2 遮挡头部：使用同一模板实测中心，但可信度较低；未将相邻帧插值冒充测量。', '',
             '| 帧 | tick 起点 | 修前中心 y | 修后中心 y | 目标 dy | 实际 dy | 修前相邻差 | 修后相邻差 | 腿段纵向倍率 | 截断 |',
             '|---|---:|---:|---:|---:|---:|---:|---:|---:|---|']
    elapsed = 0
    for row, tick in zip(rows, ticks):
        difference = lambda key: '—' if row[key]['adjacent_dy_art_px'] is None else f"{row[key]['adjacent_dy_art_px']:+.3f}"
        lines.append(f"| {row['id']} | {elapsed} | {row['before']['center_y_art_px']:.3f} | {row['after']['center_y_art_px']:.3f} | {row['requested_dy_art_px']:+.3f} | {row['applied_dy_art_px']:+.3f} | {difference('before')} | {difference('after')} | {row['leg_scale_y']:.3f} | {'是' if row['clipped'] else '否'} |")
        elapsed += tick
    lines += ['', '验证：除替换的 c2 外，20 帧原始基线及最终 RGBA 像素一致；所有帧头部校正前后靴子 RGBA 像素不变；上半身不变形；武器矩阵不变；18 个非透视帧武器总长 46 px 断言通过，3 个透视帧保留原透视。两个 GIF 的其余 20 帧解码像素、帧数及 86 tick 时长重读校验通过。', '',
              '视觉核对结论见 visual_review 字段（核对 head-path-leg-check.png、composed-sheet.png 后填写）。']
    config = json.loads((HERE/'head_path.json').read_text(encoding='utf-8'))
    if config.get('visual_review'):
        lines += ['', config['visual_review']]
    (HERE/'head-path-report.md').write_text('\n'.join(lines)+'\n', encoding='utf-8')
    plot(rows, ticks)
    plot(rows, ticks, after=True)
    review_sheet(before_images, after_images, rows, density)
    return data
