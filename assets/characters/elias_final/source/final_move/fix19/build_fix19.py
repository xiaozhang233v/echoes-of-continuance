"""Preview-only fix18 adapter. Run with sprite-gen Python -B; all writes stay here."""
import contextlib
import hashlib
import io
import json
import math
import shutil
import subprocess
import sys
from copy import deepcopy
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE, SOURCE = OUT.parent, OUT.parent.parent
sys.path.insert(0, str(HERE / 'fix18'))
import build_fix18 as prior

base, cm, tone = prior.base, prior.base.cm, prior.base.tone
np, Image, ROOT, preview = prior.np, prior.Image, prior.ROOT, prior.preview
from PIL import ImageDraw, ImageFont

for module in (prior, prior.previous, base, base.base, base.base.prior,
               base.base.prior.prior, base.base.prior.prior.previous, base.old):
    module.OUT = OUT
read, write, image = prior.read, prior.write, prior.image
BASE, D = HERE / 'fix18', prior.DENSITY
CHANGED = (5, 6, 28, 29, 30)
GROUPS = [('v31/raw/runA_body_c1.png', ['run48_5', 'run48_6']),
          ('v31/raw/runB_body_c2.png', ['run48_28', 'run48_29', 'run48_30'])]
# Native-image landmarks, reviewed before sampling. Support soles use bottom rows.
MARKS = {
    5: dict(head=[526,42,670,168], hip=[500,357], hands=[[402,375],[704,242]], adj=[4,7], t=1/3),
    6: dict(head=[1476,42,1623,168], hip=[1452,357], hands=[[1348,380],[1651,234]], adj=[4,7], t=2/3),
    28: dict(head=[369,80,497,199], hip=[357,348], hands=[[276,369],[497,265]], adj=[27,31], t=1/4),
    29: dict(head=[1074,80,1206,199], hip=[1060,353], hands=[[1113,362],[1194,287]], adj=[27,31], t=1/2),
    30: dict(head=[1785,81,1917,199], hip=[1752,354], hands=[[1872,312],[1826,353]], adj=[27,31], t=3/4),
}
CLOTH = {
    5: [[[506,384],[546,384],[575,410],[611,449],[595,465],[567,482],[552,484],[531,450],[514,415]],
        [[453,390],[488,389],[502,423],[504,463],[490,506],[464,516],[452,492]]],
    6: [[[1455,379],[1497,375],[1551,399],[1571,416],[1553,447],[1507,452],[1479,438],[1445,422]],
        [[1402,384],[1438,384],[1472,435],[1458,475],[1417,493],[1407,457]]],
}


def sole(im):
    alpha = np.asarray(im)[...,3] > 0
    y = int(np.nonzero(alpha)[0].max())
    return [float(np.nonzero(alpha[y])[0].mean()), y]


def labels_for(im, box, exclude=None, cloth_polygons=()):
    original = tone.head_box
    tone.head_box = lambda *a, **kw: box
    try:
        labels = tone.materials(im, exclude=exclude)
    finally:
        tone.head_box = original
    rgb = np.asarray(im)[...,:3].astype(float)
    sat = (rgb.max(-1)-rgb.min(-1))/np.maximum(rgb.max(-1),1)
    threshold = read(HERE/'fix15/material-masks.json')['color_rule']['threshold']
    eligible = np.isin(labels,[1,2])
    labels[eligible] = np.where(sat[eligible] <= threshold, 1, 2)
    for polygon in cloth_polygons:
        stencil = Image.new('1', im.size)
        ImageDraw.Draw(stencil).polygon([tuple(p) for p in polygon],fill=1)
        labels[np.asarray(stencil) & eligible] = 1
    return labels


def reference(indices):
    images, masks, audit = [], [], []
    for i in indices:
        im = image(BASE/f'frames/run48_{i}.png')
        # Existing tone_references run exclusion: conservative cyan-top rectangle.
        a = np.asarray(im)
        ys,xs = np.nonzero((a[...,3]>0) & np.all(a[...,:3]==(120,236,255),axis=2))
        upper = ys <= ys.min()+7
        xs,ys = xs[upper],ys[upper]
        excluded = np.zeros(a.shape[:2], dtype=bool)
        excluded[max(0,int(ys.min())-17):int(ys.max())+5,
                 max(0,int(xs.min())-6):int(xs.max())+8] = True
        h = prior.head(im)
        box = (105,h['y']-1,137,h['y']+23)
        lab = labels_for(im,box,excluded)
        images.append(a); masks.append(lab)
        audit.append(dict(frame=i,excluded_pixels=int((excluded & (a[...,3]>0)).sum()),
                          materials=tone.stats(im,lab) | tone.stats(im,lab,tone.HAIR)))
    return Image.fromarray(np.concatenate(images,axis=1)), np.concatenate(masks,axis=1), audit


