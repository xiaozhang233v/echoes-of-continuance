"""Look B Memory twins (lead 2026-10-27: "B working laboratory (neutral gray and off-white)"): derive the piece prompts and the job list.

usage: python scripts/make_memb_jobs.py N_CANDIDATES OUT_JOBS [RAW ...]     (run from kit_v1/source)

Every raw that picks/memory.json builds from has a job line in picks/jobs_mem_*.txt. For each one this
writes N job lines named memb_<base>_<k> with the same twin board, the look B header
(0_common_memory_b*.txt) and refs/style_memb_board.png as the look reference. The piece prompts are
copied from mem2_* / mem_only_* to memb_* with the blue wording and the haze removed, so the piece
descriptions stay the ones the v2 twins were made from. RAW limits the list to those picks raws.
"""
import glob
import json
import re
import sys
from pathlib import Path

PROMPTS = Path('prompts')
STYLE = 'refs/style_memb_board.png'
HEADERS = {'0_common_memory_v2.txt': '0_common_memory_b.txt', '0_common_memory_new.txt': '0_common_memory_b_new.txt'}
# Ordered: longer phrases first.
WORDING = [
    ('In use: painted concrete wall panels in light cool grey', 'In use: painted concrete wall panels in off-white and light grey'),
    ('a small fire-extinguisher cabinet or a wall-mounted first-aid box on one panel, ', 'nothing added that image 2 does not have, '),
    ('no dark outline, lower contrast and slightly darker than a foreground piece',
     'no dark outline, slightly darker than a foreground piece but as crisp as image 3'),
    ('a steady soft daylight-white glow', 'a steady neutral white light that lights a soft pool on the wall right below it'),
    ('value-compressed cool grey-blue', 'neutral cool grey, crisp, a little lighter than the near pieces'),
    ('seen very far away through light haze', 'seen very far away in clear daylight'),
    ('cool grey-blue, low contrast', 'neutral cool grey, crisp and clear'),
    ('no dark outline, low contrast', 'no dark outline'),
    ('dark blue-grey', 'dark charcoal'),
    ('pale grey-blue', 'pale neutral grey'),
    ('dim grey-blue', 'dim grey'),
    ('painted grey-blue', 'painted mid grey'),
    ('grey-blue', 'grey'),
    ('blue-grey', 'grey'),
]


def convert(text):
    for old, new in WORDING:
        text = text.replace(old, new)
    left = re.findall(r'[a-z-]*blue[a-z-]*|haze|low contrast', text)
    if left:
        raise SystemExit(f'wording left to convert: {left}')
    return text


def piece_prompt(name):
    if name in HEADERS:
        return HEADERS[name]
    new = re.sub(r'^mem2_', 'memb_', re.sub(r'^mem_only_', 'memb_only_', name))
    if new == name:
        raise SystemExit(f'no look B name for prompt {name}')
    src = (PROMPTS / name).read_text(encoding='utf-8')
    (PROMPTS / new).write_text(convert(src), encoding='utf-8', newline='\n')
    return new


def main(n, out, only):
    jobs = {}
    for f in sorted(glob.glob('picks/jobs_mem_*.txt')):
        for line in open(f, encoding='utf-8'):
            line = line.strip()
            if line and not line.startswith('#'):
                name, prompts, refs = line.split('|')
                jobs[name] = (prompts.split(','), [r for r in refs.split(',') if r])
    picks = json.load(open('picks/memory.json', encoding='utf-8'))
    raws = sorted({p['raw'] for p in picks['pieces'] if 'raw' in p})
    if only:
        raws = [r for r in raws if r in only]
    lines = ['# Look B Memory twins (lead 2026-10-27): ' + f'{n} candidates per sheet, from make_memb_jobs.py']
    for raw in raws:
        prompts, refs = jobs[raw]
        base = re.sub(r'_\d+$', '', raw)
        base = 'memb_' + base[len('mem_'):]
        prompts = [piece_prompt(p) for p in prompts]
        refs = [STYLE if r == 'refs/style_mem_board.png' else r for r in refs]
        if STYLE not in refs:
            refs.append(STYLE)
        for k in range(1, n + 1):
            lines.append(f"{base}_{k}|{','.join(prompts)}|{','.join(refs)}")
    Path(out).write_text('\n'.join(lines) + '\n', encoding='utf-8', newline='\n')
    print(f'{out}: {len(lines) - 1} jobs for {len(raws)} sheets')


if __name__ == '__main__':
    main(int(sys.argv[1]), sys.argv[2], set(sys.argv[3:]))
