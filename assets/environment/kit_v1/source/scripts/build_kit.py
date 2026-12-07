"""Rebuild the outer-lab environment kit from raw/ and picks/*.json.

usage (from kit_v1/source, with sprite-gen's python):
    python scripts/build_kit.py [--layer present|memory|all] [--out KIT_DIR] [--jobs N]
Writes <KIT_DIR>/<layer>/*.png, <KIT_DIR>/<layer>/manifest.json and the previews. KIT_DIR defaults to
kit_v1/. Output bytes depend only on raw/ and picks/, so a rebuild is byte-identical.

Piece kinds in picks/<layer>.json:
  bay    background wall module: solid rectangle, holes filled (breach holes kept), fitted to w x bay_h
  joint  paired pilaster cut from a fitted bay's two edges, laid over every joint between bays
  strip  repeating playable tile (floor, ceiling): seam-matched cut of width w, outline on the top only
  band   repeating background tile (upper wall, girders): seam-matched cut of width w, no outline
  piece  one object; outlined unless "plane" is "background"
  sheet  a row of objects split left to right into "parts" (null skips a part)
"""
import argparse
import json
import os
import sys
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import kitlib as K  # noqa: E402
import procedural as P  # noqa: E402

SRC = os.path.dirname(HERE)
KIT = os.path.dirname(SRC)


CACHE = os.environ.get('KIT_SNAP_CACHE')        # optional dir: reuse snaps while iterating on picks


def _snap(raw):
    path = os.path.join(SRC, 'raw', raw + '.png')
    if CACHE:
        import hashlib
        key = hashlib.sha1(open(path, 'rb').read() + K.SNAP_VERSION.encode()).hexdigest()[:16]
        cp = os.path.join(CACHE, f'{raw}.{key}.png')
        if os.path.exists(cp):
            im = K.Image.open(cp)
            im.load()
            return raw, im, float(im.info['pitch'])
    try:
        img, pitch = K.snap_raw(path)
    except SystemExit as e:                     # never let a worker die silently inside the pool
        raise RuntimeError(str(e))
    if CACHE:
        from PIL import PngImagePlugin
        info = PngImagePlugin.PngInfo()
        info.add_text('pitch', repr(pitch))
        os.makedirs(CACHE, exist_ok=True)
        img.save(cp, pnginfo=info)
    return raw, img, pitch


