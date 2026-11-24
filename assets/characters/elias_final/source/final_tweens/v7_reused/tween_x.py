"""v7 in-betweens across rows: two drawings from any rows (or the idle / armed stills) are brought to one source scale,
registered by sprite-gen's register_row_frames, put on the magenta key, and drawn halfway by codex with the
interpolate prompt (plus a short note on the tool). The take is keyed with `sprite-gen cutout --key magenta`.
Writes tweens_v7/raw/<name>.png, tweens_v7/<name>.png and tweens_v7/index.json (scale, anchor, sources).
Usage: <venv python> tween_x.py [name ...]        (default: every job not yet made)"""
import json, os, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image
HERE = Path(__file__).parent; sys.path.insert(0, str(HERE))
sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from sprite_gen_paths import SPRITE_GEN_ROOT, venv_executable
sys.path.insert(0, str(SPRITE_GEN_ROOT))
from sprite_gen.effects import interpolate as I
from sprite_gen.frames.extract import register_row_frames
from sprite_gen.gen import generate_image
from sprite_gen.spec.runio import load_request
OUT = HERE / 'tweens_v7'; SG = venv_executable('sprite-gen')
SCALES = json.load(open(HERE / 'scale_final_v3.json'))
ROWDIR = {'run_start': 'v2_stowed', 'run_stop': 'v2_stowed', 'turn': 'v2_stowed', 'slide': 'v2_stowed', 'jump': 'v2_stowed',
          'double_jump': 'v2_stowed', 'heavy_land': 'v2_stowed', 'push': 'v2_stowed', 'pulse': 'v2_stowed', 'hurt': 'v2_stowed',
          'death': 'v2_stowed', 'draw_slash': 'v4_draw', 'slash2b': 'v3_armed', 'thrust3': 'run_attacks', 'plunge': 'run_attacks',
          'stow': 'v2_armed'}
STOWED = ' Both hands are empty; the Arc Cutter stays clipped on his back.'
ARMED = ' He keeps holding the Arc Cutter by its wrapped grip in his right hand, rigid and the same size.'
JOBS = {  # name: (A, B, t, anchor, note)   A/B = 'state:i', 'run24:i', 'idle', 'armed'; ':flip' mirrors
    'x_idle_run': ('idle', 'run_start:0', .5, 'torso', STOWED + ' The very first push-off from standing: he tips forward from the upright idle, the rear knee starts to bend, the front foot just leaves the ground, the arms start to swing; clearly less stretched than frame B.'),
    'x_rs_01': ('run_start:0', 'run_start:1', .5, 'torso', STOWED),
    'x_rs_12': ('run_start:1', 'run_start:2', .5, 'torso', STOWED),
    'x_rs_2r': ('run_start:2', 'run24:0', .5, 'torso', STOWED),
    'x_stop_in': ('run24:23', 'run_stop:0', .5, 'torso', STOWED),
    'x_stop_01': ('run_stop:0', 'run_stop:1', .5, 'torso', STOWED),
    'x_stop_12': ('run_stop:1', 'run_stop:2', .5, 'torso', STOWED),
    'x_turn_in': ('run24:23', 'turn:0', .5, 'torso', STOWED),
    'x_turn_01': ('turn:0', 'turn:1', .5, 'torso', STOWED),
    'x_turn_out': ('turn:1', 'run24:0:flip', .5, 'torso', STOWED + ' He is mid-turn, swinging round from facing right to facing left.'),
    'x_slide_in': ('run24:23', 'slide:0', .5, 'torso', STOWED),
    'x_slide_34': ('slide:3', 'slide:4', .5, 'torso', STOWED),
    'x_slide_out': ('slide:4', 'idle', .5, 'torso', STOWED),
    'x_jump_12': ('jump:1', 'jump:2', .5, 'torso', STOWED),
    'x_jump_23': ('jump:2', 'jump:3', .5, 'torso', STOWED),
    'x_land_out': ('jump:4', 'idle', .5, 'heel', STOWED),
    'x_dj_01': ('double_jump:0', 'double_jump:1', .5, 'torso', STOWED),
    'x_dj_12': ('double_jump:1', 'double_jump:2', .5, 'torso', STOWED),
    'x_plunge_23': ('plunge:2', 'plunge:3', .5, 'heel', ARMED),
    'x_plunge_out': ('plunge:3', 'armed', .5, 'heel', ARMED),
    'x_heavy_out': ('heavy_land:2', 'idle', .5, 'heel', STOWED),
    'x_push_in': ('idle', 'push:0', .5, 'heel', STOWED),
    'x_push_out': ('push:3', 'idle', .5, 'heel', STOWED),
    'x_pulse_23': ('pulse:2', 'pulse:3', .5, 'heel', STOWED),
    'x_pulse_34': ('pulse:3', 'pulse:4', .5, 'heel', STOWED),
    'x_hurt_out': ('hurt:2', 'idle', .5, 'torso', STOWED),
    'x_death_01': ('death:0', 'death:1', .5, 'torso', STOWED + ' He is collapsing forward.'),
    'x_death_12': ('death:1', 'death:2', .5, 'torso', STOWED + ' He is collapsing forward.'),
    'x_death_23': ('death:2', 'death:3', .5, 'torso', STOWED + ' He is collapsing forward.'),
    'x_death_34': ('death:3', 'death:4', .5, 'torso', STOWED + ' He is collapsing forward onto the ground.'),
    'x_ds_34': ('draw_slash:3', 'draw_slash:4', .5, 'heel', ARMED),
    'x_s2b_01': ('slash2b:0', 'slash2b:1', .5, 'heel', ARMED),
    'x_s2b_12': ('slash2b:1', 'slash2b:2', .5, 'heel', ARMED),
    'x_th_34': ('thrust3:3', 'thrust3:4', .5, 'heel', ARMED),
    'x_th_45': ('thrust3:4', 'thrust3:5', .5, 'heel', ARMED),
    'x_th_5a': ('thrust3:5', 'armed', .5, 'heel', ARMED),
    'x_stow_01': ('stow:0', 'stow:1', .5, 'heel', ' He is sliding the Arc Cutter back onto the clip on his back with his right hand.'),
}


