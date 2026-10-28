"""Observation helper: for every sheet in picks/<layer>.json, snap its raw (and the other candidates of the
same job) and print how many parts each one splits into against how many the picks list. Prints facts only.

usage: python check_parts.py memory [--candidates 1,2]
"""
import json
import os
import sys
from multiprocessing import Pool

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kitlib as K  # noqa: E402

SRC = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def count(args):
    raw, layer, cyan, min_px, join = args
    path = os.path.join(SRC, 'raw', raw + '.png')
    if not os.path.exists(path):
        return raw, None, None
    try:
        snap, _ = K.snap_raw(path)
    except Exception as e:                      # report and keep going
        return raw, 'error: ' + str(e), None
    img = K.quantise(snap, layer, 32, cyan=cyan)
    parts = K.split_parts(img, min_px, join)
    return raw, len(parts), [p.size for _, _, p in parts]


def main():
    layer = sys.argv[1]
    cands = sys.argv[sys.argv.index('--candidates') + 1].split(',') if '--candidates' in sys.argv else ['1', '2']
    picks = json.load(open(os.path.join(SRC, 'picks', f'{layer}.json'), encoding='utf-8'))
    jobs, want = [], {}
    for p in picks['pieces']:
        if p['kind'] != 'sheet':
            continue
        base = p['raw'].rsplit('_', 1)[0]
        for c in cands:
            raw = f'{base}_{c}'
            want[raw] = len(p['parts'])
            jobs.append((raw, layer, p.get('cyan', False), p.get('min_px', 60), p.get('join', 2)))
    with Pool(6) as pool:
        for raw, n, sizes in pool.map(count, jobs):
            if n is None:
                continue
            flag = 'ok' if n == want[raw] else f'MISMATCH (picks lists {want[raw]})'
            print(f'{raw}: {n} parts {flag} {sizes}')


if __name__ == '__main__':
    main()
