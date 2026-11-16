"""Offline move preview. Run sprite-gen's Python -B; writes only beside this file.

Reuse combo's component extraction, head template,
grounded head warp and exact build_all combo sampler without its mkdir side effect.
Attach the unchanged idle weapon at the editable positions in back_track.json.
--check-back rechecks saved frames without writing any files.
"""
import ast
import hashlib
import json
import math
import os
import sys
from pathlib import Path
from types import SimpleNamespace

os.environ['ELIAS_BH'] = '120'
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
SOURCE = HERE.parent
ROOT = HERE.parents[4]
sys.path[:0] = [str(SOURCE / 'final_combo'), str(SOURCE)]
import numpy as np
from PIL import Image, ImageDraw
import normalize_combo as norm
import head_path as hp

DENSITY = norm.K * json.loads((SOURCE / 'scale_final_v3.json').read_text())['stow']
SIZE = tuple(math.ceil(v * DENSITY) for v in (200, 175))
ROWS = [('body/raw/run_start_body_c1.png', ['rs1','rs2','rs3']),
        ('v3/raw/stop_small_body_c2.png', ['st1','st2','st3']),
        ('v3/raw/leap_arms_body_c1.png', ['j1','j2','j3','j4',None,'j6']),
        ('v4/raw/fall_fix_body_c1.png', [None,'j5',None]),
        ('v4/raw/dj_push_body_c2.png', [None,'d1','d2','d3'])]
# Reviewed in the 2048-wide raw images. Head ROI, shoulder, hip, scapula, ankle.
MARKS = {
 'rs1': [(370,54,473,152),(359,191),(365,325),(327,184),570],
 'rs2': [(1030,72,1132,173),(1009,199),(1005,323),(966,187),570],
 'rs3': [(1695,86,1798,189),(1669,210),(1660,327),(1628,199),570],
 'st1': [(298,68,410,175),(300,214),(365,355),(264,194),606],
 'st2': [(960,48,1074,153),(951,196),(1006,338),(916,177),608],
 'st3': [(1635,30,1744,141),(1627,184),(1660,328),(1593,166),610],
 'j1': [(213,272,282,338),(178,345),(151,426),(143,333),527],
 'j2': [(510,173,577,238),(500,259),(485,341),(466,248),530],
 'j3': [(852,150,922,219),(846,241),(826,337),(808,226),443],
 'j4': [(1182,126,1249,192),(1167,220),(1177,308),(1135,207),393],
 'j5': [(1030,109,1137,210),(1003,249),(1018,367),(967,227),590],
 'j6': [(1879,272,1949,342),(1859,364),(1828,431),(1822,349),525],
 'd1': [(772,158,868,255),(735,271),(715,347),(701,252),463],
 'd2': [(1271,96,1360,184),(1244,216),(1237,329),(1204,198),568],
 'd3': [(1794,109,1883,203),(1783,234),(1766,344),(1743,215),499],
}
GROUND_IDS = ['rs1','rs2','rs3','st1','st2','st3','j1','j6']
# Protect hanging hands from the head_path leg-row warp (2048-wide artwork).
HANDS = {
 'rs1': [[(339,326),(375,329),(397,382),(387,414),(350,409),(332,359)],
         [(434,343),(459,344),(480,381),(477,417),(442,414),(429,382)]],
 'rs2': [[(956,309),(1006,307),(1026,358),(1009,382),(970,373)],
         [(1083,313),(1111,313),(1141,334),(1133,363),(1108,369),(1084,349)]],
 'rs3': [[(1636,312),(1670,310),(1711,345),(1701,374),(1675,385),(1637,352)]],
 'st1': [[(247,344),(293,343),(332,410),(315,449),(258,440)],
         [(423,329),(458,327),(492,372),(476,398),(437,381)]],
 'st2': [[(895,328),(946,329),(974,389),(959,431),(909,426)],
         [(1041,323),(1079,321),(1114,374),(1107,422),(1074,421)]],
 'st3': [[(1589,322),(1633,321),(1661,381),(1643,420),(1597,414)],
         [(1728,310),(1754,312),(1779,363),(1776,408),(1741,407)]],
 'j6': [[(1840,406),(1872,417),(1903,442),(1899,471),(1856,467),(1830,435)],
        [(1923,417),(1950,423),(1981,442),(1977,466),(1944,465),(1923,445)]],
}


def cross_morphology(mask, structure, *, erosion=False):
    """Exact single-iteration 4-neighbour operation used by the existing sampler.

    The local Python has Pillow/numpy but no scipy. No install/network needed.
    This deliberately supports only the sampler's 3x3 cross with zero borders.
    """
    assert np.array_equal(structure, [[0,1,0],[1,1,1],[0,1,0]])
    padded = np.pad(mask.astype(bool),1)
    neighbours = [padded[1:-1,1:-1],padded[:-2,1:-1],padded[2:,1:-1],
                  padded[1:-1,:-2],padded[1:-1,2:]]
    return (np.logical_and if erosion else np.logical_or).reduce(neighbours)


def cross_structure(rank, connectivity):
    assert (rank,connectivity) == (2,1)
    return np.array([[0,1,0],[1,1,1],[0,1,0]],dtype=bool)


ndimage = SimpleNamespace(generate_binary_structure=cross_structure,
                          binary_dilation=cross_morphology,
                          binary_erosion=lambda a,s:cross_morphology(a,s,erosion=True))


def source_functions(path, names, scope):
    tree = ast.parse(path.read_text(encoding='utf-8'))
    selected = [node for node in tree.body if isinstance(node,ast.FunctionDef) and node.name in names]
    assert len(selected) == len(names)
    exec(compile(ast.Module(body=selected,type_ignores=[]),str(path),'exec'),scope)
    return scope


_pixel_scope = source_functions(SOURCE/'pix_rows.py',{'cyan_mask','down','pixel'},
                                dict(np=np,Image=Image,ndimage=ndimage,OUTLINE=(24,22,21),CYAN=(120,236,255)))
PR = SimpleNamespace(**{k:_pixel_scope[k] for k in ('cyan_mask','down','pixel','OUTLINE','CYAN')})


