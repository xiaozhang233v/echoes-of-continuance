"""Generate the v2 rows: the same `gen` call gen-set makes (identity ref + layout guide) plus per-row
motion references, recorded in each run's qa-notes.md. 6 rows at a time, like gen-set's default."""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from sprite_gen_paths import venv_executable
HERE = Path(__file__).parent
SG = venv_executable('sprite-gen')
REF = HERE.parent / 'design' / 'keys'; CONCEPT = HERE.parent / 'design' / 'concepts'
MOTION = {
    'run': [REF / 'S7_run_ab.png'], 'run_b': [REF / 'S7_run_ab.png'], 'run_start': [REF / 'S7_run_ab.png'],
    'run_stop': [REF / 'S7_run_ab.png'], 'turn': [REF / 'S7_run_ab.png'],
    'crouch': [REF / 'S3_crouch.png'], 'slide': [REF / 'S4_slide_abc.png'],
    'jump': [REF / 'S5_double_jump_ab.png'], 'double_jump': [REF / 'S5_double_jump_ab.png'],
    'heavy_land': [REF / 'S6_heavy_landing.png'],
    'push': [REF / 'S9_S10_S11_stow_push_pulse.png'], 'pulse': [REF / 'S9_S10_S11_stow_push_pulse.png'],
    'hurt': [], 'death': [], 'interact': [],
    'draw_slash': [CONCEPT / 'concept_B_agile.png', REF / 'S2_arc_cutter.png'],
    'slash2': [CONCEPT / 'concept_B_agile.png', REF / 'S2_arc_cutter.png'],
    'stow': [REF / 'S9_S10_S11_stow_push_pulse.png', REF / 'S2_arc_cutter.png'],
}
JOBS = [('v2_stowed', s) for s in ['run', 'run_b', 'run_start', 'run_stop', 'turn', 'crouch', 'slide', 'jump', 'double_jump',
                                    'heavy_land', 'push', 'pulse', 'hurt', 'death', 'interact', 'draw_slash']] + \
       [('v2_armed', s) for s in ['slash2', 'stow']]
env = dict(os.environ, PYTHONIOENCODING='utf-8', PYTHONUTF8='1')


def one(job):
    run, state = job
    d = HERE / run
    out = d / 'raw' / f'{state}.png'
    if out.exists():
        return state, 'exists'
    cmd = [SG, 'gen', '--provider', 'codex', '--prompt-file', str(d / 'prompts' / f'{state}.txt'),
           '--ref', str(d / 'base-source.png'), '--ref', str(d / 'references' / 'layout-guides' / f'{state}.png')]
    for r in MOTION[state]:
        cmd += ['--ref', str(r)]
    cmd += ['--out', str(out), '--report', str(d / 'raw' / f'{state}.report.json')]
    with open(d / 'raw' / f'{state}.log', 'w', encoding='utf-8') as log:
        rc = subprocess.run(cmd, stdout=log, stderr=subprocess.STDOUT, env=env).returncode
    return state, rc


if __name__ == '__main__':
    for run in ('v2_stowed', 'v2_armed'):
        with open(HERE / run / 'qa-notes.md', 'a', encoding='utf-8') as f:
            for r, s in JOBS:
                if r == run and MOTION[s]:
                    f.write(f"- {s}: extra motion references {', '.join(p.name for p in MOTION[s])} "
                            "(attached after the identity ref and layout guide; otherwise the gen-set call)\n")
    with ThreadPoolExecutor(6) as ex:
        for state, rc in ex.map(one, JOBS):
            print(state, rc, flush=True)