def build_layer(layer, out_dir, jobs):
    picks = json.load(open(os.path.join(SRC, 'picks', f'{layer}.json'), encoding='utf-8'))
    prefix = picks['prefix']
    raws = sorted({p['raw'] for p in picks['pieces'] if 'raw' in p})
    with Pool(jobs) as pool:
        snapped = {r: (img, pitch) for r, img, pitch in pool.map(_snap, raws)}
    dst = os.path.join(out_dir, layer)
    os.makedirs(dst, exist_ok=True)
    built, manifest = {}, []

    twin_sizes = {}
    if layer != 'present':                       # twins take their Present piece's exact size
        pm = os.path.join(out_dir, 'present', 'manifest.json')
        for e in json.load(open(pm, encoding='utf-8'))['pieces']:
            twin_sizes[e['file'][len('env_outerlab_pre_'):-4]] = tuple(e['size'])

    def emit(name, img, p, **extra):
        twin = p.get('twin_of', name if layer != 'present' and p.get('twin', True) else None)
        fit_twin = p.get('twin_fit', p['kind'] in ('bay', 'band', 'strip'))   # modules: exact Present size
        if twin and fit_twin and twin in twin_sizes and img.size != twin_sizes[twin]:
            w, h = twin_sizes[twin]
            img = K.fit(img, w, h, rows=p.get('rows'), cols=p.get('cols'), squeeze=True,
                        anchor_y='top' if extra.get('surface_y') == 0 else 'bottom')
        if twin and twin in twin_sizes:
            extra['twin_of'] = 'env_outerlab_pre_' + twin + '.png'
        moss = picks.get('moss_cut', {})        # fewer plants on walls (lead 2026-10-27)
        if moss and p.get('moss_cut', p['kind'] in moss.get('kinds', [])):
            img = K.reduce_moss(img, moss.get('keep_bottom', 0.3), moss.get('keep_every', 4), moss.get('keep_every_bottom', 2))
        built[name] = img                        # derived pieces start from the ungraded image
        lamps = picks.get('lamp_states', {}).get('match', [])   # only real lamps get flicker states
        states = K.glow_states(img) if any(name.startswith(k) for k in lamps) else None

        def finish(im):                          # layer-wide colour grade (Present: cold, lead 2026-10-27)
            return K.cold_grade(im, picks['grade']) if 'grade' in picks else im
        if states:
            for suffix, im in zip(('_off', '_emit'), states):
                K.save_png(finish(im), os.path.join(dst, prefix + name + suffix + '.png'))
            extra['states'] = {'off': prefix + name + '_off.png', 'emit': prefix + name + '_emit.png'}
            extra['flicker'] = K.flicker_pattern(prefix + name)
        img = finish(img)
        if p.get('seal_top'):                    # a floor piece's top row is its standing line (seam audit 2026-10-28)
            img = K.seal_row(img, 0)
        fn = prefix + name + '.png'
        K.save_png(img, os.path.join(dst, fn))
        entry = {'file': fn, 'size': list(img.size), 'kind': p['kind'], 'role': p.get('role', '')}
        if 'raw' in p:
            entry['raw'] = p['raw']
            entry['pitch'] = round(snapped[p['raw']][1], 3)
        entry.update(extra)
        manifest.append(entry)

    rule = picks.get('rule')                     # surface colour rule (memory.json: look B)
    for p in picks['pieces']:
        kind = p['kind']
        cyan = p.get('cyan', False)
        if kind == 'bay':
            img = K.quantise(snapped[p['raw']][0], layer, p.get('colours', 28), cyan=cyan, background=True,
                             glow=p.get('glow', True), sat_max=p.get('sat_max'), rule=rule)
            if p.get('solid', True):
                img = K.solid_rect(img)
            img = K.fill_holes(img, keep_min=p.get('keep_holes', 0))
            img = K.fit(img, p['w'], p.get('h', picks['bay_h']), rows=p.get('rows'), cols=p.get('cols'),
                        squeeze=p.get('squeeze', False))
            emit(p['name'], img, p, plane='background', anchor=p.get('anchor', 'bottom-left on the ground line'),
                 opening=bool(p.get('keep_holes')))
        elif kind == 'joint':
            src, e = built[p['from']], p['edge']
            img = K.Image.new('RGBA', (2 * e, src.height))
            img.paste(src.crop((src.width - e, 0, src.width, src.height)), (0, 0))
            img.paste(src.crop((0, 0, e, src.height)), (e, 0))
            emit(p['name'], img, p, plane='background', anchor='centred on the joint, bottom on the ground line')
        elif kind in ('strip', 'band'):
            bg = kind == 'band'
            img = K.quantise(snapped[p['raw']][0], layer, p.get('colours', 28), cyan=cyan, background=bg,
                             glow=p.get('glow', True), sat_max=p.get('sat_max'), rule=rule)
            img = K.solid_rect(img, p.get('solid', 0.985))
            img = K.fill_holes(img)
            if 'h' in p:
                img = K.fit(img, None, p['h'], rows=p.get('rows'), anchor_y=p.get('anchor_y', 'top'),
                            squeeze=p.get('squeeze', False))
            if img.width >= p['w'] + 24:
                tile, a = K.seam_tile(img, p['w'], rows=tuple(p['match_rows']) if 'match_rows' in p else None)
            else:                                    # a twin drawn one tile long: close its own wrap instead
                tile = K.wrap_tile(img, p['w'])
            extra = {}
            if not bg:
                side = p.get('outline', 'top')
                tile = K.outline(tile, sides=side)
                extra = {'surface_y': 0} if side == 'top' else {'collision_bottom_y': tile.height - 1}
            emit(p['name'], tile, p, plane='background' if bg else 'playable', repeat='x', **extra)
        elif kind == 'sky':
            img = P.sky(p['w'], p['h'], [tuple(c) for c in p['palette']], p['seed'], p.get('horizon', 0.78),
                        p.get('cloud', 0.32))
            emit(p['name'], img, p, plane='background', repeat='x', parallax=p.get('parallax'))
        elif kind == 'arrange':
            pieces = [built[n] for n in p['from']]
            if 'fog_amount' in p:
                pieces = [P.fog_toward(q, p['fog'], p['fog_amount']) for q in pieces]
            img = P.arrange_strip(pieces, p['w'], p['h'], p['ground'], p['seed'], tuple(p.get('gap', (6, 40))),
                                  fog=p.get('fog'), fog_h=p.get('fog_h', 0))
            emit(p['name'], img, p, plane='background', repeat='x', parallax=p.get('parallax'))
        elif kind == 'light_pool':
            img = P.light_pool(p['r'], p['colour'], p.get('strength', 0.3), p.get('squash', 1.0))
            emit(p['name'], img, p, plane='light', blend='add', anchor='centre on the light source')
        elif kind == 'light_shaft':
            img = P.light_shaft(p['top_w'], p['bottom_w'], p['height'], p['slant'], p['colour'],
                                tuple(p.get('alphas', (26, 18, 12))))
            emit(p['name'], img, p, plane='light', blend='add', anchor='top edge at the opening')
        elif kind == 'silhouette':
            img = P.silhouette(built[p['from']], tuple(p.get('colour', (10, 9, 8))))
            emit(p['name'], img, p, plane='foreground')
        elif kind == 'derive':                   # a variant fitted from a piece built above
            src = built[p['from']]
            if p.get('flip'):
                src = src.transpose(K.Image.FLIP_LEFT_RIGHT)
            img = K.fit(src, p.get('w'), p.get('h'), rows=p.get('rows'), cols=p.get('cols'),
                        squeeze=p.get('squeeze', True))
            emit(p['name'], img, p, plane=p.get('plane', 'background'),
                 **({'anchor': p['anchor']} if 'anchor' in p else {}))
        elif kind == 'fill':
            img = K.Image.new('RGBA', (p['w'], p['h']), tuple(p['colour']) + (255,))
            emit(p['name'], img, p, plane='playable', repeat='xy')
        elif kind == 'piece':
            bg = p.get('plane') == 'background'
            img = K.quantise(snapped[p['raw']][0], layer, p.get('colours', 28), cyan=cyan, background=bg,
                             glow=p.get('glow', True), sat_max=p.get('sat_max'), rule=rule)
            img = K.despeckle(img)
            if not bg:
                img = K.outline(img)
            emit(p['name'], img, p, plane='background' if bg else 'playable')
        elif kind == 'sheet':
            bg = p.get('plane') == 'background'
            img = K.quantise(snapped[p['raw']][0], layer, p.get('colours', 32), cyan=cyan, background=bg,
                             glow=p.get('glow', True), sat_max=p.get('sat_max'), rule=rule)
            parts = K.split_parts(img, p.get('min_px', 60), p.get('join', 2))
            if 'merge' in p:                         # parts the split cut apart that belong together
                for i, j in p['merge']:
                    (xa, ya, A), (xb, yb, B) = parts[i - 1], parts[j - 1]
                    x0, y0 = min(xa, xb), min(ya, yb)
                    x1, y1 = max(xa + A.width, xb + B.width), max(ya + A.height, yb + B.height)
                    M = K.Image.new('RGBA', (x1 - x0, y1 - y0))
                    M.alpha_composite(A, (xa - x0, ya - y0)); M.alpha_composite(B, (xb - x0, yb - y0))
                    parts[i - 1] = (x0, y0, M); parts[j - 1] = None
                parts = [q for q in parts if q is not None]
            names = p['parts']
            if len(parts) != len(names):
                raise SystemExit(f"{p['raw']}: {len(parts)} parts found, picks lists {len(names)}: "
                                 f"{[q.size for _, _, q in parts]}")
            for (x, y, part), sub in zip(parts, names):
                if sub is None:
                    continue
                if isinstance(sub, str):
                    sub = {'name': sub}
                q = dict(p, **sub)
                q.pop('parts', None)
                part = K.despeckle(part)
                if 'h' in q or 'w' in q:
                    part = K.fit(part, q.get('w'), q.get('h'), rows=q.get('rows'), cols=q.get('cols'),
                                 anchor_y=q.get('anchor_y', 'bottom'), squeeze=q.get('squeeze', False),
                                 step=q.get('step'))
                plane = q.get('plane', 'playable')
                if plane == 'background' and not bg:     # mixed sheet: haze only the background parts
                    part = K.haze(part, layer, rule)
                side = q.get('outline', 'all' if plane == 'playable' else None)
                if side:
                    part = K.outline(part, sides=side)
                if 'match_h' in q:                       # same depth as a floor tile it sits beside
                    part = K.fit(part, None, built[q['match_h']].height, rows=q.get('rows'), anchor_y='top')
                emit(q['name'], part, q, plane=plane, **({'anchor': q['anchor']} if 'anchor' in q else {}))
        else:
            raise SystemExit(f'unknown kind {kind}')
    with open(os.path.join(dst, 'manifest.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump({'layer': layer, 'canvas': [1280, 720], 'texel': '1 art px = 1 canvas px',
                   'elias_px': 120, 'pieces': manifest}, fh, indent=1, ensure_ascii=False)
        fh.write('\n')
    made = {'manifest.json'} | {e['file'] for e in manifest} | {v for e in manifest for v in e.get('states', {}).values()}
    stale = sorted(set(os.listdir(dst)) - made)
    if stale:                                    # observation only: the build never deletes
        print(f'{layer}: {len(stale)} files in {dst} were not produced by this build: {stale[:8]}')
    print(f'{layer}: {len(manifest)} files -> {dst}')
    return built


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--layer', default='all', choices=('present', 'memory', 'all'))
    ap.add_argument('--out', default=KIT)
    ap.add_argument('--jobs', type=int, default=6)
    ap.add_argument('--no-previews', action='store_true')
    a = ap.parse_args()
    layers = ['present', 'memory'] if a.layer == 'all' else [a.layer]
    layers = [l for l in layers if os.path.exists(os.path.join(SRC, 'picks', f'{l}.json'))]
    for l in layers:
        build_layer(l, a.out, a.jobs)
    if not a.no_previews:
        import compose_frame
        compose_frame.all_previews(a.out)
    write_readme(a.out)