def attach(body, labels, fid):
    yy,xx = np.nonzero(labels >= 6)
    centroid = np.array([xx.mean(),yy.mean()])
    anchor = np.rint(centroid+[-21,-8]).astype(int)
    master = image(HERE/'back_tool_pixel.png')
    trials = []
    deltas = sorted(((x,y) for x in range(-3,4) for y in range(-3,4)),
                    key=lambda p:(p[0]**2+p[1]**2,abs(p[0])+abs(p[1]),p))
    # First try the unchanged master and all original attachment assertions.
    # Only if this fails, reuse fix10's exposed-end-only trimming fallback.
    for trim in (False,True):
        for delta in deltas:
            at = (anchor+delta).tolist()
            tool = np.array(master)
            removed = 0
            if trim:
                yy,xx = np.nonzero(tool[...,3]>0)
                cut = yy >= master.height-2
                covered = np.asarray(body)[yy+at[1],xx+at[0],3]>0
                y,x = yy[cut & ~covered],xx[cut & ~covered]
                removed = len(x)
                if not removed:
                    continue
                tool[y,x] = 0
            row = dict(id=fid)
            try:
                with contextlib.redirect_stdout(io.StringIO()):
                    full = cm.place_back_tool(Image.fromarray(tool),body,row,at)
            except AssertionError:
                assert row.get('visibility',{}).get('failures'), row
                trials.append(dict(delta=list(delta),trimmed_pixels=removed,visibility=row['visibility']))
                continue
            row.update(hair_centroid_px=centroid.tolist(),back_tool_top_left=at,
                       anchor_adjustment_px=list(delta),trimmed_pixels=removed,attachment_trials=trials)
            Image.fromarray(tool).save(OUT/'source'/f'{fid}-back-tool.png')
            return full,row
    raise AssertionError((fid,'No connected weapon within +/-3',trials))


