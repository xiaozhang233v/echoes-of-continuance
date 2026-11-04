"""Run v6: the gen-set call (identity ref + layout guide) plus the 8-key stick-figure pose guide as motion reference.
Two takes in parallel; recorded in qa-notes.md."""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from sprite_gen_paths import venv_executable
HERE = Path(__file__).parent; D = HERE / 'v6_run'
SG = venv_executable('sprite-gen')
env = dict(os.environ, PYTHONIOENCODING='utf-8', PYTHONUTF8='1')

def take(label):
    out = D / 'raw' / f'run_{label}.png'
    cmd = [SG, 'gen', '--provider', 'codex', '--prompt-file', str(D / 'prompts' / 'run.txt'),
           '--ref', str(D / 'base-source.png'), '--ref', str(D / 'references' / 'layout-guides' / 'run.png'),
           '--ref', str(D / 'references' / 'pose_guide_keys.png'),
           '--out', str(out), '--report', str(D / 'raw' / f'run_{label}.report.json')]
    with open(D / 'raw' / f'run_{label}.log', 'w', encoding='utf-8') as log:
        return label, subprocess.run(cmd, stdout=log, stderr=subprocess.STDOUT, env=env).returncode

if __name__ == '__main__':
    (D / 'raw').mkdir(exist_ok=True)
    labels = sys.argv[1:] or ['a', 'b']
    with open(D / 'qa-notes.md', 'a', encoding='utf-8') as f:
        f.write(f"- run: extra motion reference references/pose_guide_keys.png (stick-figure sprint, gait_guide.py: pendulum arm swing, "
                f"IK stance legs); takes {', '.join(labels)}; otherwise the gen-set call\n")
    with ThreadPoolExecutor(len(labels)) as ex:
        for label, rc in ex.map(take, labels):
            print(label, rc, flush=True)