PLANE_LABELS = {'background': 'background', 'playable': 'walkable/collidable/interactive', 'decal': 'floor decal', 'light': 'light (additive)',
            'foreground': 'foreground silhouette'}


def write_readme(out_dir):
    """readme.md = the template with one piece table per layer, generated from the manifests."""
    tables = []
    for layer, title in (('present', 'Present `present/`'), ('memory', 'Memory `memory/`')):
        mp = os.path.join(out_dir, layer, 'manifest.json')
        if not os.path.exists(mp):
            continue
        man = json.load(open(mp, encoding='utf-8'))
        rows = [f'### {title} ({len(man["pieces"])} files)', '', '| File | Size | Plane | Use |', '|---|---|---|---|']
        for e in man['pieces']:
            plane = PLANE_LABELS.get(e.get('plane', ''), e.get('plane', ''))
            if e.get('repeat'):
                plane += ', tiles horizontally' if e['repeat'] == 'x' else ', tiles on both axes'
            if e.get('opening'):
                plane += ', transparent opening'
            if e.get('states'):
                plane += ', with `_off` / `_emit` flicker states'
            role = e.get('role') or ''
            rows.append(f"| `{e['file']}` | {e['size'][0]}×{e['size'][1]} | {plane} | {role} |")
        tables.append('\n'.join(rows))
    tpl = open(os.path.join(SRC, 'readme_template.md'), encoding='utf-8').read()
    with open(os.path.join(out_dir, 'readme.md'), 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(tpl.replace('{{TABLES}}', '\n\n'.join(tables)))


if __name__ == '__main__':
    main()