def build_frames():
    for folder in ('frames','source'):
        (OUT/folder).mkdir(exist_ok=True)
    shutil.copytree(BASE/'frames',OUT/'frames',dirs_exist_ok=True)
    for filename in ('timing.json','jump_fall.png'):
        shutil.copyfile(BASE/filename,OUT/filename)
    marks = {}
    for filename,ids in GROUPS:
        ratio = 2048/image(HERE/filename).width
        for fid in ids:
            m = MARKS[int(fid.split('_')[-1])]
            marks[fid] = [(np.array(p)*ratio).tolist() for p in
                          (m['head'],m['hands'][0],m['hip'],m['hip'])] + [600*ratio]
    bodies,records,split = cm.split_rows(GROUPS,marks,OUT/'source')
    templates = cm.hp.templates(cm.norm)
    run = read(BASE/'run-head.json')
    heads = {}
    for n in (4,7,27,31):
        row = run['frames'][n]; off = row['sample_offset']; top = row['after']['y']
        roi = [(105-off[0])*D,(top-off[1])*D,(136-off[0])*D,(top+23-off[1])*D]
        match = cm.norm.head_match(image(BASE/f'source/run48_{n}.png'),roi,templates,.36)
        heads[str(n)] = dict(roi=roi,match=match)
    write('head-references.json',heads)
    state = dict(split=split,frames={},target=run['target'])
    tone.reference_boxes = lambda: {}
    for record in records:
        fid = record['id']; i = int(fid.split('_')[-1]); m = MARKS[i]
        body = bodies[fid]; origin = np.array(record['body_crop_origin'])
        roi = np.array(m['head'])-np.tile(origin,2)
        scales = [heads[str(n)]['match']['scale'] for n in m['adj']]
        target_scale = sum(scales)/2
        before = cm.norm.head_match(body,roi,templates,(roi[3]-roi[1])/179)
        factor = target_scale/before['scale']
        for _ in range(6):
            scaled = cm.norm.resize_uniform(body,factor)
            match = cm.norm.head_match(scaled,roi*factor,templates,target_scale)
            errors = [100*(match['scale']/s-1) for s in scales]
            if max(map(abs,errors)) <= 3:
                break
            factor *= target_scale/match['scale']
        assert max(map(abs,errors)) <= 3, (fid,errors)
        endpoints = [sole(image(BASE/f'frames/run48_{n}.png')) for n in m['adj']]
        target_sole = (np.array(endpoints[0])*(1-m['t'])+np.array(endpoints[1])*m['t'])
        sample_offset = run['frames'][i]['sample_offset']
        foot = sole(scaled)
        offset = np.rint((target_sole-np.array(sample_offset))*D-np.array(foot)).astype(int)
        for attempt in range(5):
            layer = Image.new('RGBA',(1000,800));layer.alpha_composite(scaled,tuple(offset))
            sampled,_ = prior.sample_run(layer,sample_offset,(228,135))
            error = target_sole-np.array(sole(sampled))
            if abs(error[0])<=.5 and error[1]==0:
                break
            offset += np.rint(error*D).astype(int)
        assert abs(error[0])<=.5 and error[1]==0,(fid,'sole',error)
        hip = round((m['hip'][1]-origin[1])*factor+offset[1])
        ankle = round((target_sole[1]-sample_offset[1]-14)*D)
        # Existing upper-body polygons keep low gloves rigid during leg warping.
        polygons = []
        for hx,hy in m['hands']:
            pts = np.array([[hx-38,hy-40],[hx+38,hy-40],[hx+38,hy+38],[hx-38,hy+38]])
            polygons.append(((pts-origin)*factor+offset).tolist())
        prior.HANDS[i] = polygons[0] if m['hands'][0][1]>m['hip'][1] else []
        if not prior.HANDS[i]:
            del prior.HANDS[i]
        desired = run['target']
        h = prior.head(sampled)
        dx = round((desired['mean_x']-h['x'])*D)
        dy = round((desired['y'][i]-h['y'])*D)
        candidates=[]
        for attempt in range(15):
            moved = prior.move_run(layer,dx,dy,i,hip=hip,ankle=ankle)
            pixel,_ = prior.sample_run(moved,sample_offset,(228,135))
            bx,by,bw,bh = match['box']
            hb = (np.array([bx,by,bx+bw,by+bh])+np.tile(offset+[dx,dy],2))/D+np.tile(sample_offset,2)
            box = tuple(int(v)+(-2 if j<2 else 3) for j,v in enumerate(hb))
            cloth = []
            for polygon in CLOTH.get(i,[]):
                points = (np.array(polygon)-origin)*factor+offset
                # Match the existing piecewise leg warp for semantic mask vertices.
                lower = points[:,1]>=hip
                weight = np.clip((ankle-points[:,1])/(ankle-hip),0,1)
                points[:,1] += np.where(lower,dy*weight,dy)
                points[:,0] += np.where(lower,dx*weight,dx)
                cloth.append((points/D+sample_offset).tolist())
            labels = labels_for(pixel,box,cloth_polygons=cloth)
            probe,_ = attach(pixel,labels,fid)
            h = prior.head(probe)
            ex,ey = desired['mean_x']-h['x'], desired['y'][i]-h['y']
            candidates.append((abs(ey)*4+abs(ex),dx,dy,moved,pixel,h,box,labels))
            if abs(ey)<=.5 and abs(ex)<=.25:
                break
            dy += round(ey*D) if abs(ey)>.5 else 0
            dx += (round(ex*D) if abs(ex)>1 else (1 if ex>0 else -1)) if abs(ex)>.25 else 0
        _,dx,dy,moved,pixel,h,box,labels = min(candidates,key=lambda c:c[0])
        assert abs(h['y']-desired['y'][i])<=.5 and abs(h['x']-desired['mean_x'])<=.5,(fid,h)
        assert sole(pixel)==sole(sampled),(fid,'warp moves support sole')
        assert np.array_equal(np.asarray(moved)[ankle:],np.asarray(layer)[ankle:])
        armor_reclassified = 0
        if i == 30:
            # This reviewed raised kneepad crosses the generic scarf height band.
            yy,xx = np.indices(labels.shape)
            armor = (labels==4) & (xx>=130) & (xx<138) & (yy>=76) & (yy<90)
            armor_reclassified = int(armor.sum())
            assert armor_reclassified == 9
            labels[armor] = 0
        reference_image,reference_labels,ref_audit = reference(m['adj'])
        original = tone.head_box,tone.materials,tone.idle_reference
        tone.head_box = lambda *a,**kw: box
        tone.materials = lambda *a,**kw: labels.copy()
        tone.idle_reference = lambda: (reference_image,reference_labels)
        try:
            corrected,actual_labels,tone_record = tone.correct(pixel,fid)
        finally:
            tone.head_box,tone.materials,tone.idle_reference = original
        assert np.array_equal(actual_labels,labels)
        full,weapon = attach(corrected,labels,fid)
        full.save(OUT/'frames'/f'{fid}.png')
        assert prior.head(full)==h and sole(full)==sole(pixel),(fid,h,prior.head(full),sole(pixel),sole(full))
        moved.save(OUT/'source'/f'{fid}-warped.png')
        layer.save(OUT/'source'/f'{fid}-placed.png')
        pixel.save(OUT/'source'/f'{fid}-tone-input.png')
        corrected.save(OUT/'source'/f'{fid}-body-corrected.png')
        Image.fromarray(labels).save(OUT/'source'/f'{fid}-material-labels.png')
        reference_image.save(OUT/'source'/f'{fid}-reference.png')
        Image.fromarray(reference_labels).save(OUT/'source'/f'{fid}-reference-labels.png')
        state['frames'][fid] = dict(source=record,landmarks=m,head_before=before,head_after=match,
            head_errors_pct=errors,factor=factor,body_offset=offset.tolist(),sample_offset=sample_offset,
            hip_source_y=hip,ankle_source_y=ankle,dx_source_px=dx,dy_source_px=dy,
            head=h,target_head_y=desired['y'][i],target_head_x=desired['mean_x'],
            sole=sole(full),target_sole=target_sole.tolist(),head_box=box,
            references=ref_audit,tone=tone_record,weapon=weapon,
            protected_kneepad_pixels_from_scarf=armor_reclassified)
        write('build-state.json',state)
        print(fid,'head',h,'sole',sole(full),'weapon',weapon['anchor_adjustment_px'],flush=True)
    return state


