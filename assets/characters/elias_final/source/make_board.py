"""Elias motion board v2: every action played from its baked pixel sheet on its own tick timing."""
import json, shutil
from pathlib import Path
HERE = Path(__file__).parent; OUT = HERE / 'out'
BOARD = HERE.parent / 'design' / 'motion_board'; (BOARD / 'sheets').mkdir(parents=True, exist_ok=True)
A = json.load(open(OUT / 'actions.json', encoding='utf-8'))
shutil.copy(OUT / 'size_lineup_small.png', BOARD / 'size_lineup.png')

GROUPS = [
    ('待机', [('idle', '12 张 × 12 tick，sprite-gen Breathe 呼吸 2 次；武器背在身后。'),
             ('armed_idle', '同样的呼吸，key A 的握法；攻击后最多停 90 tick 再收刀。')]),
    ('移动', [('run', '起跑 12 tick → 循环 16 张 × 3 = 48 tick，540 px/s → 刹停 19 tick。v6：8 张原画按跑步骨架参考生成，8 张补帧每张附带该相位的骨架；手臂像钟摆一样连续摆、与腿反向，每帧都和骨架核对过；16 张大小差在 2% 以内，头部起伏 4 px。'),
             ('run_loop', '原地循环，16 张：着地 → 下压 → 交叉 → 蹬地 → 腾空，看手脚是否连贯。'),
             ('turn', '刹车 5 + 蹬转 5 tick，10 tick 内速度从 +540 变到 −540，然后镜像跑回去。'),
             ('crouch', '进 3 / 出 3 tick，蹲住约 0.6 身高。')]),
    ('闪避与空中', [('slide', '46 tick：入 5，低滑 18（无敌），减速 16，起身 15；约 2 身高，峰值 820 px/s，脚跟拖尘。'),
                ('jump', '无预备：起跳 3，上升 18 到 0.9 身高，顶点停 8，下落，落地 6，起落都有尘土。'),
                ('double_jump', '免费、每次腾空一次：直蹬 5（骨白气锥）+ 收腿 8，再升 0.6 身高。'),
                ('heavy_land', '下落 ≥ 3 身高触发：冲击 4（震屏、冲击环）+ 压住 12 + 起身 16。')]),
    ('攻击（武器在手）', [('combo', '拔刀斩第 12 tick 命中 → 横斩（7 张）第 13 tick 命中 → 突刺第 13 tick 命中 → 持武待机 → 收刀 22 tick。'),
                    ('air_slash', '预备 4 + 挥砍 7（空中悬停）+ 收招 11，胸口高度的水平扫光。'),
                    ('plunge', '起势 8 → 1500 px/s 直落 → 冲击 4（光柱、冲击环、碎屑、震屏）+ 停 10 + 起身 12。')]),
    ('护腕（武器背着）', [('push', '预备 5 + 推 4 + 收招 16，骨白冲击波。'),
                     ('pulse', '抬臂 4 + 蓄能 6 + 发射 3 + 收招 16；青色光弹 1200 px/s，只在弹体和护腕上用青色。')]),
    ('受击与其它', [('hurt', '闪白 2 + 后退 10 + 恢复 6，持武时同时收刀。'),
               ('death', '约 150 tick（放慢约 40%），向前倒地，不旋转。'),
               ('interact', '靠近终端吸附，抬起护腕读取，2 张循环。')]),
]

data = {}
for g, items in GROUPS:
    for key, note in items:
        a = A[key]
        shutil.copy(OUT / f'{key}_sheet.png', BOARD / 'sheets' / f'{key}.png')
        data[key] = dict(name=a['name'], durs=a['durs'], labels=a['labels'], ticks=a['ticks'], loop=a.get('loop', False), note=note, group=g)
order = [k for _, items in GROUPS for k, _ in items]
tpl = (HERE / 'board_v2_template.html').read_text(encoding='utf-8')
html = tpl.replace('/*__DATA__*/', 'const ACTIONS = ' + json.dumps(data, ensure_ascii=False) + ';\nconst ORDER = ' + json.dumps(order) + ';')
(BOARD / 'elias_motion_board.html').write_text(html, encoding='utf-8')
print('ok', len(order), 'actions', sum(len(v['durs']) for v in data.values()), 'drawings')