def write_json(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')


def load_sampler():
    path = SOURCE / 'build_all.py'
    names = {'combo_clean', 'combo_pixel', 'combo_point'}
    scope = dict(np=np, Image=Image, ndimage=ndimage, PR=PR, COMBO_DENSITY=DENSITY)
    return source_functions(path,names,scope)


def split_rows(rows=None, marks=None, output_dir=None):
    bodies, records, audit = {}, [], {}
    for filename, ids in ROWS if rows is None else rows:
        count = len(ids)
        src = Image.open(HERE / filename).convert('RGBA')
        a = np.array(src)
        rgb = a[..., :3].astype(int)
        key = (np.minimum(rgb[..., 0], rgb[..., 2])-rgb[..., 1] > 60) & (rgb[..., 0] > 100) & (rgb[..., 2] > 100)
        a[key] = 0
        cut = Image.fromarray(a)
        components = norm.connected_components(cut)
        large = sorted([c for c in components if c['area'] > 1000], key=lambda c: c['center_x'])
        assert len(large) == count, (filename, len(large))
        groups = [[c] for c in large]
        for c in components:
            if c['area'] > 1000:
                continue
            x0,y0,x1,y1 = c['bbox']
            distances = [math.hypot(max(b['bbox'][0]-x1,x0-b['bbox'][2],0),
                                    max(b['bbox'][1]-y1,y0-b['bbox'][3],0)) for b in large]
            groups[int(np.argmin(distances))].append(c)
        assert sum(c['area'] for g in groups for c in g) == np.count_nonzero(a[..., 3])
        ratio = src.width / 2048
        audit[filename] = dict(components=count, foreground_pixels=int(np.count_nonzero(a[..., 3])))
        for i, group in enumerate(groups, 1):
            fid = ids[i-1]
            if fid is None:
                continue
            origin = [min(c['bbox'][j] for c in group) for j in (0,1)]
            body = norm.component_group_image(cut, group, padding=0)
            body.save((HERE / 'body/frames' if output_dir is None else output_dir) / f'{fid}.png')
            bodies[fid] = body
            roi, shoulder, hip, anchor, ankle = (MARKS if marks is None else marks)[fid]
            local = lambda p: [v*ratio-origin[j%2] for j,v in enumerate(p)]
            records.append(dict(id=fid, source=filename, source_frame=i,
                                body_crop_origin=origin, head_roi=local(roi), shoulder=local(shoulder), hip=local(hip),
                                anchor=local(anchor), ankle_y_px=ankle*ratio-origin[1],
                                upper_body_polygons=[local([v for pt in polygon for v in pt]) for polygon in HANDS.get(fid,[])],
                                layer='behind', angle_degrees=0, scale=1.0))
    return bodies, records, audit


def calibrate(bodies, records, output_dir=None):
    manifest = json.loads((ROOT/'game/assets/characters/elias/manifest.json').read_text(encoding='utf-8'))
    clip = manifest['clips']['idle']
    w,h = clip['frame_size']
    idle = Image.open(ROOT/'game/assets/characters/elias'/clip['sheet']).convert('RGBA').crop((0,0,w,h))
    templates = hp.templates(norm)
    ref = norm.head_match(idle.resize((w*8,h*8),Image.Resampling.NEAREST),
                          [v*8 for v in (108,13,129,33)],templates,8/norm.K)
    target = ref['scale']/8*DENSITY
    results = {}
    for record in records:
        fid, roi = record['id'], record['head_roi']
        before = norm.head_match(bodies[fid],roi,templates,(roi[3]-roi[1])/190)
        factor = target/before['scale']
        for attempt in range(4):
            scaled = norm.resize_uniform(bodies[fid],factor)
            after = norm.head_match(scaled,[v*factor for v in roi],templates,target)
            error = (after['scale']/target-1)*100
            if abs(error) <= 2:
                break
            factor *= target/after['scale']
        assert abs(error) <= 2, (fid,error)
        results[fid] = dict(factor=factor,head_before=before,head_after=after,head_error_pct=error)
        scaled.save((HERE/'normalized' if output_dir is None else output_dir)/f'{fid}.png')
        print(f'{fid}: scale={factor:.5f}; head error={error:+.2f}%',flush=True)
    return results, dict(clip='idle',roi=[108,13,129,33],match=ref,target_scale=target)


def component_count(mask):
    """Eight-connected silhouette components, including single-pixel fragments."""
    ys, xs = np.nonzero(mask)
    if not len(xs):
        return 0
    # A zero border avoids row-wrap adjacency without special neighbour cases.
    crop = np.pad(mask[ys.min():ys.max()+1, xs.min():xs.max()+1], 1)
    width = crop.shape[1]
    remaining = set(np.flatnonzero(crop).tolist())
    steps = (-width-1, -width, -width+1, -1, 1, width-1, width, width+1)
    count = 0
    while remaining:
        count += 1
        stack = [remaining.pop()]
        while stack:
            current = stack.pop()
            for step in steps:
                neighbour = current + step
                if neighbour in remaining:
                    remaining.remove(neighbour)
                    stack.append(neighbour)
    return count


def place_back_tool(master, body, record, at, *, allow_scarf_split=False, labels=None):
    """Translate the original pixels behind the body using the fixed table."""
    at = tuple(at)
    assert len(at) == 2 and all(isinstance(v, int) for v in at)
    tool = Image.new('RGBA', body.size)
    tool.alpha_composite(master, at)
    tool_mask = np.asarray(tool)[..., 3] > 0
    body_mask = np.asarray(body)[..., 3] > 0
    assert set(np.unique(np.asarray(body)[..., 3])) == {0, 255}
    assert tool_mask.sum() == (np.asarray(master)[..., 3] > 0).sum(), 'Clipped weapon'
    overlap = tool_mask & body_mask
    lower = overlap.copy()
    lower[:at[1] + master.height // 2] = False
    exposed = tool_mask & ~body_mask
    check = dict(components=component_count(tool_mask),
                 visible_components=component_count(exposed),
                 overlap_pixels=int(overlap.sum()),
                 lower_half_overlap_pixels=int(lower.sum()),
                 visible_pixels=int(exposed.sum()))
    output = Image.alpha_composite(tool, body)
    assert np.array_equal(np.asarray(output)[body_mask], np.asarray(body)[body_mask]), 'Character pixels changed'
    assert np.array_equal(np.asarray(output)[exposed], np.asarray(tool)[exposed]), 'Weapon pixels changed'
    baseline = record.get('body_pixel_sha256')
    body_sha = hashlib.sha256(body.tobytes()).hexdigest()
    if baseline:
        assert baseline == body_sha, 'Body tone or pose changed'
    cut_end = tool_mask.copy()
    cut_end[:at[1] + master.height - 2] = False
    check.update(tool_pixels=int(tool_mask.sum()),
                 at_least_half_visible=bool(exposed.sum() * 2 >= tool_mask.sum()),
                 output_components=component_count(np.asarray(output)[..., 3] > 0),
                 exposed_cut_end_pixels=int((cut_end & ~body_mask).sum()))
    visible_connected = check['visible_components'] == 1
    if allow_scarf_split:
        scarf = tool_mask & (labels == 4)
        check['scarf_occluded_pixels'] = int(scarf.sum())
        visible_connected = check['visible_components'] <= 1 or (
            check['visible_components'] == 2 and scarf.any()
            and component_count(exposed | scarf) == 1)
    check['failures'] = [name for name, passed in {
        'single_weapon_component': check['components'] == 1,
        'visible_components_with_scarf' if allow_scarf_split else 'single_visible_component': visible_connected,
        'overlap_at_least_6': check['overlap_pixels'] >= 6,
        'lower_overlap_at_least_6': check['lower_half_overlap_pixels'] >= 6,
        'connected_to_body': check['output_components'] == 1,
        'cut_end_hidden': check['exposed_cut_end_pixels'] == 0,
    }.items() if not passed]
    record.update(pixel_tool=dict(top_left=list(at), angle_degrees=0, scale=1, layer='behind'),
                  visibility=check,
                  body_pixel_sha256=body_sha)
    print(f"{record['id']}: pixel weapon at {at}; overlap={check['overlap_pixels']}, "
          f"lower={check['lower_half_overlap_pixels']}, visible={check['visible_pixels']}", flush=True)
    # Visibility fraction is reported only; all other attachment checks remain mandatory.
    assert check['components'] == 1 and visible_connected, (record['id'], check)
    assert check['overlap_pixels'] >= 6 and check['lower_half_overlap_pixels'] >= 6, (record['id'], check)
    assert component_count(np.asarray(output)[..., 3] > 0) == 1, record['id']
    assert check['exposed_cut_end_pixels'] == 0, (record['id'], 'Cut end exposed', check)
    return output


def main():
    for name in ('body/frames','normalized','composed','pixel'):
        (HERE/name).mkdir(parents=True,exist_ok=True)
    norm.self_check()
    hp.self_check()
    seed = np.zeros((5,5),dtype=bool)
    seed[2,2] = True
    grown = cross_morphology(seed,cross_structure(2,1))
    assert grown.sum() == 5
    assert np.array_equal(cross_morphology(grown,cross_structure(2,1),erosion=True),seed)
    assert component_count(np.eye(3,dtype=bool)) == 1
    assert component_count(np.array([[1,0,1]],dtype=bool)) == 2
    assert component_count(np.zeros((3,3),dtype=bool)) == 0
    bodies, records, split_audit = split_rows()
    track_path = HERE/'back_track.json'
    previous = json.loads(track_path.read_text(encoding='utf-8')) if track_path.exists() else {}
    if previous:
        old_frames = {r['id']:r for r in previous['frames']}
        # Reviewed local annotations are editable; derived fields are regenerated.
        for record in records:
            old = old_frames.get(record['id'])
            if not old or old['source'] != record['source']:
                continue
            for key in ('head_roi','shoulder','hip','anchor','ankle_y_px','layer','scale'):
                record[key] = old[key]
            record['body_pixel_sha256'] = old['body_pixel_sha256']
    paths = [HERE/name for name,_ in ROWS]
    paths += [SOURCE/'build_all.py', SOURCE/'pix_rows.py', SOURCE/'final_air/pal_v6.png',
              SOURCE.parent/'design/identity/key_A_cut.png',SOURCE.parent/'design/identity/S1_idle_cut.png',
              ROOT/'game/assets/characters/elias/manifest.json',
              ROOT/'game/assets/characters/elias/sprites/char_elias_idle.png',
              ROOT/'game/assets/characters/elias/sprites/char_elias_run.png']
    hashes = {p:hashlib.sha256(p.read_bytes()).hexdigest() for p in paths}
    # Matching is deterministic and moderately expensive; cache by artwork + annotations.
    cache_path = HERE/'move_scale.json'
    signature = hashlib.sha256(json.dumps(['v4-push',list(hashes.values()),[r['head_roi'] for r in records]]).encode()).hexdigest()
    cache = json.loads(cache_path.read_text(encoding='utf-8')) if cache_path.exists() else {}
    if cache.get('signature') == signature:
        calibration, reference = cache['frames'],cache['reference']
    else:
        calibration, reference = calibrate(bodies,records)
        write_json(cache_path,dict(signature=signature,reference=reference,frames=calibration))
    positions = previous['back_tool_positions']
    assert set(positions) == {r['id'] for r in records}
    track = dict(version=6,source_px_per_art_px=DENSITY,output_size_px=list(SIZE),pixel_size=[200,175],
                 pixel_pivot=[100,158],coordinates='body annotations: unscaled crop pixels; back_tool_positions: native 120 px frame coordinates',
                 back_tool_positions=positions,
                 frames=records,split=split_audit,head_reference=reference)
    if not previous or '--normalize-only' in sys.argv:
        write_json(track_path,track)
    if '--normalize-only' in sys.argv:
        return
    metadata = json.loads((HERE/'back_tool_pixel_mask.json').read_text(encoding='utf-8'))
    master = Image.open(HERE/'back_tool_pixel.png').convert('RGBA')
    from tone_correct import idle_reference
    idle = idle_reference()[0]
    assert component_count(np.asarray(master)[..., 3] > 0) == 1
    track['weapon_reference'] = dict(idle_visible_pixels=metadata['opaque_pixels'],
                                    method='Exact manually masked idle frame-0 pixels, after body sampling.')
    track['master'] = dict(path='back_tool_pixel.png',
                           per_frame_scale=1, art_height_px=120,
                           sha256=metadata['sha256'])
    track['composition'] = 'Original weapon pixels at back_tool_positions, angle 0, scale 1, behind unchanged sampled body; composed/ is an unused historical HD archive.'
    sampler = load_sampler()
    import detail_compare as detail
    final_sampler = detail.sampler('area_sharp')
    from tone_correct import apply_body
    track['detail_sampling'] = dict(method='area_sharp',parameters=detail.PARAMETERS['area_sharp'],
                                   comparison='v4/detail-metrics.json',alpha_and_cyan_unchanged=True)
    track['tone_correction'] = dict(method='Per-material monotone palette mapping to idle frame 0',
                                   stage='After body palette sampling, before native weapon attachment',
                                   report='tone-report.md', source='tone_correct.py')
    palette = Image.open(SOURCE/'final_air/pal_v6.png')
    config_path = HERE/'head_path.json'
    config = json.loads(config_path.read_text(encoding='utf-8')) if config_path.exists() else dict(max_dy_art_px=5,frames=[])
    assert config['max_dy_art_px'] == 5
    changes = {r['id']:r for r in config['frames']}
    if config.get('version') not in (3,4):
        changes = {fid:r for fid,r in changes.items() if fid.startswith('rs')}
    config['version'] = 4
    head_rows = []
    for record in records:
        fid = record['id']
        factor = calibration[fid]['factor']
        scaled = norm.resize_uniform(bodies[fid],factor)
        sole = int(np.nonzero(np.asarray(scaled)[...,3] > 127)[0].max())
        offset = [round(100*DENSITY-record['hip'][0]*factor),round(158*DENSITY)-1-sole]
        layer = Image.new('RGBA',SIZE)
        layer.alpha_composite(scaled,tuple(offset))
        match = calibration[fid]['head_after']
        head_y = match['box'][1]+match['box'][3]/2 if match else (record['head_roi'][1]+record['head_roi'][3])/2*factor
        before = (head_y+offset[1])/DENSITY
        change = None
        if fid in GROUND_IDS:
            target = before - (3 if fid == 'st1' else 2 if fid == 'st2' else 4 if fid in ('j1','j6') else 0)
            frame = changes.get(fid,dict(id=fid,target_center_y_art_px=target))
            frame['hip_y_px'] = round(record['hip'][1]*factor+offset[1])
            frame['ankle_y_px'] = round(record['ankle_y_px']*factor+offset[1])
            frame['upper_body_polygons_px'] = [
                [[round(p[i]*factor+offset[0]),round(p[i+1]*factor+offset[1])] for i in range(0,len(p),2)]
                for p in record['upper_body_polygons']]
            change = hp.adjustment(frame,dict(center_y_art_px=before),DENSITY)
            layer = hp.warp_body(layer,change)
            changes[fid] = frame
        dy = change['dy_px'] if change else 0
        assert abs(dy/DENSITY) <= 5
        if fid not in GROUND_IDS:
            baseline = Image.new('RGBA',SIZE)
            baseline.alpha_composite(scaled,tuple(offset))
            assert layer.tobytes() == baseline.tobytes(), 'Air legs changed'
        assert record['layer'] == 'behind' and record['scale'] == 1
        assert record['angle_degrees'] == 0
        # Keep the existing body sampler and registration. A transparent tool
        # preserves its outside rim; tool=None would treat the body as a weapon.
        empty_tool = Image.new('RGBA',SIZE)
        pixel,crop = final_sampler['combo_pixel'](layer,palette,empty_tool)
        original_pixel, original_crop = sampler['combo_pixel'](layer,palette,empty_tool)
        assert crop == original_crop
        assert pixel.getchannel('A').tobytes() == original_pixel.getchannel('A').tobytes()
        px,py = sampler['combo_point']((100*DENSITY,158*DENSITY),SIZE,crop)
        at = (round(100-px),158-pixel.height)
        body_canvas = Image.new('RGBA',(200,175))
        body_canvas.alpha_composite(pixel,at)
        body_canvas = apply_body(body_canvas, fid)
        canvas = place_back_tool(master,body_canvas,record,positions[fid])
        assert canvas.getbbox()[3] == 158
        pa = np.asarray(canvas); rgb = pa[pa[...,3]>0,:3].astype(int)
        assert not np.any((np.minimum(rgb[:,0],rgb[:,2])-rgb[:,1]>60)&(rgb[:,0]>100)&(rgb[:,2]>100))
        canvas.save(HERE/'pixel'/f'{fid}.png')
        record.update(body_calibration=calibration[fid],body_offset_px=offset,
                      head_adjustment=change,pixel_bbox=list(canvas.getbbox()))
        head_rows.append(dict(id=fid,before_center_y_art_px=before,after_center_y_art_px=before+dy/DENSITY,
                              center_method='template' if match else 'ROI center; template intentionally skipped',
                              dy_art_px=dy/DENSITY,air_pose_unchanged=fid not in GROUND_IDS))
    config['frames'] = [changes[fid] for fid in GROUND_IDS]
    write_json(config_path,config)
    track['checks'] = dict(frame_count=len(records),grounded_head_limit_art_px=5,air_pose_unchanged=7,
                           visible_weapon_components={r['id']:r['visibility']['visible_components'] for r in records},
                           visible_weapon_touches_body=all(r['visibility']['output_components']==1 for r in records),
                           minimum_overlap_pixels=min(r['visibility']['overlap_pixels'] for r in records),
                           minimum_lower_half_overlap_pixels=min(r['visibility']['lower_half_overlap_pixels'] for r in records),
                           body_pixels_unchanged=True,integer_pixel_translation=True,
                           weapon_rotation_degrees={r['id']:r['pixel_tool']['angle_degrees'] for r in records},
                           constant_weapon_scale=True,behind_opaque_body=True,magenta_pixels=0,
                           fixed_ground_boots=8,shared_palette='final_air/pal_v6.png',
                           head_scale_max_error_pct=max(abs(r['head_error_pct']) for r in calibration.values() if r['head_error_pct'] is not None),
                           head_rows=head_rows)
    for path,digest in hashes.items():
        assert hashlib.sha256(path.read_bytes()).hexdigest() == digest,path
    track['source_sha256'] = {p.relative_to(ROOT).as_posix():digest for p,digest in hashes.items()}
    failures = {r['id']:r['visibility']['failures'] for r in records if r['visibility']['failures']}
    track['checks']['acceptance_failures'] = failures
    track['checks']['accepted'] = not failures
    write_json(track_path,track)
    back_previews(track, idle)
    assert not failures, ('Attachment acceptance failed', failures)
    print('Done: 15 fixed-position frames; body pixels and inputs unchanged.',flush=True)


def back_previews(track, idle):
    """Head-aligned 5x previews of the accepted fixed positions."""
    from tone_correct import head_box
    rows = {r['id']:r for r in track['frames']}
    views = {'idle0': (idle, head_box(idle))}
    views.update({fid: (Image.open(HERE/'pixel'/f'{fid}.png').convert('RGBA'),
                         head_box(None, fid)) for fid in rows})

    def panel(canvas, fid, x, y):
        view, box = views[fid]
        cx, cy = (box[0] + box[2]) // 2, (box[1] + box[3]) // 2
        crop = view.crop((cx-28, cy-20, cx+28, cy+35))
        zoom = crop.resize((280,275), Image.Resampling.NEAREST)
        canvas.paste(zoom,(x,y+25),zoom)
        ImageDraw.Draw(canvas).text((x+5,y+5),fid,fill='white')

    order = ['idle0','rs1','rs2','rs3','st1','st2','st3','j1','j2','j3','j4','j5','j6','d1','d2','d3']
    sheet = Image.new('RGB',(1120,1230),'#252a30')
    ImageDraw.Draw(sheet).text((8,8),'5x / head aligned / original weapon pixels, angle 0, scale 1',fill='white')
    for i,fid in enumerate(order):
        panel(sheet,fid,(i%4)*280,30+(i//4)*300)
    sheet.save(HERE/'back-tool-compare.png')
    timing = json.loads((HERE/'preview-timing.json').read_text(encoding='utf-8'))
    sequences = [timing['clips'][name]['sequence'] for name in ('jump','double_jump')]
    strip = Image.new('RGB',(max(map(len,sequences))*280,660),'#252a30')
    draw = ImageDraw.Draw(strip)
    for y,sequence in zip((30,360),sequences):
        draw.text((8,y-22),'jump' if y==30 else 'double jump',fill='white')
        for i,item in enumerate(sequence):
            panel(strip,item['id'],i*280,y)
            draw.text((i*280+150,y+5),str(item['ticks'])+' ticks',fill='#aaaaaa')
    strip.save(HERE/'jump-backtool-strip.png')


def check_back():
    """Reproduce every saved frame and enforce all attachment assertions."""
    from tone_correct import correct
    track = json.loads((HERE/'back_track.json').read_text(encoding='utf-8'))
    master = Image.open(HERE/'back_tool_pixel.png').convert('RGBA')
    for record in track['frames']:
        fid = record['id']
        saved_metadata = record['pixel_tool'].copy()
        saved_visibility = record['visibility'].copy()
        source = Image.open(HERE/'tone-before/body'/f'{fid}.png').convert('RGBA')
        body, _, _ = correct(source, fid)
        expected = place_back_tool(master, body, record, track['back_tool_positions'][fid])
        saved = Image.open(HERE/'pixel'/f'{fid}.png').convert('RGBA')
        assert saved.tobytes() == expected.tobytes(), (fid, 'Saved preview differs')
        assert saved_metadata == record['pixel_tool'], (fid, 'Saved metadata differs')
        assert saved_visibility == record['visibility'], (fid, 'Saved validation differs')
    assert track['checks']['accepted'] and not track['checks']['acceptance_failures']
    print('15/15 saved frames reproduced; body hashes and attachment assertions verified.')


def fix3_j5():
    """Rebuild only the reviewed first fall pose, without replacing old previews."""
    import detail_compare as detail
    import tone_correct as tone

    out = HERE / 'fix3'
    for name in ('frames', 'j5-source', 'j5-normalized'):
        (out / name).mkdir(parents=True, exist_ok=True)
    before = {p: hashlib.sha256(p.read_bytes()).hexdigest() for p in (HERE/'pixel').glob('*.png')}
    track = json.loads((HERE/'back_track.json').read_text(encoding='utf-8'))
    marks = {'j5': [(383,55,488,161),(357,184),(372,310),(327,182),484]}
    bodies, records, audit = split_rows(
        [('v4/raw/fall_fix_body_c1.png', ['j5',None,None])], marks, out/'j5-source')
    record = records[0]
    calibration, reference = calibrate(bodies, records, out/'j5-normalized')
    factor = calibration['j5']['factor']
    scaled = norm.resize_uniform(bodies['j5'], factor)
    sole = int(np.nonzero(np.asarray(scaled)[...,3] > 127)[0].max())
    offset = [round(100*DENSITY-record['hip'][0]*factor), round(158*DENSITY)-1-sole]
    layer = Image.new('RGBA', SIZE)
    layer.alpha_composite(scaled, tuple(offset))
    empty_tool = Image.new('RGBA', SIZE)
    palette = Image.open(SOURCE/'final_air/pal_v6.png')
    sampler = load_sampler()
    pixel, crop = detail.sampler('area_sharp')['combo_pixel'](layer, palette, empty_tool)
    original, original_crop = sampler['combo_pixel'](layer, palette, empty_tool)
    assert crop == original_crop and pixel.getchannel('A').tobytes() == original.getchannel('A').tobytes()
    px, _ = sampler['combo_point']((100*DENSITY,158*DENSITY), SIZE, crop)
    body = Image.new('RGBA', (200,175))
    body.alpha_composite(pixel, (round(100-px),158-pixel.height))
    body.save(out/'j5-source/body-pixel.png')

    # Exact head_box registration from tone_correct, with this new pose's data.
    # All tone/material/hair/scarf/dark-clothing algorithms stay in correct().
    x,y,w,h = calibration['j5']['head_after']['box']
    pad = int(np.ceil(2*DENSITY))
    sample_top = SIZE[1]+pad-int((SIZE[1]+pad)/DENSITY)*DENSITY
    crop_bottom = int(np.floor((round(158*DENSITY)-1+pad-sample_top)/DENSITY))+3
    shift_y = (pad-sample_top)/DENSITY+159-crop_bottom
    box = ((x+offset[0])/DENSITY,(y+offset[1])/DENSITY+shift_y,
           (x+w+offset[0])/DENSITY,(y+h+offset[1])/DENSITY+shift_y)
    box = tuple(int(v)+(-2 if i<2 else 3) for i,v in enumerate(box))
    old_head_box = tone.head_box
    tone.head_box = lambda image, fid=None, exclude=None: box if fid == 'j5' else old_head_box(image,fid,exclude)
    try:
        corrected, labels, tone_check = tone.correct(body, 'j5')
    finally:
        tone.head_box = old_head_box
    corrected.save(out/'j5-source/body-corrected.png')
    master = Image.open(HERE/'back_tool_pixel.png').convert('RGBA')
    at = [90,72]
    canvas = place_back_tool(master, corrected, record, at)
    assert canvas.getbbox()[3] == 158
    canvas.save(out/'frames/j5.png')
    record.update(body_calibration=calibration['j5'], body_offset_px=offset,
                  head_adjustment=None, pixel_bbox=list(canvas.getbbox()))
    track['frames'] = [record if r['id']=='j5' else r for r in track['frames']]
    track['back_tool_positions']['j5'] = at
    track['preview_note'] = 'fix3 only: j5 reads frames/j5.png; other drawings read ../pixel/. Original back_track.json and pixel/ are unchanged.'
    track['fix3_j5'] = dict(source_frame=1, marks_2048=marks['j5'], head_box=box,
                            head_reference=reference, split=audit, tone=tone_check)
    write_json(out/'back_track.json',track)
    for path, digest in before.items():
        assert hashlib.sha256(path.read_bytes()).hexdigest() == digest
    print('fix3 j5: first source pose, original sampling and tone functions, native back tool; existing pixel frames unchanged.')


def fix4_jump(*, fix5=False, fix6=False, fix7=False):
    """Reuse the body workflow for the selected jump revision only."""
    import contextlib
    import io
    import shutil
    import detail_compare as detail
    import tone_correct as tone

    out = HERE / ('fix7' if fix7 else 'fix6' if fix6 else 'fix5' if fix5 else 'fix4')
    for name in ('frames', 'source', 'normalized'):
        (out / name).mkdir(parents=True, exist_ok=True)
    marks = {
        'L1': [(256,177,326,247),(246,269),(240,348),(218,259),539],
        'L2': [(654,148,728,221),(648,246),(649,332),(617,231),467],
        'L3': [(1020,122,1090,195),(1008,219),(1013,296),(978,207),392],
        'L4': [(1414,160,1487,234),(1407,250),(1408,335),(1375,240),502],
        'L5': [(1825,168,1897,243),(1818,261),(1829,351),(1788,247),536],
        'D1': [(204,151,286,234),(190,255),(183,348),(161,243),478],
        'D2': [(598,103,679,186),(610,223),(642,327),(582,207),559],
        'D3': [(978,58,1059,140),(1003,178),(1028,292),(975,162),580],
        'D4': [(1418,128,1501,213),(1406,239),(1404,347),(1374,221),513],
        'D5': [(1857,151,1941,234),(1842,260),(1824,350),(1810,242),470],
    }
    rows = [('v5/raw/leap_arc_body_c2.png', [f'L{i}' for i in range(1,6)]),
            ('v5/raw/dj_kick_body_c2.png', [f'D{i}' for i in range(1,6)])]
    if fix5:
        # Landmarks in the selected 2048-wide originals; D3 uses pose 2 only.
        marks = {
            'S1': [(202,235,276,306),(190,330),(163,441),(163,315),586],
            'S2': [(507,153,576,225),(510,254),(520,373),(480,242),576],
            'S3': [(836,114,904,182),(834,215),(856,338),(807,201),519],
            'S4': [(1167,75,1241,146),(1182,177),(1180,292),(1152,160),454],
            'S5': [(1513,112,1584,184),(1517,216),(1525,338),(1485,201),516],
            'S6': [(1851,236,1923,308),(1840,334),(1830,451),(1812,317),585],
            'D3': [(1035,111,1134,211),(1025,242),(1014,373),(986,225),557],
        }
        rows = [('v6/raw/stand_jump_body_c2.png', [f'S{i}' for i in range(1,7)]),
                ('v6/raw/dj_mid_body_c1.png', [None,'D3',None])]
    if fix6:
        marks = {
            'L1': [(256,180,326,250),(246,272),(240,351),(218,262),519],
            'L2': [(654,153,728,226),(648,251),(649,337),(617,236),475],
            'L3': [(1020,126,1090,199),(1008,223),(1013,300),(978,211),396],
            'L4': [(1414,164,1487,238),(1407,254),(1408,339),(1375,244),475],
            'L5': [(1825,172,1897,247),(1818,265),(1829,355),(1788,251),513],
        }
        rows = [('v9/raw/leap_narrow_body_c2.png', list(marks))]
    if fix7:
        marks = {'D3': [(1025,68,1128,166),(1021,200),(1032,320),(983,184),582]}
        rows = [('v10/raw/dj_open_body_c2.png', [None,'D3',None])]
    bodies, records, audit = split_rows(rows, marks, out/'source')
    signature = hashlib.sha256(json.dumps([marks, DENSITY,
        *[hashlib.sha256((HERE/p).read_bytes()).hexdigest() for p,_ in rows],
        hashlib.sha256((ROOT/'game/assets/characters/elias/sprites/char_elias_idle.png').read_bytes()).hexdigest()
    ]).encode()).hexdigest()
    scale_path = out/'move_scale.json'
    cache = json.loads(scale_path.read_text(encoding='utf-8')) if scale_path.exists() else {}
    if cache.get('signature') == signature:
        calibration, reference = cache['frames'], cache['reference']
    else:
        calibration, reference = calibrate(bodies, records, out/'normalized')
        write_json(scale_path, dict(signature=signature, frames=calibration, reference=reference))
    sampler, final_sampler = load_sampler(), detail.sampler('area_sharp')
    palette = Image.open(SOURCE/'final_air/pal_v6.png')
    master = Image.open(HERE/'back_tool_pixel.png').convert('RGBA')
    idle, idle_labels = tone.idle_reference()
    target = tone.stats(idle, idle_labels) | tone.stats(idle, idle_labels, tone.HAIR)
    tone_rows, failures, hips, positions = {}, [], {}, {}
    placement_failures = []
    fixed_positions = {} if fix5 else {'L4': [88,52], 'L5': [90,46], 'D3': [80,28]}
    if fix6:
        previous_track = json.loads((HERE/'fix4/back_track.json').read_text(encoding='utf-8'))
        fixed_positions = {fid: previous_track['back_tool_positions'][fid] for fid in marks}
    for record in records:
        fid = record['id']
        factor = calibration[fid]['factor']
        scaled = norm.resize_uniform(bodies[fid], factor)
        sole = int(np.nonzero(np.asarray(scaled)[...,3] > 127)[0].max())
        offset = [round(100*DENSITY-record['hip'][0]*factor),round(158*DENSITY)-1-sole]
        layer = Image.new('RGBA', SIZE)
        layer.alpha_composite(scaled, tuple(offset))
        empty_tool = Image.new('RGBA', SIZE)
        pixel, crop = final_sampler['combo_pixel'](layer,palette,empty_tool)
        original, original_crop = sampler['combo_pixel'](layer,palette,empty_tool)
        assert crop == original_crop and pixel.getchannel('A').tobytes() == original.getchannel('A').tobytes()
        px, _ = sampler['combo_point']((100*DENSITY,158*DENSITY), SIZE, crop)
        body = Image.new('RGBA', (200,175))
        body.alpha_composite(pixel, (round(100-px),158-pixel.height))
        body.save(out/'source'/f'{fid}-body-pixel.png')
        # Same calibrated head registration as --fix3, no tone algorithm changes.
        x,y,w,h = calibration[fid]['head_after']['box']
        pad = int(np.ceil(2*DENSITY))
        sample_top = SIZE[1]+pad-int((SIZE[1]+pad)/DENSITY)*DENSITY
        crop_bottom = int(np.floor((round(158*DENSITY)-1+pad-sample_top)/DENSITY))+3
        shift_y = (pad-sample_top)/DENSITY+159-crop_bottom
        box = ((x+offset[0])/DENSITY,(y+offset[1])/DENSITY+shift_y,
               (x+w+offset[0])/DENSITY,(y+h+offset[1])/DENSITY+shift_y)
        box = tuple(int(v)+(-2 if i<2 else 3) for i,v in enumerate(box))
        old_head_box = tone.head_box
        tone.head_box = lambda image, fid=None, exclude=None: box if fid in marks else old_head_box(image,fid,exclude)
        try:
            corrected, labels, checked = tone.correct(body, fid)
            if (fix5 or fix6 or fix7) and any(abs(checked['after'][tone.NAMES[5]][k]-target[tone.NAMES[5]][k])>4
                            for k in ('p10','median')):
                # Reuse tone_correct's existing discrete CDF fallback. An empty
                # exclusion mask excludes no pixels and keeps frozen labels intact.
                corrected, same_labels, checked = tone.correct(
                    body, fid, exclude=np.zeros(labels.shape,dtype=bool))
                assert np.array_equal(labels,same_labels), 'Material masks changed'
                checked['existing_quantization_fallback'] = 'Existing exclusion-aware CDF path, empty exclusion mask; no algorithm or label changes.'
        finally:
            tone.head_box = old_head_box
        corrected.save(out/'source'/f'{fid}-body-corrected.png')
        Image.fromarray(labels).save(out/'source'/f'{fid}-material-labels.png')
        checked['errors'] = {name:{k:checked['after'][name][k]-target[name][k] for k in ('p10','median')}
                             for name in tone.NAMES.values()}
        checked['hair_errors'] = {name:{k:checked['hair_after'][name][k]-target[name][k]
                                 for k in ('p10','median','p90','mean')} for name in tone.HAIR.values()}
        checked['distribution_errors'] = tone.distribution_errors(checked['after'],target)
        failures += [(fid,name,k,v) for name,errs in (checked['errors'] | {tone.HAIR[6]:checked['hair_errors'][tone.HAIR[6]]}).items()
                     for k,v in errs.items() if abs(v)>4+1e-9]
        failures += [(fid,tone.NAMES[4],k,v) for k,v in checked['distribution_errors'][tone.NAMES[4]].items()
                     if abs(v)>(.01 if k=='palette_max' else 1.5)+1e-9]
        if fix7:
            record.update(body_calibration=calibration[fid],body_offset_px=offset,
                          head_adjustment=None,head_box=box,marks_2048=marks[fid])
            hips[fid]=[(record['hip'][j]*factor+offset[j])/DENSITY for j in (0,1)]
            tone_rows[fid]=checked
            continue
        hair_y,hair_x = np.nonzero(labels>=6)
        assert len(hair_x), (fid,'Missing hair centroid')
        centroid = np.array([float(hair_x.mean()),float(hair_y.mean())])
        shoulder, hip = np.array(record['shoulder']), np.array(record['hip'])
        raw_angle = math.degrees(math.atan2(shoulder[0]-hip[0], hip[1]-shoulder[1]))
        angle = float(np.clip(raw_angle,0,20)); theta = math.radians(angle)
        rotated = np.array([[math.cos(theta),-math.sin(theta)],[math.sin(theta),math.cos(theta)]]) @ [-21.1,2.1]
        base = np.rint(centroid+rotated).astype(int)
        body_mask = np.asarray(corrected)[...,3]>0
        minimum_visible = 50 if fid in fixed_positions else 100
        if fix6:
            minimum_visible = 50 if fid in ('L4','L5') else 100
            base = np.array(fixed_positions[fid])
            at, slide = base, 0
            adjustments = sorted([(dx,dy) for dx in range(-3,4) for dy in range(-3,4)],
                                 key=lambda p:(abs(p[0])+abs(p[1]),abs(p[1]),p))
            record.update(placement_rule='fix4_position_then_local_repair',
                          minimum_visible_pixels=minimum_visible)
        elif fid in fixed_positions:
            # Approved exceptions bypass hair placement. L5's target itself
            # passes attachment checks, so distance zero is globally nearest.
            base = np.array(fixed_positions[fid])
            at, slide, adjustments = base, 0, [(0,0)]
            record.update(placement_rule='approved_fixed_position',
                          minimum_visible_pixels=minimum_visible)
        else:
            # First perform the prescribed visibility slide, then only local repair.
            for slide in range(5):
                at = base-[slide,0]
                tool = Image.new('RGBA',body.size); tool.alpha_composite(master,tuple(at))
                visible = int(((np.asarray(tool)[...,3]>0)&~body_mask).sum())
                if visible>=100:
                    break
            radius = 6 if fix5 else 3
            adjustments = sorted([(dx,dy) for dx in range(-radius,radius+1) for dy in range(-radius,radius+1)],
                                 key=lambda p:(abs(p[0])+abs(p[1]),abs(p[1]),p))
        chosen, valid, attempts = None, [], []
        for dx,dy in adjustments:
            candidate = [int(at[0]+dx),int(at[1]+dy)]
            trial = dict(record)
            try:
                with contextlib.redirect_stdout(io.StringIO()):
                    place_back_tool(master,corrected,trial,candidate)
                valid.append((trial['visibility']['visible_pixels'],candidate,[dx,dy]))
                if trial['visibility']['visible_pixels']>=minimum_visible or (fix6 and (dx,dy)==(0,0)):
                    chosen=(candidate,[dx,dy]); break
            except AssertionError:
                pass
            finally:
                attempts.append(dict(top_left=candidate,adjustment=[dx,dy],visibility=trial['visibility']))
        # Keep the original attachment assertions. If the supplied silhouette
        # cannot meet its visible minimum, retain an explicit failed acceptance
        # result, never widen the prescribed placement window.
        if chosen is None and valid:
            visible, position, adjustment = max(valid,key=lambda item:item[0])
            chosen=(position,adjustment)
            tool_layer = Image.new('RGBA',body.size)
            tool_layer.alpha_composite(master,tuple(position))
            scarf_occluded = int(((np.asarray(tool_layer)[...,3]>0)&(labels==4)).sum())
            if fix5 and visible >= 50 and scarf_occluded:
                minimum_visible = 50
            else:
                placement_failures.append(dict(id=fid,check=f'visible_pixels_at_least_{minimum_visible}',
                                               actual=visible,required=minimum_visible))
        if chosen is None:
            # No invalid composite may bypass place_back_tool's assertions.
            # Retain the body so the full motion remains inspectable, clearly
            # flagging this incomplete attachment in the output metadata.
            position, adjustment, canvas = None, None, corrected
            record.update(pixel_tool=None,visibility=None)
            placement_failures.append(dict(id=fid,check='no_valid_attachment_within_bounds',
                                           actual='body_only',required='attached native weapon'))
            print(fid+': NO valid attachment; body-only diagnostic frame',flush=True)
        else:
            position, adjustment = chosen
            canvas = place_back_tool(master,corrected,record,position)
            if fix6 and record['visibility']['visible_pixels'] < minimum_visible and not any(
                    failure['id'] == fid for failure in placement_failures):
                placement_failures.append(dict(id=fid,check=f'visible_pixels_at_least_{minimum_visible}',
                                               actual=record['visibility']['visible_pixels'],required=minimum_visible))
        assert canvas.getbbox()[3]==158 and abs(calibration[fid]['head_error_pct'])<=2
        canvas.save(out/'frames'/f'{fid}.png')
        record.update(body_calibration=calibration[fid],body_offset_px=offset,head_adjustment=None,
                      head_box=box,marks_2048=marks[fid],pixel_bbox=list(canvas.getbbox()),
                      hair_centroid_px=centroid.tolist(),torso_angle_raw_degrees=raw_angle,
                      torso_angle_degrees=angle,rotated_offset_px=rotated.tolist(),
                      initial_top_left=base.tolist(),slide_left_px=slide,local_adjustment_px=adjustment,
                      placement_attempts=attempts,
                      visibility_target_met=bool(record['visibility'] and record['visibility']['visible_pixels']>=minimum_visible))
        if fid in fixed_positions:
            record['visible_at_least_100_report_only'] = bool(record['visibility'] and record['visibility']['visible_pixels']>=100)
        positions[fid]=position
        hips[fid]=[(record['hip'][j]*factor+offset[j])/DENSITY for j in (0,1)]
        tone_rows[fid]=checked
        if fix5:
            tool_layer = Image.new('RGBA',body.size)
            if position is not None:
                tool_layer.alpha_composite(master,tuple(position))
            record.update(minimum_visible_pixels=minimum_visible,
                          visible_at_least_100_report_only=bool(record['visibility'] and record['visibility']['visible_pixels']>=100),
                          scarf_occluded_pixels=int(((np.asarray(tool_layer)[...,3]>0)&(labels==4)).sum()),
                          placement_rule='hair_centroid_slide_then_local_repair')
    if fix7:
        fix7_attach(records, audit, reference, tone_rows, target, failures, hips)
        return
    origins = {}
    reference_y = hips['S2'][1] if fix5 else hips['L1'][1]
    if fix5 or fix6:
        previous_origins = json.loads((HERE/'fix4/pose-origin.json').read_text(encoding='utf-8'))
    if fix6:
        reference_y = previous_origins['reference_hip_art_y']
    for fid,hip in hips.items():
        baseline = previous_origins['reference_hip_art_y'] if fix5 and fid=='D3' else reference_y
        raw_lift=hip[1]-baseline
        lift=min(raw_lift,12.) if fid=='L5' else raw_lift
        if (fix5 and fid in ('S1','S6')) or (fix6 and fid=='L1'):
            lift=0.
        origins[fid]=dict(hip_art_px=hip,raw_lift_px=raw_lift,lift_px=lift,landing_cap_applied=lift!=raw_lift)
        if fix6 and fid=='L1':
            origins[fid].update(landing_cap_applied=False,takeoff_zero_lift=True)
    if fix5:
        previous_track = json.loads((HERE/'fix4/back_track.json').read_text(encoding='utf-8'))
        previous_tone = json.loads((HERE/'fix4/tone-validation.json').read_text(encoding='utf-8'))
        reused = [f'L{i}' for i in range(1,6)]+['D1','D2','D4','D5']
        for fid in reused:
            shutil.copyfile(HERE/'fix4/frames'/f'{fid}.png',out/'frames'/f'{fid}.png')
            assert (out/'frames'/f'{fid}.png').read_bytes()==(HERE/'fix4/frames'/f'{fid}.png').read_bytes()
            record = next(r for r in previous_track['frames'] if r['id']==fid)
            records.append(dict(record,reused_from=f'fix4/frames/{fid}.png'))
            positions[fid]=previous_track['back_tool_positions'][fid]
            origins[fid]=previous_origins['frames'][fid]
            tone_rows[fid]=previous_tone['frames'][fid]
    if fix6:
        reused = [f'D{i}' for i in range(1,6)]
        for fid in reused:
            version = 'fix5' if fid=='D3' else 'fix4'
            old = HERE/version
            old_track = json.loads((old/'back_track.json').read_text(encoding='utf-8'))
            old_origin = json.loads((old/'pose-origin.json').read_text(encoding='utf-8'))
            old_tone = json.loads((old/'tone-validation.json').read_text(encoding='utf-8'))
            shutil.copyfile(old/'frames'/f'{fid}.png',out/'frames'/f'{fid}.png')
            assert (out/'frames'/f'{fid}.png').read_bytes()==(old/'frames'/f'{fid}.png').read_bytes()
            record = next(r for r in old_track['frames'] if r['id']==fid)
            records.append(dict(record,reused_from=f'{version}/frames/{fid}.png'))
            positions[fid]=old_track['back_tool_positions'][fid]
            origins[fid]=old_origin['frames'][fid]
            tone_rows[fid]=old_tone['frames'][fid]
    write_json(out/'pose-origin.json',dict(reference_frame='S2' if fix5 else 'L1',reference_hip_art_y=reference_y,frames=origins,
        method='Existing pose_origins formula: (hip * factor + offset) / DENSITY, subtract L1 hip y. Whole sprite translated up by lift; no per-tick easing.',
        coordinate_note='Source-to-sampler registration has <=1 px offset; final preview placement rounds to nearest pixel.',
        landing_note='Only L5 upper lift capped to 12 px; physical arc itself is unchanged.'))
    write_json(out/'back_track.json',dict(source_px_per_art_px=DENSITY,pixel_size=[200,175],pixel_pivot=[100,158],
        frames=records,split=audit,head_reference=reference,back_tool_positions=positions,
        mandatory_failures=placement_failures,
        master=dict(path='../back_tool_pixel.png',sha256=hashlib.sha256((HERE/'back_tool_pixel.png').read_bytes()).hexdigest(),angle_degrees=0,scale=1),
        method='L4=(88,52), L5=(90,46), D3=(80,28) bypass hair placement; L5 target passes at distance zero and is globally nearest. These three require >=50 visible pixels; >=100 is report-only. Other seven: rotate idle offset (-21.1,+2.1), not weapon pixels, around frozen warm+neutral hair centroid; torso forward lean clamped 0..20 deg; slide <=4 left; local correction per axis <=3. All attachment assertions unchanged.',
        landmark_uncertainty_source_px=5))
    write_json(out/'tone-validation.json',dict(target=target,frames=tone_rows,mandatory_failures=failures,
        thresholds=dict(material_p10_median=4,warm_hair_p10_median_p90_mean=4,scarf_palette_fraction=.01,scarf_blue_red=1.5),
        algorithm='Unchanged tone_correct.correct(polish=True): five materials, warm/neutral hair, exact scarf, dark cap. Frozen pre-correction masks.'))
    for fid in ('j1','j6'):
        source_dir = HERE/('fix4/frames' if fix5 or fix6 else 'pixel')
        shutil.copyfile(source_dir/f'{fid}.png',out/'frames'/f'{fid}.png')
        assert (out/'frames'/f'{fid}.png').read_bytes()==(source_dir/f'{fid}.png').read_bytes()
    if fix5:
        path = out/'pose-origin.json'
        data = json.loads(path.read_text(encoding='utf-8'))
        data.update(reference_frames={'standing':'S2','double_jump':'L1'},
                    double_jump_reference_hip_art_y=previous_origins['reference_hip_art_y'],
                    method='Same calibrated hip formula as fix4. S2 baseline for S1-S6; S1/S6 lift forced to zero. D3 uses fix4 L1 baseline; other L/D values copied unchanged.',
                    landing_note='S1 and S6 stay grounded with zero lift; inherited L5 cap unchanged.')
        write_json(path,data)
        path = out/'back_track.json'
        data = json.loads(path.read_text(encoding='utf-8'))
        data.update(new_frames=list(marks),reused_frames=reused,
                    method='Seven new poses: frozen hair centroid plus rotated idle offset (-21.1,+2.1), torso clamped 0..20 deg, slide <=4 px left, then local repair <=6 px per axis. Prefer >=100 visible; accept >=50 only with scarf occlusion. All attachment assertions retained. Other nine frames copied from fix4 without recomputation.')
        write_json(path,data)
    if fix6:
        path = out/'pose-origin.json'
        data = json.loads(path.read_text(encoding='utf-8'))
        data.update(reference_frame='fix4/L1',
                    method='Same calibrated hip formula and numeric L1 baseline as fix4. Recompute L2-L5; L1 takeoff lift stays zero. D1/D2/D4/D5 origins copied from fix4, D3 from fix5; no easing.')
        write_json(path,data)
        path = out/'back_track.json'
        data = json.loads(path.read_text(encoding='utf-8'))
        data.update(new_frames=list(marks),reused_frames=reused,
                    method='New L1-L5 first try the same fix4 weapon position. Only failed attachment assertions permit repair within +/-3 px per axis. L4/L5 require >=50 visible pixels; L1-L3 require >=100. Native weapon and all attachment assertions unchanged. D1/D2/D4/D5 copied from fix4; D3 copied from fix5.')
        write_json(path,data)
    print(('fix6: five new frames and seven reused frames' if fix6 else 'fix5: seven new frames and eleven reused frames' if fix5 else 'fix4: ten new frames and unchanged j1/j6')+' saved; tone acceptance failures:',len(failures),
          '; weapon visibility failures:',len(placement_failures))


def fix7_attach(records, audit, reference, tone_rows, target, failures, hips):
    """Search one hair-relative offset; reuse all eleven existing body drawings."""
    import contextlib
    import io
    import tone_correct as tone

    out = HERE/'fix7'
    read = lambda p: json.loads(p.read_text(encoding='utf-8'))
    order = ['j1', *[f'L{i}' for i in range(1,6)], *[f'D{i}' for i in range(1,6)], 'j6']
    origins = read(HERE/'fix6/pose-origin.json')
    origins['frames']['D3'] = dict(hip_art_px=hips['D3'],
        raw_lift_px=hips['D3'][1]-origins['reference_hip_art_y'],
        lift_px=hips['D3'][1]-origins['reference_hip_art_y'],landing_cap_applied=False)
    origins['method'] = 'Unchanged fix6 origins except new D3, calibrated against the same fix4 hip baseline.'
    by_id = {r['id']: r for r in records}
    master = Image.open(HERE/'back_tool_pixel.png').convert('RGBA')
    bodies, labels, centroids = {}, {}, {}
    for fid in order:
        if fid in ('j1','j6'):
            # The body is fully visible in the old composite. Recover its exact
            # current colours using the historical body alpha, without re-toning.
            source = Image.open(HERE/'tone-before/body'/f'{fid}.png').convert('RGBA')
            old = Image.open(HERE/'fix4/frames'/f'{fid}.png').convert('RGBA')
            pixels = np.array(old); pixels[np.asarray(source)[...,3] == 0] = 0
            body = Image.fromarray(pixels)
            frozen = tone.materials(source, fid=fid)
            old_position = [101,70] if fid == 'j1' else [102,72]
            old_tool = Image.new('RGBA',body.size); old_tool.alpha_composite(master,tuple(old_position))
            assert Image.alpha_composite(old_tool,body).tobytes() == old.tobytes(), (fid,'Body recovery')
            body.save(out/'source'/f'{fid}-body-corrected.png')
            Image.fromarray(frozen).save(out/'source'/f'{fid}-material-labels.png')
            by_id[fid] = dict(id=fid,reused_body_from=f'fix4/frames/{fid}.png',
                body_mask_from=f'tone-before/body/{fid}.png',old_weapon_top_left=old_position)
            directory = out
        elif fid != 'D3':
            directory = HERE/('fix6' if fid.startswith('L') else 'fix4')
            by_id[fid] = next(r for r in read(directory/'back_track.json')['frames'] if r['id']==fid)
            by_id[fid]['reused_body_from'] = f'{directory.name}/source/{fid}-body-corrected.png'
            tone_rows[fid] = read(directory/'tone-validation.json')['frames'][fid]
        else:
            directory = out
        record = by_id[fid]
        body_path = directory/'source'/f'{fid}-body-corrected.png'
        labels_path = directory/'source'/f'{fid}-material-labels.png'
        bodies[fid] = Image.open(body_path).convert('RGBA')
        labels[fid] = np.asarray(Image.open(labels_path))
        yy,xx = np.nonzero(labels[fid]>=6)
        assert len(xx), (fid,'Missing hair')
        centroids[fid] = np.array([xx.mean(),yy.mean()])
        record.update(body_path=body_path.relative_to(HERE).as_posix(),
            labels_path=labels_path.relative_to(HERE).as_posix(),hair_centroid_px=centroids[fid].tolist(),
            body_pixel_sha256=hashlib.sha256(bodies[fid].tobytes()).hexdigest())
        for key in ('placement_attempts','minimum_visible_pixels','visibility_target_met',
                    'torso_angle_degrees','rotated_offset_px','slide_left_px'):
            record.pop(key,None)
    cache = {}
    def trial(fid, at):
        key = (fid,*at)
        if key not in cache:
            record = dict(by_id[fid])
            try:
                with contextlib.redirect_stdout(io.StringIO()):
                    place_back_tool(master,bodies[fid],record,list(at),allow_scarf_split=True,labels=labels[fid])
            except AssertionError:
                pass
            cache[key] = record['visibility']
        return cache[key]

    idle = np.array([-21.1,2.1])
    candidates = []
    for dy in range(-8,9):
        for dx in range(-8,9):
            offset = idle+[dx,dy]
            bases = {fid: np.rint(centroids[fid]+offset).astype(int).tolist() for fid in order}
            passed = sum(not trial(fid,at)['failures'] for fid,at in bases.items())
            candidates.append(dict(offset_px=offset.tolist(),passed=passed,bases=bases,
                                   distance_sq=dx*dx+dy*dy))
    candidates.sort(key=lambda r:(-r['passed'],r['distance_sq'],r['offset_px']))
    best = candidates[0]
    offset, positions, placement_failures = np.array(best['offset_px']), {}, []
    for fid in order:
        base = best['bases'][fid]
        adjustments = [(0,0)] if not trial(fid,base)['failures'] else sorted(
            [(dx,dy) for dx in range(-2,3) for dy in range(-2,3)],
            key=lambda p:(abs(p[0])+abs(p[1]),abs(p[1]),p))
        valid = [(dx,dy) for dx,dy in adjustments if not trial(fid,[base[0]+dx,base[1]+dy])['failures']]
        adjustment = valid[0] if valid else (0,0)
        at = [base[j]+adjustment[j] for j in (0,1)]
        positions[fid] = at
        record = by_id[fid]
        record.update(initial_top_left=base,local_adjustment_px=list(adjustment),
                      placement_rule='fixed_hair_centroid_offset',fixed_offset_px=offset.tolist())
        try:
            canvas = place_back_tool(master,bodies[fid],record,at,allow_scarf_split=True,labels=labels[fid])
        except AssertionError:
            # Keep the bounded diagnostic composite and explicitly fail acceptance.
            tool = Image.new('RGBA',bodies[fid].size); tool.alpha_composite(master,tuple(at))
            canvas = Image.alpha_composite(tool,bodies[fid])
            placement_failures.append(dict(id=fid,check='attachment_within_fixed_offset_bounds',
                failures=record['visibility']['failures']))
        record['relative_offset_px'] = (np.array(at)-centroids[fid]).tolist()
        record['pixel_bbox'] = list(canvas.getbbox())
        canvas.save(out/'frames'/f'{fid}.png')
    spread = np.ptp([by_id[fid]['relative_offset_px'] for fid in order],axis=0).tolist()
    if max(spread)>2+1e-9:
        placement_failures.append(dict(check='relative_offset_spread_at_most_2',actual=spread))
    write_json(out/'pose-origin.json',origins)
    write_json(out/'back_track.json',dict(source_px_per_art_px=DENSITY,pixel_size=[200,175],
        pixel_pivot=[100,158],frames=[by_id[fid] for fid in order],split=audit,head_reference=reference,
        fixed_offset_px=offset.tolist(),idle_offset_px=idle.tolist(),relative_offset_spread_px=spread,
        search=dict(step_px=1,radius_px=8,candidate_count=len(candidates),
                    maximum_direct_passes=best['passed'],
                    candidates=[{k:v for k,v in r.items() if k!='bases'} for r in candidates]),
        back_tool_positions=positions,mandatory_failures=placement_failures,
        master=dict(path='../back_tool_pixel.png',sha256=hashlib.sha256((HERE/'back_tool_pixel.png').read_bytes()).hexdigest(),angle_degrees=0,scale=1),
        method='One unrotated offset from the hair centroid for all 12 frames. Integer-pixel rounding only. Local +/-2 repair only after failed attachment. Visibility count is report-only; two visible pieces allowed only when scarf bridges them.'))
    write_json(out/'tone-validation.json',dict(target=target,frames=tone_rows,mandatory_failures=failures,
        thresholds=dict(material_p10_median=4,warm_hair_p10_median_p90_mean=4,scarf_palette_fraction=.01,scarf_blue_red=1.5),
        algorithm='Existing frozen-mask tone_correct.correct(polish=True), only new D3 processed.'))
    print('fix7 fixed offset',offset.tolist(),'direct passes',best['passed'],'/12; spread',spread,
          '; attachment failures',placement_failures,'; tone failures',failures,flush=True)


if __name__ == '__main__':
    if '--fix7' in sys.argv:
        fix4_jump(fix7=True)
    elif '--fix6' in sys.argv:
        fix4_jump(fix6=True)
    elif '--fix5' in sys.argv:
        fix4_jump(fix5=True)
    elif '--fix4' in sys.argv:
        fix4_jump()
    elif '--fix3' in sys.argv:
        fix3_j5()
    elif '--check-back' in sys.argv:
        check_back()
    else:
        main()
