"""Elias motion board v2: every action played from its baked pixel sheet on its own tick timing."""
import json, shutil
from pathlib import Path
HERE = Path(__file__).parent; OUT = HERE / 'out'
BOARD = HERE.parent / 'design' / 'motion_board'; (BOARD / 'sheets').mkdir(parents=True, exist_ok=True)
A = json.load(open(OUT / 'actions.json', encoding='utf-8'))
shutil.copy(OUT / 'size_lineup_small.png', BOARD / 'size_lineup.png')

GROUPS = [
    ('Idle', [('idle', '12 drawings × 12 ticks, two breaths with sprite-gen Breathe. The weapon stays on the back.'),
             ('armed_idle', 'Same breathing with the key A grip. Hold for up to 90 ticks after attacking, then stow.')]),
    ('Movement', [('run', 'Start 12 ticks → loop 16 drawings × 3 = 48 ticks at 540 px/s → stop 19 ticks. In v6 the 8 originals used a running skeleton reference and each of the 8 in-betweens had its phase skeleton attached. Arms swing continuously like pendulums opposite the legs. Each frame was checked against its skeleton. All 16 drawings are within 2% in size, with 4 px of head bob.'),
             ('run_loop', '16 drawings in place: contact → compression → crossover → push-off → flight. Check continuity in the hands and feet.'),
             ('turn', 'Brake 5 ticks + pivot 5 ticks. Velocity changes from +540 to −540 over 10 ticks, then the mirrored run plays in the opposite direction.'),
             ('crouch', 'Enter in 3 ticks and exit in 3. Hold at about 0.6 body heights.')]),
    ('Dodge and airborne', [('slide', '46 ticks: enter 5, low slide 18 (invulnerable), decelerate 16, stand 15. Covers about 2 body heights, peaks at 820 px/s and trails dust from the heel.'),
                ('jump', 'No anticipation: take off for 3 ticks, rise for 18 to 0.9 body heights, hold the apex for 8, fall and land for 6. Dust at takeoff and landing.'),
                ('double_jump', 'Free once per airborne interval: kick straight down for 5 ticks (bone-white air cone), tuck for 8, then rise another 0.6 body heights.'),
                ('heavy_land', 'Triggered by a fall ≥ 3 body heights: impact 4 (screen shake and shock ring), compress 12, stand 16.')]),
    ('Attacks (weapon drawn)', [('combo', 'Draw slash hits on tick 12 → horizontal slash (7 drawings) hits on tick 13 → thrust hits on tick 13 → armed idle → stow in 22 ticks.'),
                    ('air_slash', 'Startup 4 + swing 7 (suspend in air) + recovery 11. Horizontal trail at chest height.'),
                    ('plunge', 'Startup 8 → drop straight at 1500 px/s → impact 4 (light column, shock ring, debris, screen shake) + hold 10 + stand 12.')]),
    ('Bracer (weapon on back)', [('push', 'Startup 5 + push 4 + recovery 16, with a bone-white shockwave.'),
                     ('pulse', 'Raise arm 4 + charge 6 + fire 3 + recovery 16. Cyan bolt travels at 1200 px/s. Only the bolt and bracer use cyan.')]),
    ('Damage and other actions', [('hurt', 'Flash white 2 + recoil 10 + recover 6. Stow simultaneously if armed.'),
               ('death', 'About 150 ticks (about 40% slower), falling forward without rotation.'),
               ('interact', 'Snap to a nearby terminal, raise the bracer and read in a two-drawing loop.')]),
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
