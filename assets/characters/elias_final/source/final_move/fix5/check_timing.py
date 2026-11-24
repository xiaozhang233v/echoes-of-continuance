"""Offline regression check for grounded stand takeoff and unchanged jump physics."""
import json
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import make_move_previews as preview


assert hasattr(preview, 'fix5_timelines'), 'Missing fix5 standing/running timeline entry'
manifest = json.loads((preview.GAME / 'manifest.json').read_text(encoding='utf-8'))
old, _, _ = preview.fix4_timelines(manifest)
clips, _, _ = preview.fix5_timelines(manifest)
expected = {
    'stand_jump': (71, 41, [('jump_takeoff', 5), ('jump_rise', 12), ('jump_apex', 10),
                           ('jump_fall', 15), ('jump_land', 5)]),
    'stand_double_jump': (93, 63, [('jump_takeoff', 5), ('jump_rise', 12), ('jump_apex', 6),
                                  ('double_jump', 12), ('double_jump_apex', 9),
                                  ('jump_fall', 20), ('jump_land', 5)]),
    'run_double_jump': (91, 63, [('jump_takeoff', 5), ('jump_rise', 10), ('jump_apex', 6),
                                ('double_jump', 12), ('double_jump_apex', 9),
                                ('jump_fall', 20), ('jump_land', 5)]),
}
for name, (total, contact, segments) in expected.items():
    clip, standing = clips[name], name.startswith('stand_')
    ticks = clip['ticks']
    assert len(ticks) == total and clip['contact_air_tick'] == contact, name
    assert [(s['segment'], s['ticks']) for s in clip['segments'][1:-1]] == segments, name
    baseline = old['double_jump' if 'double' in name else 'jump']['ticks']
    physical = ('air_tick', 'height_px', 'vy_px_s', 'pre_gravity_vy_px_s',
                'gravity_scale', 'integrated_height_px', 'impact_vy_px_s', 'impulse')
    assert [{k: t.get(k) for k in physical} for t in ticks if 'air_tick' in t] == [
        {k: t.get(k) for k in physical} for t in baseline if 'air_tick' in t], name
    if standing:
        assert [(t['id'], t['height_px']) for t in ticks[12:14]] == [('S1', 0.0)] * 2
        assert all('air_tick' not in t for t in ticks[12:14])
        assert ticks[14]['id'] == 'S2' and ticks[14]['impulse'] == 'jump'
        assert [t['id'] for t in ticks if t['segment'] == 'jump_takeoff'] == ['S1'] * 2 + ['S2'] * 3
        assert {t['id'] for t in ticks if t['segment'] == 'jump_fall'} == {'S5'}
        assert {t['id'] for t in ticks if t['segment'] == 'jump_land'} == {'S6'}
        assert all(t['slide_x_px'] == 0 for t in ticks)
    else:
        air = [t for t in ticks if 'air_tick' in t]
        step = manifest['physics_reference']['run_speed'] / 2 / preview.FPS
        assert all(math.isclose(t['slide_x_px'], t['air_tick'] * step) for t in air)
        assert all(b['slide_x_px'] > a['slide_x_px'] for a, b in zip(air, air[1:]))
        assert ticks[-1]['slide_x_px'] == air[-1]['slide_x_px']
    if 'double' in name:
        kick = [t for t in ticks if t['segment'] == 'double_jump']
        assert [t['id'] for t in kick] == ['D1'] * 2 + ['D2'] * 3 + ['D3'] * 3 + ['D4'] * 2 + ['D5'] * 2
        assert [t['air_tick'] for t in ticks if t.get('particle_marker')] == [24]
        assert clip['double_trigger_after_air_tick'] == 21

print('PASS: fix5 grounded takeoff, exact segments, unchanged vertical physics, locked double kick, and rightward motion.')