def previews():
    manifest = read(preview.GAME/'manifest.json')
    old = prior.game_run(manifest)
    new = [image(OUT/f'frames/run48_{i}.png') for i in range(48)]
    state = read(OUT/'build-state.json')
    pivot = manifest['clips']['run'].get('pivot',manifest['character_canvas']['pivot'])
    renders = []
    original = preview.PIVOT
    preview.PIVOT = tuple(pivot)
    try:
        for tick in range(96):
            i = tick%48
            pair = Image.new('RGB',(1280,720),preview.BG)
            for col,(side,frames) in enumerate((('NOW',old),('NEW',new))):
                panel = preview.render_frame(frames[i],0.,f'{side} | run48_{i} | tick {tick+1}',
                                             0.,pixel_text=True,canvas_width=320)
                line = round((330-pivot[1]+state['target']['mean_y'])*2)
                ImageDraw.Draw(panel).line((60,line,580,line),fill=(220,120,120))
                pair.paste(panel,(col*640,0))
            renders.append(pair)
    finally:
        preview.PIVOT = original
    files = base.save_pair('run_compare',renders[::2])
    write('preview-timing.json',dict(files=files,cycles=2,source_ticks=96,
          inherited_timing_sha256=hashlib.sha256((OUT/'timing.json').read_bytes()).hexdigest()))
    # Every source frame is reviewed, including odd ticks omitted by GIF sampling.
    (OUT/'review').mkdir(exist_ok=True)
    def sheet(ids,path,columns):
        tile_w,tile_h = 600,374
        canvas = Image.new('RGB',(columns*tile_w,math.ceil(len(ids)/columns)*tile_h),preview.BG)
        draw = ImageDraw.Draw(canvas)
        for k,i in enumerate(ids):
            x,y = (k%columns)*tile_w,(k//columns)*tile_h
            for col,(side,frames) in enumerate((('NOW',old),('NEW',new))):
                crop = frames[i].crop((60,20,160,134))
                assert np.count_nonzero(np.asarray(crop)[...,3])==np.count_nonzero(np.asarray(frames[i])[...,3])
                cropped = crop.resize((300,342),Image.Resampling.NEAREST)
                canvas.paste(cropped,(x+col*300,y+28),cropped)
                draw.text((x+col*300+8,y+8),f'{side} run48_{i}',fill=preview.TEXT)
        canvas.save(path)
    sheet(list(range(2,9))+list(range(25,33)),OUT/'run-knees.png',3)
    for start in range(0,48,8):
        sheet(list(range(start,start+8)),OUT/'review'/f'run-{start:02}.png',2)
    return old,new


def brightness(frames,state):
    def mean(im):
        a = np.asarray(im)
        return float((a[...,:3]@tone.LUMA)[a[...,3]>0].mean())
    rows = {}
    for i in CHANGED:
        row = state['frames'][f'run48_{i}']
        neighbors = [frames[(i-1)%48],frames[(i+1)%48]]
        target = sum(map(mean,neighbors))/2
        endpoint_target = sum(mean(image(BASE/f'frames/run48_{j}.png')) for j in MARKS[i]['adj'])/2
        body = image(OUT/'source'/f'run48_{i}-body-corrected.png')
        labels = np.array(Image.open(OUT/'source'/f'run48_{i}-material-labels.png'))
        reference_im = image(OUT/'source'/f'run48_{i}-reference.png')
        reference_labels = np.array(Image.open(OUT/'source'/f'run48_{i}-reference-labels.png'))
        current = tone.stats(body,labels) | tone.stats(body,labels,tone.HAIR)
        targets = tone.stats(reference_im,reference_labels) | tone.stats(reference_im,reference_labels,tone.HAIR)
        materials = {name:dict(mean=v['mean'],reference_mean=targets[name]['mean'],
                              error=v['mean']-targets[name]['mean'],pixels=v['n'],
                              reference_pixels=targets[name]['n']) for name,v in current.items()}
        rows[str(i)] = dict(mean=mean(frames[i]),neighbor_target=target,error=mean(frames[i])-target,
                           endpoint_target=endpoint_target,endpoint_error=mean(frames[i])-endpoint_target,
                           materials=materials)
    return rows


def check_outputs(integrity=True):
    import check_tracks
    state = read(OUT/'build-state.json')
    old = prior.game_run(read(preview.GAME/'manifest.json'))
    new = [image(OUT/f'frames/run48_{i}.png') for i in range(48)]
    fixed = [image(BASE/f'frames/run48_{i}.png') for i in range(48)]
    _,head_metrics = prior.run_checks(new,state['target'])
    unchanged=[]
    assert {p.name for p in (BASE/'frames').glob('*.png')}=={p.name for p in (OUT/'frames').glob('*.png')}
    for path in (BASE/'frames').glob('*.png'):
        if path.stem not in {f'run48_{i}' for i in CHANGED}:
            assert path.read_bytes()==(OUT/'frames'/path.name).read_bytes(),path.name
            unchanged.append(path.name)
    assert (BASE/'timing.json').read_bytes()==(OUT/'timing.json').read_bytes()
    assert (BASE/'jump_fall.png').read_bytes()==(OUT/'jump_fall.png').read_bytes()
    for i in CHANGED:
        fid=f'run48_{i}'; row=state['frames'][fid]
        assert (OUT/'frames'/f'{fid}.png').read_bytes()!=(BASE/'frames'/f'{fid}.png').read_bytes()
        assert max(map(abs,row['head_errors_pct']))<=3
        assert max(map(abs,row['weapon']['anchor_adjustment_px']))<=3
        assert not row['weapon']['visibility']['failures']
        assert abs(row['sole'][0]-row['target_sole'][0])<=.5 and row['sole'][1]==row['target_sole'][1]
        layer=image(OUT/'source'/f'{fid}-placed.png'); moved=image(OUT/'source'/f'{fid}-warped.png')
        assert np.array_equal(np.asarray(layer)[row['ankle_source_y']:],np.asarray(moved)[row['ankle_source_y']:])
        pixel,_=prior.sample_run(moved,row['sample_offset'],(228,135))
        assert pixel.tobytes()==image(OUT/'source'/f'{fid}-tone-input.png').tobytes()
        assert sole(pixel)==sole(new[i])
        body=image(OUT/'source'/f'{fid}-body-corrected.png')
        record=dict(id=fid)
        with contextlib.redirect_stdout(io.StringIO()):
            output=cm.place_back_tool(image(OUT/'source'/f'{fid}-back-tool.png'),body,record,row['weapon']['back_tool_top_left'])
        assert output.tobytes()==new[i].tobytes()
    for meta in read(OUT/'preview-timing.json')['files']:
        factor=meta['speed_divisor']
        delays=[(30 if i%2==0 else 40)*factor for i in range(48)]
        delays[-1]+=500*factor
        assert delays==meta['durations_ms']
        with Image.open(OUT/meta['file']) as gif:
            assert gif.n_frames==48 and gif.info['loop']==0
            for i,delay in enumerate(delays):
                gif.seek(i)
                assert gif.info['duration']==delay
                assert hashlib.sha256(gif.convert('RGB').tobytes()).hexdigest()==meta['decoded_rgb_sha256'][i]
    tracks={name:check_tracks.analyze(frames,variant=variant) for name,frames,variant in
            [('NOW',old,'now'),('FIX18',fixed,'fix18'),('NEW',new,'new')]}
    write('tracks.json',tracks)
    check_tracks.plot(tracks['NOW'],tracks['NEW'],OUT/'knee-track.png')
    result=dict(head=head_metrics,unchanged_frames=unchanged,timing_byte_identical=True,
                brightness=brightness(new,state),tracks=tracks,integrity_checked=integrity)
    result['failures'] = deepcopy(tracks['NEW']['failures'])
    for kind,n in tracks['NEW']['unknown_by_kind'].items():
        if n:
            result['failures'].append(dict(kind=kind,unknown_observations=n))
    for i,row in result['brightness'].items():
        if abs(row['error'])>4:
            result['failures'].append(dict(kind='brightness',frame=int(i),error=row['error'],limit=4))
    result['accepted'] = not result['failures']
    if integrity:
        baseline=read(OUT/'baseline.json')
        paths={p.relative_to(ROOT).as_posix() for folder in (ROOT/'game',SOURCE)
               for p in folder.rglob('*') if p.is_file() and not p.is_relative_to(OUT)}
        assert paths==set(baseline),'Protected inventory changed'
        for path,digest in baseline.items():
            assert hashlib.sha256((ROOT/path).read_bytes()).hexdigest()==digest,path
        for name,args in [('branch',['branch','--show-current']),('head',['rev-parse','HEAD'])]:
            assert subprocess.check_output(['git',*args],cwd=ROOT,encoding='utf-8').strip()==(OUT/f'initial-{name}.txt').read_text(encoding='utf-8').strip()
        result.update(game_files=sum(p.startswith('game/') for p in paths),protected_files=len(paths),branch_and_head_unchanged=True)
    write('verification.json',result)
    return result


def report(result):
    state=read(OUT/'build-state.json'); tracks=result['tracks']; new=tracks['NEW']
    lines=['# fix19 replacement knee frames for the run preview — 2026-11-15','','**Result: failed acceptance. Do not integrate this preview.**',
           '', 'Completed the five replacement frames from the specified sources, but knees and hands still jump between poses. Some jumps are larger than fix18. Over-limit and unreliably measurable items remain flagged.',
           '', 'All writes stayed within final_move/fix19/. No network, image generation, browser, computer-use, changes to game/, commits, pushes or branch switches. Offline inspection only; game feel unconfirmed.',
           '', '## Scope and implementation', '',
           '- run48_5/6 use left/right runA_body_c1; run48_28/29/30 use left/middle/right runB_body_c2. Indices are zero-based. Positions are 1/3 and 2/3 from 4→7, and 1/4, 1/2 and 3/4 from 27→31.',
           '- build_fix19.py imports fix18, reusing compose_move.split_rows, normalize_combo.head_match/resize_uniform, fix18.sample_run/move_run, head_path.warp_body, tone_correct.correct, compose_move.place_back_tool and fix16.save_pair. check_tracks.py only measures and plots.',
           '- At source resolution, align head scale to the two endpoint template scales, then sample through the existing 120px run pipeline at fix18 density. 120px denotes standing character art scale. The run canvas stays 228×135, without stretching the image to height 120.',
           '- Workwear uses fix16/fix15 saturation classification. Group A adds visually verified trouser polygons excluding pads, belt and boots. Freeze labels before tone_correct. Pool pixels of the same material from fix18 endpoints 4/7 or 27/31. Exclude the weapon with the conservative cyan-region rule from tone_references, which also excludes a small adjacent scarf area.',
           '- Use default tone_correct mapping and dark clothing brightness cap. Keep the algorithm and corrected labels unchanged rather than tuning whole-frame means.',
           '- On frame 30 the raised pad enters the generic scarf height band. Visual inspection found 9 pale pad pixels mislabeled as scarf. Exclude them before recoloring to preserve the sampled colors. Neighboring endpoint pads lie outside that band. No overall brightening or displacement of the pad.',
           '', '## Head, soles and back weapon', '',
           f"Across 48 frames maximum crown target error is {result['head']['y_target_max']:.6f}px ≤0.5. Head x range is {result['head']['x_range']:.6f}px ≤1. As in fix18, x is the centroid of all opaque pixels in the top 16 rows from the first opaque row, including visible weapon pixels. Measure after reattaching the weapon.",
           '', '| Frame | Head scale errors vs endpoints % | Crown y/target y | Sole (x,y)/target x | Weapon offset | Cut-end pixels trimmed |',
           '|---|---|---|---|---|---:|']
    for i in CHANGED:
        r=state['frames'][f'run48_{i}'];w=r['weapon']
        lines.append(f"| {i} | {' / '.join(f'{v:+.3f}' for v in r['head_errors_pct'])} | {r['head']['y']}/{r['target_head_y']:.3f} | ({r['sole'][0]:.3f},{r['sole'][1]})/{r['target_sole'][0]:.3f} | {w['anchor_adjustment_px']} | {w['trimmed_pixels']} |")
    lines += ['', 'Measure sole x as the mean pixel x in the lowest opaque row, with y from that row. All four endpoints have y=132, but 4→7 goes from x128.5→105 and 27→31 from x117.5→99.5; one x cannot equal two different endpoints. Follow the support-foot x path at the specified phases (error ≤0.5px) with y exactly 132. This checks the ground-contact path, without claiming fixed screen x in place or zero world-space sliding. All source RGBA at/below the ankle matches before and after warp_body.',
              '', 'Anchor the weapon at frozen hair-label centroid+(-21,-8), searching only ±3px. Keep assertions on original and visible single components, body connection, total and lower-half overlap ≥6, and hidden cut ends. The fallback from fix10/build_roll deletes only exposed pixels in the final two rows; despite the task reference, fix17 itself has no trim implementation. None of the five frames needed trimming.',
              '', '## Knees and hands', '',
              'For both pads, measure centroids of four-connected components with Y>145, RGB range<75 and y∈[73,109). Manually reviewed seeds select components, but measured coordinates come from actual pixels. Old and new use identical thresholds including the 47→0 seam. A/B denote continuous image branches. Occluded crossings prevent reliable anatomical identity, so these are not full left/right leg tracks. Leave occlusions blank and mark unknowns separately; unknowns do not pass.',
              '', 'For hands, measure the centroid of glove-colored pixels in a visually selected 9×9 window. Gloves and belt share colors, so overlapping areas cannot be reliably segmented. This estimates a glove sample, without validating the full palm center.',
              'For NEW28–30 the originals also establish which arm is near/far. The high hand in 28 and low hand in 29 are the same near hand; both hands are visible in 29. Checks use that correspondence rather than pairing by vertical order. Slightly visible dark pads in NEW28/29 fall below the fixed threshold. Mark them unknown rather than occluded.',
              '', '| Comparison | Maximum adjacent knee displacement | Maximum hand sample displacement | Unknown knees/hands |',
              '|---|---:|---:|---|']
    for name,t in tracks.items():
        lines.append(f"| {name} | {t['maxima']['knees']:.3f} | {t['maxima']['hands']:.3f} | {t['unknown_by_kind']['knees']}/{t['unknown_by_kind']['hands']} |")
    lines += ['', 'NEW over-limit details (px):', '', '| Type | Branch | Frames | Displacement | Limit |', '|---|---:|---|---:|---:|']
    for f in new['failures']:
        lines.append(f"| {'Pad' if f['kind']=='knees' else 'Glove sample'} | {f['track']+1} | {f['from_frame']}→{f['to_frame']} | {f['distance']:.3f} | {f['limit']} |")
    lines += ['', 'Transitions 5→6 and 28→29 still substantially exceed limits. The fixed source poses did not supply small enough steps. No local redrawing or per-joint warping was added to force the values. Over-limit hand motion at 7→8, 9→10, 14→15 and 38→39 already exists in fix18 and falls outside the five permitted edits.',
              '', '### Knee-pad positions over 48 frames', '', 'Coordinates (x,y) in art px. NOW=current game, FIX18=inherited baseline, NEW=replacements. "Occluded" means visually verified occlusion; "unknown" is distinct.',
              '', '| Frame | NOW A | NOW B | FIX18 A | FIX18 B | NEW A | NEW B |',
              '|---:|---|---|---|---|---|---|']
    def point(p):
        return f"({p['point'][0]:.3f},{p['point'][1]:.3f})" if p['point'] else ('Occluded' if p['state']=='occluded' else 'Unknown')
    for i in range(48):
        cells=[point(p) for name in ('NOW','FIX18','NEW') for p in tracks[name]['rows'][i]['knees']]
        lines.append(f"| {i} | {' | '.join(cells)} |")
    lines += ['', '## Brightness', '',
              'Whole-frame brightness is the mean Y=0.299R+0.587G+0.114B of all alpha>0 pixels including the weapon. Direct neighbors are i−1/i+1 in the final NEW loop. The means of fixed color-reference endpoints 4/7 and 27/31 are listed separately.',
              '', '| Frame | NEW mean | Direct neighbor mean | Difference | ±4 | Fixed endpoint difference |', '|---:|---:|---:|---:|---|---:|']
    for i,r in result['brightness'].items():
        lines.append(f"| {i} | {r['mean']:.3f} | {r['neighbor_target']:.3f} | {r['error']:+.3f} | {'Pass' if abs(r['error'])<=4 else 'Fail'} | {r['endpoint_error']:+.3f} |")
    lines += ['', 'Compare like materials using frozen labels. Below: NEW mean minus fixed endpoint mean for that material:', '',
              '| Frame | Material | NEW | Reference | Difference | NEW/reference pixel count |', '|---:|---|---:|---:|---:|---|']
    for i,r in result['brightness'].items():
        for name,m in r['materials'].items():
            lines.append(f"| {i} | {name} | {m['mean']:.3f} | {m['reference_mean']:.3f} | {m['error']:+.3f} | {m['pixels']}/{m['reference_pixels']} |")
    lines += ['', 'Material proportions affect whole-frame means, but they do not explain away this failure. Dark clothing is substantially darker even within the same material. The original tone_correct cap and palette mapping are unchanged. The measured errors remain failures.',
              '', '## Outputs and recheck', '',
              '- run_compare.gif and run_compare_slow4.gif: NOW/NEW in place for two loops, 96 ticks, sampled every 2 ticks into 48 GIF frames. Normal alternates 30/40ms and pauses an additional 500ms on the final frame before looping. Slow multiplies all durations by 4. A fixed line marks the crown reference. All decoded GIF frame hashes and durations were verified.',
              '- run-knees.png compares old/new frames 2–8 and 25–32 at exact 3× nearest-neighbor. Six review/ pages cover all 48 frames including odd frames omitted from GIFs. knee-track.png plots x/y for both pads, old and new.',
              '- frames/ retains all 65 fix18 frames. Only the specified five change. The other 60, including 43 running frames, have identical PNG bytes. timing.json and jump_fall.png are byte-identical. New GIF metadata is in preview-timing.json.',
              f"- Starting/ending SHA256 and inventories match for {result.get('game_files','not rechecked')} files in game/ and {result.get('protected_files','not rechecked')} existing files across game+source. Branch and HEAD are unchanged. Existing uncommitted edits were preserved.",
              '- tracks.json, build-state.json and verification.json store per-frame checks, source coordinates, frozen-label statistics and failures. accepted=false; --check should return 1.',
              '', '```powershell', '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix19/build_fix19.py --check', '```',
              '', '## Frame inspection', '',
              (OUT/'visual-review.md').read_text(encoding='utf-8') if (OUT/'visual-review.md').exists() else 'Pending.',
              '', 'The preview fails some acceptance conditions. The fix is unconfirmed, with no interactive game test or assessment of feel.','']
    (OUT/'report.md').write_text(tone.english_material_names('\n'.join(lines)),encoding='utf-8')


if __name__ == '__main__':
    if '--check' not in sys.argv and '--preview' not in sys.argv:
        build_frames()
    if '--check' not in sys.argv:
        previews()
    if '--frames' not in sys.argv:
        result=check_outputs()
        report(result)
        print(json.dumps(dict(accepted=result['accepted'],failure_count=len(result['failures']),
                              game_files=result['game_files']),ensure_ascii=True),flush=True)
        sys.exit(0 if result['accepted'] else 1)