def source(spec):
    """RGBA frame (cropped) and its source scale (scale_final_v3 units)."""
    parts = spec.split(':'); flip = parts[-1] == 'flip'; parts = parts[:-1] if flip else parts
    if parts[0] == 'idle':
        im, s = Image.open(HERE.parent / 'design/identity/S1_idle_cut.png'), 0.99
    elif parts[0] == 'armed':
        im, s = Image.open(HERE.parent / 'design/identity/key_A_cut.png'), 1.0
    elif parts[0] == 'run24':
        im, s = Image.open(HERE / 'v7_run/derived/run24' / f'frame-{parts[1]}.png'), SCALES['run']
    else:
        im, s = Image.open(HERE / ROWDIR[parts[0]] / 'frames' / parts[0] / f'frame-{parts[1]}.png'), SCALES[parts[0]]
    im = im.convert('RGBA'); im = im.crop(im.getbbox())
    return (im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im), s


def pair(a_spec, b_spec, chroma):
    (a, sa), (b, sb) = source(a_spec), source(b_spec); s = min(sa, sb)
    a = a.resize((round(a.width * s / sa), round(a.height * s / sa)), Image.LANCZOS)
    b = b.resize((round(b.width * s / sb), round(b.height * s / sb)), Image.LANCZOS)
    reg = register_row_frames([a, b]); w, h = reg[0].size
    pw, ph = (w + 31) // 32 * 32, (h + 31) // 32 * 32; out = []
    for f in reg:
        c = Image.new('RGBA', (pw, ph), chroma + (255,)); c.alpha_composite(f, ((pw - w) // 2, ph - h)); out.append(c.convert('RGB'))
    return out[0], out[1], s


def make(name):
    A, Bs, t, anchor, note = JOBS[name]
    request = load_request(HERE / 'v2_stowed'); chroma = tuple(request['chroma_key']['rgb'])
    a, b, s = pair(A, Bs, chroma)
    work = Path(tempfile.mkdtemp(prefix='twx-'))
    try:
        a.save(work / 'a.png'); b.save(work / 'b.png')
        generate_image('codex', I.tween_prompt(request, t) + note, work / 'mid.png', refs=[work / 'a.png', work / 'b.png'])
        mid = Image.open(work / 'mid.png').convert('RGB')
    finally:
        shutil.rmtree(work, ignore_errors=True)
    mid = I.normalize_tween_scale(mid, a, b, chroma)
    raw = OUT / 'raw' / f'{name}.png'; mid.save(raw)
    env = dict(os.environ, PYTHONIOENCODING='utf-8', PYTHONUTF8='1')
    subprocess.run([SG, 'cutout', str(raw), '--key', 'magenta', '--out', str(OUT / f'{name}.png')], check=True, capture_output=True, env=env)
    return name, dict(a=A, b=Bs, t=t, scale=round(s, 4), anchor=anchor, note=note.strip())


if __name__ == '__main__':
    (OUT / 'raw').mkdir(parents=True, exist_ok=True)
    idx_path = OUT / 'index.json'; index = json.load(open(idx_path)) if idx_path.exists() else {}
    names = sys.argv[1:] or [n for n in JOBS if n not in index]
    with ThreadPoolExecutor(3) as ex:
        for name, entry in ex.map(make, names):
            index = json.load(open(idx_path)) if idx_path.exists() else {}
            index[name] = entry; json.dump(index, open(idx_path, 'w'), indent=1); print('done', name, flush=True)
