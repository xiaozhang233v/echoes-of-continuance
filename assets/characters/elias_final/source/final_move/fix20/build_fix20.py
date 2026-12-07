"""Offline run-v2 adapter of fix18; every write stays in fix20. Python -B."""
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
sys.path.insert(0, str(HERE/'fix19'))
import build_fix19 as helpers

prior, base, cm, tone = helpers.prior, helpers.base, helpers.cm, helpers.tone
np, Image, ROOT, preview = prior.np, prior.Image, prior.ROOT, prior.preview
from PIL import ImageDraw
for module in (helpers, prior, prior.previous, base, base.base, base.base.prior,
               base.base.prior.prior, base.base.prior.prior.previous, base.old):
    module.OUT = OUT
read, write, image = prior.read, prior.write, prior.image
BASE, D = HERE/'fix18', prior.DENSITY
IDS = [f'R{i+1}' for i in range(16)]


def protected():
    baseline = read(OUT/'baseline.json')
    paths = {p.relative_to(ROOT).as_posix() for folder in (ROOT/'game', SOURCE)
             for p in folder.rglob('*') if p.is_file() and not p.is_relative_to(OUT)}
    assert paths == set(baseline), ('Protected inventory changed', paths ^ set(baseline))
    for name, digest in baseline.items():
        assert hashlib.sha256((ROOT/name).read_bytes()).hexdigest() == digest, name
    for name, args in [('branch',['branch','--show-current']), ('head',['rev-parse','HEAD'])]:
        assert subprocess.check_output(['git',*args],cwd=ROOT,encoding='utf-8').strip() == (OUT/f'initial-{name}.txt').read_text(encoding='utf-8').strip()
    before=(OUT/'initial-status.txt').read_text(encoding='utf-8').splitlines()
    after=subprocess.check_output(['git','status','--porcelain=v1','--untracked-files=all'],cwd=ROOT,encoding='utf-8').splitlines()
    prefix=OUT.relative_to(ROOT).as_posix()+'/'
    assert {r for r in before if prefix not in r}=={r for r in after if prefix not in r}, 'Git status changed outside fix20'
    return dict(game_files=sum(p.startswith('game/') for p in paths), protected_files=len(paths),
                game_sha256_unchanged=True, source_outside_fix20_unchanged=True,
                git_status_outside_fix20_unchanged=True,branch_and_head_unchanged=True)


def build_frames():
    for folder in ('frames','source'):
        (OUT/folder).mkdir(exist_ok=True)
    # Inherited PNG bytes are preserved, including all non-run drawings.
    shutil.copytree(BASE/'frames', OUT/'frames', dirs_exist_ok=True)
    shutil.copyfile(BASE/'jump_fall.png', OUT/'jump_fall.png')
    manifest = read(preview.GAME/'manifest.json')
    landmark_data = read(OUT/'landmarks.json')
    marks = {row['id']:row for row in landmark_data['frames']}
    groups = [('v32/raw/runK1_body_c1.png',IDS[:8]),('v32/raw/runK2_body_c1.png',IDS[8:])]
    split_marks = {fid: [(np.array(m[k])*2048/2172).tolist() for k in ('head','hip','hip','hip')]+[600*2048/2172]
                   for fid,m in marks.items()}
    bodies, records, split = cm.split_rows(groups,split_marks,OUT/'source')
    templates = cm.hp.templates(cm.norm)
    run = read(BASE/'run-head.json')
    refs = []
    for n in (0,6,12,18,24,30,36,42):
        row=run['frames'][n]; off=row['sample_offset']; top=row['after']['y']
        roi=[(105-off[0])*D,(top-off[1])*D,(136-off[0])*D,(top+23-off[1])*D]
        match=cm.norm.head_match(image(BASE/f'source/run48_{n}.png'),roi,templates,.36)
        refs.append(dict(frame=n,match=match))
    target_scale=float(np.median([r['match']['scale'] for r in refs]))
    # A phase centred in R4's support interval accommodates three-tick holds.
    target=dict(mean_y=27.,mean_x=run['target']['mean_x'],amplitude=1.,phase_tick=10.,
                y=[27+math.cos(4*math.pi*(t-10)/48) for t in range(48)],hip_x=114.,ground_y=132)
    state=dict(frames={},split=split,head_references=refs,target_head_scale=target_scale,
               source_px_per_art_px=D,target=target,identity_caveat=landmark_data['identity_caveat'])
    only=sys.argv[sys.argv.index('--only')+1] if '--only' in sys.argv else None
    if only:state=read(OUT/'build-state.json')
    reference_image,reference_labels,ref_audit=helpers.reference([0,6,12,18,24,30,36,42])
    reference_image.save(OUT/'source/reference.png')
    Image.fromarray(reference_labels).save(OUT/'source/reference-labels.png')
    state['tone_references']=ref_audit
    tone.reference_boxes=lambda: {}
    for i,record in enumerate(records):
        fid=record['id']; m=marks[fid]; body=bodies[fid]
        if only and fid!=only:continue
        origin=np.array(record['body_crop_origin']); roi=np.array(m['head'])-np.tile(origin,2)
        before=cm.norm.head_match(body,roi,templates,(roi[3]-roi[1])/179)
        factor=target_scale/before['scale']
        for attempt in range(8):
            scaled=cm.norm.resize_uniform(body,factor)
            match=cm.norm.head_match(scaled,roi*factor,templates,target_scale)
            error=100*(match['scale']/target_scale-1)
            if abs(error)<=2:
                break
            factor*=target_scale/match['scale']
        assert abs(error)<=2, (fid,'head scale',error)
        # Native source placement fixes the anatomical hip x, independently of head.
        sample_offset=[0,0]
        hip_local=(np.array(m['hip'])-origin)*factor
        offset=np.array([114*D-hip_local[0],round(132*D-helpers.sole(scaled)[1])])
        for attempt in range(4):
            layer=prior.cc.affine(scaled,np.eye(2),[0,0],offset,(1000,800))
            sampled,_=prior.sample_run(layer,sample_offset,(228,135))
            ey=132-helpers.sole(sampled)[1]
            if ey==0:break
            offset[1]+=round(ey*D)
        hip=math.floor(hip_local[1]+offset[1]);ankle=round((132-14)*D)
        assert hip<ankle,(fid,hip,ankle)
        shoulder=round((m['head'][3]-origin[1])*factor+offset[1]+5*D)
        assert shoulder<hip
        # Reuse fix18's exact horizontal band warp on the torso: head rigid,
        # pelvis and everything below it fixed. The vertical leg warp follows.
        prior.HANDS.pop(i,None)
        dx=0
        polygons=[]
        for hand in m['hands']:
            if hand is None:continue
            hx,hy=hand
            if (hy-origin[1])*factor+offset[1]+20*factor>=hip:
                pts=np.array([[hx-23,hy-24],[hx+23,hy-24],[hx+23,hy+24],[hx-23,hy+24]])
                polygons.append(((pts-origin)*factor+offset).tolist())
        desired_y=target['y'][3*i+1]
        dy=round((desired_y-prior.head(sampled)['y'])*D)
        candidates=[]
        for attempt in range(30):
            shifted_polygons=[]
            for p in polygons:
                p=np.array(p);p[:,0]+=dx*np.clip((hip-p[:,1])/(hip-shoulder),0,1)
                shifted_polygons.append(p.tolist())
            change=dict(dy_px=dy,hip_y_px=hip,ankle_y_px=ankle,upper_body_polygons_px=shifted_polygons)
            horizontal=prior.move_run(layer,dx,0,i,hip=shoulder,ankle=hip)
            moved=cm.hp.warp_body(horizontal,change)
            pixel,_=prior.sample_run(moved,sample_offset,(228,135))
            bx,by,bw,bh=match['box']
            hb=(np.array([bx,by,bx+bw,by+bh])+np.tile(offset+[dx,dy],2))/D
            box=tuple(int(v)+(-2 if j<2 else 3) for j,v in enumerate(hb))
            labels=helpers.labels_for(pixel,box)
            # Clothing is neutral regardless of its source brown cast. Leather
            # is limited to reviewed belt/strap/gaiter/glove polygons.
            eligible=np.isin(labels,[1,2]);labels[eligible]=1
            def transform(points, rigid=False):
                points=(np.array(points,dtype=float)-origin)*factor+offset
                points[:,0]+=dx*np.clip((hip-points[:,1])/(hip-shoulder),0,1)
                weight=np.clip((ankle-points[:,1])/(ankle-hip),0,1)
                points[:,1]+=dy if rigid else dy*weight
                return points/D
            for polygon in m.get('leather',[]):
                stencil=Image.new('1',pixel.size)
                ImageDraw.Draw(stencil).polygon([tuple(p) for p in transform(polygon)],fill=1)
                labels[np.asarray(stencil)&eligible]=2
            # Pads are never scarf or cloth. Their source light metal stays intact.
            for pad in m['knees']:
                if pad is None:continue
                x,y=transform([pad])[0]
                yy,xx=np.indices(labels.shape); a=np.asarray(pixel)[...,:3].astype(float)
                armor=(abs(xx-x)<=4)&(abs(yy-y)<=5)&(a@tone.LUMA>130)&(np.ptp(a,axis=2)<75)
                labels[armor]=0
            # Back-tool anchor uses the frozen hair mask; connection assertions remain.
            probe,weapon=helpers.attach(pixel,labels,fid)
            h=prior.head(probe); ey=desired_y-h['y'];ex=target['mean_x']-h['x']
            candidates.append((abs(ey)*4+abs(ex),dx,dy,moved,pixel,box,labels,h))
            if abs(ey)<=.5 and abs(ex)<=.3:break
            if abs(ey)>.5:dy+=1 if ey>0 else -1
            if abs(ex)>.3:dx+=(round(ex*D) if abs(ex)>.8 else (1 if ex>0 else -1))
        _,dx,dy,moved,pixel,box,labels,h=min(candidates,key=lambda x:x[0])
        original=tone.head_box,tone.materials,tone.idle_reference
        tone.head_box=lambda *a,**kw:box
        tone.materials=lambda *a,**kw:labels.copy()
        tone.idle_reference=lambda:(reference_image,reference_labels)
        try:
            corrected,actual_labels,tone_record=tone.correct(pixel,fid)
        finally:
            tone.head_box,tone.materials,tone.idle_reference=original
        assert np.array_equal(labels,actual_labels)
        full,weapon=helpers.attach(corrected,labels,fid)
        assert prior.head(full)==h
        assert np.array_equal(np.asarray(layer)[ankle:],np.asarray(moved)[ankle:])
        full.save(OUT/'frames'/f'{fid}.png')
        for suffix,im in [('placed',layer),('warped',moved),('tone-input',pixel),('body-corrected',corrected),('material-labels',Image.fromarray(labels))]:
            im.save(OUT/'source'/f'{fid}-{suffix}.png')
        # Re-evaluate landmarks with the selected source warp, not last trial.
        def point(p,rigid=False):
            return None if p is None else transform([p],rigid)[0].tolist()
        art=dict(knees=[point(p) for p in m['knees']],hands=[point(p,True) for p in m['hands']],
                 hip=point(m['hip']),feet=[point(p) for p in m.get('feet',[])],
                 knee_occluded=[j for j,s in enumerate(m['knee_states']) if s=='occluded'],
                 hand_occluded=[j for j,s in enumerate(m['hand_states']) if s=='occluded'])
        state['frames'][fid]=dict(source=record,source_landmarks=m,landmarks_art=art,
            factor=factor,head_before=before,head_after=match,head_scale_error_pct=error,
            body_offset=offset.tolist(),sample_offset=sample_offset,head_box=box,
            shoulder_source_y=shoulder,hip_source_y=hip,ankle_source_y=ankle,
            dx_source_px=dx,dy_source_px=dy,
            upper_body_polygons_px=polygons,head=h,sole=helpers.sole(full),
            target_head_y=desired_y,tone=tone_record,weapon=weapon)
        state['frames'][fid]['head_calibration_trials']=[dict(score=c[0],dx=c[1],dy=c[2],head=c[-1]) for c in candidates]
        write('build-state.json',state)
        print(fid,'head',h,'hip',art['hip'],'scale error',round(error,3),flush=True)
    return state


def make_timing(state):
    timing=read(BASE/'timing.json')
    run=timing['new_clips']['run']
    old=deepcopy(run)
    frames=[]
    for i,fid in enumerate(IDS):
        ticks=old['frames'][3*i:3*i+3]
        f=deepcopy(ticks[0]);f.update(drawing=fid,ticks=3,frame_file=f'frames/{fid}.png',
            dx=sum(t['dx'] for t in ticks),dx_per_tick=[t['dx'] for t in ticks])
        frames.append(f)
    run.update(frames=frames,sheet='run.png',note='R1-R16, 3 ticks each; preview only',
               events=[dict(type='footstep',tick=t) for t in (24,45)])
    strip=Image.new('RGBA',(228*16,135))
    for i,fid in enumerate(IDS):strip.paste(image(OUT/f'frames/{fid}.png'),(228*i,0))
    strip.save(OUT/'run.png')
    # Keep fix18 metadata as provenance; explicit new preview metadata is separate.
    timing['fix20']=dict(source='fix18',run_pose_order=IDS,run_pose_ticks=[3]*16,
        original_run_tick_dx=[f['dx'] for f in old['frames']],original_run_tick_vx=[f['vx'] for f in old['frames']],
        contact_ticks=[24,45],contact_note='R9/R16 are the first unambiguous planted front-boot poses; R16 anticipates R1. R15 is anatomically ambiguous, so this is a preview contact choice, not a physical contact measurement.')
    return timing


def check_outputs(state,timing):
    from measure_preview import analyze,plot
    manifest=read(preview.GAME/'manifest.json')
    old=prior.game_run(manifest);new=[image(OUT/f'frames/{fid}.png') for fid in IDS]
    measurements=analyze(new,state,old)
    write('tracks.json',measurements);plot(measurements,OUT)
    inherited=read(BASE/'timing.json')
    for name,clip in inherited['new_clips'].items():
        if name!='run':assert clip==timing['new_clips'][name],name
    unchanged=[]
    for p in (BASE/'frames').glob('*.png'):
        assert p.read_bytes()==(OUT/'frames'/p.name).read_bytes(),p.name
        unchanged.append(p.name)
    assert (OUT/'jump_fall.png').read_bytes()==(BASE/'jump_fall.png').read_bytes()
    run=timing['new_clips']['run'];oldrun=inherited['new_clips']['run']
    assert run['vfx']==oldrun['vfx']
    assert run['events']==[dict(type='footstep',tick=t) for t in (24,45)]
    assert run['ticks']==48 and run['loop'] and [f['ticks'] for f in run['frames']]==[3]*16
    assert [dx for f in run['frames'] for dx in f['dx_per_tick']]==[f['dx'] for f in oldrun['frames']]
    assert [f['vx'] for f in run['frames'] for _ in range(3)]==[f['vx'] for f in oldrun['frames']]
    heads=[prior.head(im) for im in new]
    yerr=max(abs(heads[t//3]['y']-state['target']['y'][t]) for t in range(48))
    xrange=float(np.ptp([h['x'] for h in heads])); hips=[state['frames'][fid]['landmarks_art']['hip'][0] for fid in IDS]
    assert all(abs(x-114)<1e-8 for x in hips)
    brightness=[float((np.asarray(im)[...,:3]@tone.LUMA)[np.asarray(im)[...,3]>0].mean()) for im in new]
    head_matches={};templates=cm.hp.templates(cm.norm)
    for fid,im in zip(IDS,new):
        r=state['frames'][fid];assert abs(r['head_scale_error_pct'])<=2
        assert max(map(abs,r['weapon']['anchor_adjustment_px']))<=3
        assert not r['weapon']['visibility']['failures']
        row=dict(id=fid)
        with contextlib.redirect_stdout(io.StringIO()):
            composed=cm.place_back_tool(image(OUT/f'source/{fid}-back-tool.png'),image(OUT/f'source/{fid}-body-corrected.png'),row,r['weapon']['back_tool_top_left'])
        assert composed.tobytes()==im.tobytes()
        moved=image(OUT/f'source/{fid}-warped.png');cell,_=prior.sample_run(moved,r['sample_offset'],im.size)
        assert cell.tobytes()==image(OUT/f'source/{fid}-tone-input.png').tobytes()
        roi=(np.array(r['source_landmarks']['head'])-np.tile(r['source']['body_crop_origin'],2))*r['factor']
        roi+=np.tile(np.array(r['body_offset'])+[r['dx_source_px'],r['dy_source_px']],2)
        match=cm.norm.head_match(moved,roi,templates,state['target_head_scale'])
        match['error_pct']=100*(match['scale']/state['target_head_scale']-1)
        assert abs(match['error_pct'])<=2,(fid,match)
        head_matches[fid]=match
    for meta in timing['fix20']['files']:
        factor=meta['speed_divisor']
        expected=[(30 if i%2==0 else 40)*factor for i in range(meta['stored_frames'])]
        expected[-1]+=500*factor
        assert meta['durations_ms']==expected
        with Image.open(OUT/meta['file']) as gif:
            assert gif.n_frames==meta['stored_frames'] and gif.info['loop']==0
            for i,delay in enumerate(meta['durations_ms']):
                gif.seek(i);assert gif.info['duration']==delay
                assert hashlib.sha256(gif.convert('RGB').tobytes()).hexdigest()==meta['decoded_rgb_sha256'][i]
    result=dict(head_y_error_max=yerr,head_x_range=xrange,hip_x_range=float(np.ptp(hips)),
        head_scale_error_max=max(abs(r['error_pct']) for r in head_matches.values()),
        final_source_head_matches=head_matches,
        brightness=brightness,brightness_range=max(brightness)-min(brightness),
        unchanged_fix18_frames=unchanged,measurements=measurements,**protected())
    result['failures']=[]
    for name,value,limit in [('head_y',yerr,.50000001),('head_x',xrange,1),('brightness',result['brightness_range'],4)]:
        if value>limit:result['failures'].append(dict(kind=name,value=value,limit=limit))
    result['failures'].extend(measurements['failures'])
    result['accepted']=not result['failures'] and measurements.get('accepted',False)
    write('verification.json',result)
    return result


def report(state,timing,result):
    measurements=result['measurements'];support=measurements['support_motion']
    def point(p):
        return f"({p['point'][0]:.3f}, {p['point'][1]:.3f})" if p['point'] is not None else ('Occluded' if p['state']=='occluded' else 'Unmeasurable')
    lines=['# fix20 new run loop composite preview — 2026-11-15','',
        '**Preview complete. Some numerical checks failed. Do not integrate it as accepted.**','',
        'Offline preview only. No changes to game/, network, generative imaging, browser, computer-use, commits, pushes or branch switches. No interactive playtest or confirmation of feel.','',
        '## Implementation and preserved data','',
        '- New run sources are exclusively v32/raw/runK1_body_c1.png and runK2_body_c1.png, both natively 2172×724. Take R1–R16 in order without substitution or reordering. Split with existing compose_move.split_rows.',
        '- build_fix20.py imports fix18. From fix19 reuse only label and back-weapon helpers. Source head matching, resize_uniform, compose_combo.affine, head_path.warp_body, fix18.sample_run and tone_correct.correct all use existing processing. measure_preview.py and preview_outputs.py handle only measurements, plotting and previews.',
        f"- Canvas 228×135, existing run pivot [114,133], lowest sole row 132. Density {D:.12f} source px/art px. Align all 16 heads to the median template scale {state['target_head_scale']:.9f} from 8 evenly spaced current run phases. Maximum deviation {result['head_scale_error_max']:.6f}%, limit ±2%. build-state.json records all reference scales and match confidence.",
        '- Hips are marked visually on originals with uncertainty about ±4 source px in landmarks.json. Reuse affine to register marked hips at x=114 with sub-source-pixel precision. Place the fix18.move_run horizontal warp band between shoulder and hip lines so the head translates rigidly and x below the hip stays fixed. Then warp_body absorbs head y changes between hip and ankle. No joints are moved or repainted on finished pixel art.',
        '- Assign candidate clothing labels to dark clothing first. Only visually identified leather belts, shoulder straps, gloves and narrow leg wraps become brown leather. Protect skin, pads, scarf, boots and hair. Freeze labels before tone_correct. Pool same-material reference pixels from fix18 run frames 0/6/12/18/24/30/36/42 after excluding the back weapon. Use existing tone_correct defaults and the dark clothing cap.',
        '- Place the weapon at the frozen hair-label centroid+(-21,-8) and allow only ±3px candidates. Keep assertions for one original and visible component, body connection, overlap and hidden cut end. Use the existing "delete exposed pixels in the last two rows" fallback only when necessary. Actual trimming is in the table.',
        f"- Keep all {len(result['unchanged_fix18_frames'])} original fix18/frames PNGs as byte-identical inherited assets. Add 16 R frames for the new run. jump_fall.png retains its bytes, all non-run clip objects match, and run_start/run_stop are unchanged.",'',
        '## Timing and footstep events','',
        '- R1–R16 run for 3 ticks each in a 48-tick loop. Each frame retains vx [736.36,736.36] and dx 18.42 (sum of the old 3 ticks). dx_per_tick stays [6.14,6.14,6.14]. All 48 expanded speeds/displacements match individually. The run dust VFX object and game files are identical.',
        '- Footsteps move from 0/24 to 24/45, the starting ticks of R9/R16. R16 already shows forefoot support resembling R1 in the next cycle, moving the original tick0 event 3 ticks earlier. R15 overlap makes foot identity uncertain. This preview uses the first clear support pose without claiming exact physical contact. The model and original images differ; see per-frame notes.',
        '- timing.json retains fix18 old_clips, historical jump/dj timelines and files. This preview plays new_clips.run, with GIF metadata in fix20.files and transition measurements in fix20.transitions. The historical files field does not indicate that older jump/dj GIFs were generated here.','',
        '## Head, hips, brightness and rear weapon','',
        f"Target y(t)=27+cos(4π(t−10)/48), A=1px, once per step. Lowest positions at ticks 10/34 lie near mid-stance. Checks include all three ticks held per pose. Maximum error {result['head_y_error_max']:.6f}px (limit ≤0.5). Head x range {result['head_x_range']:.6f}px (limit ≤1), marked hip x range {result['hip_x_range']:.9f}px.",
        'Crown y is the first opaque row. x is the centroid of all opaque pixels in the first 16 rows starting there, including visible weapon pixels, as in fix18. Head scale uses source-resolution template matching. Match score cannot establish true anatomical dimensions.',
        f"Whole-frame brightness averages Y=0.299R+0.587G+0.114B for all alpha>0 pixels including the weapon. Maximum−minimum={result['brightness_range']:.6f} (limit ≤4), {'Pass' if result['brightness_range']<=4 else 'Fail'}. No exemptions for material proportions, relabeling or global brightening to narrow the range.",'',
        '| Frame / start tick | Head scale error % | Crown y / x | Hip (x,y) | Mean Y | Weapon adjustment (x,y) | Trimmed pixels |',
        '|---|---:|---|---|---:|---|---:|']
    for i,fid in enumerate(IDS):
        r=state['frames'][fid];w=r['weapon'];h=r['head'];hip=r['landmarks_art']['hip']
        lines.append(f"| {fid} / {i*3} | {result['final_source_head_matches'][fid]['error_pct']:+.4f} | {h['y']} / {h['x']:.4f} | ({hip[0]:.4f},{hip[1]:.4f}) | {result['brightness'][i]:.4f} | {w['anchor_adjustment_px']} | {w['trimmed_pixels']} |")
    if (OUT/'tone-options-experiment.json').exists():
        lines+=['','Diagnostics with existing tone_correct options left the final defaults intact. Ranges: polish=False 5.479614, skip_dark=True 6.389331, both 6.531604. None met ≤4. See tone-options-experiment.json. A 3×3 sample inside trousers on each of the 16 frames classified all 144 pixels as dark clothing class 1.']
    lines+=['','## Per-frame knee and fist measurements','',
        'Pad coordinates are centroids of four-connected blocks in lower-body rows y73–108 with Y>145 and RGB range<75. Source landmarks select actual components and supply no final positions. Fists use the glove-color centroid in 9×9 visually selected windows: local visible glove samples rather than full hand segmentation.',
        'Near/far identity is inferred from the model and visible connections. Generated art blends layers where limbs overlap, leaving some ambiguity. R12/R13 have visible dark far-pad fragments outside the fixed bright threshold; these are unmeasurable, not occluded. Their brighter near pads remain measurable. Exclude occluded pads from adjacent displacement. Occluded fists leave incomplete coverage.',
        f"Maximum adjacent knee displacement {measurements['maxima']['knees']:.6f}px (limit 8), fist displacement {measurements['maxima']['hands']:.6f}px (limit 10). Knees unmeasurable {measurements['unknown_by_kind']['knees']} times, occluded {measurements['occluded_by_kind']['knees']} times; fists unmeasurable {measurements['unknown_by_kind']['hands']} times, occluded {measurements['occluded_by_kind']['hands']} times. Includes the R16→R1 loop seam.",'',
        '| Frame | Near pad (x,y) | Far pad (x,y) | Near fist (x,y) | Far fist (x,y) |',
        '|---|---|---|---|---|']
    for r in measurements['rows']:
        lines.append(f"| {r['id']} | "+' | '.join(point(p) for kind in ('knees','hands') for p in r[kind])+' |')
    lines+=['','Over-limit measurements:','','| Type | Identity | Frames | Displacement px | Limit |','|---|---|---|---:|---:|']
    for r in measurements['distances']:
        if not r['passed']:
            lines.append(f"| {'Pad' if r['kind']=='knees' else 'Fist'} | {'Near' if r['track']==0 else 'Far'} | R{r['from_frame']}→R{r['to_frame']} | {r['distance']:.6f} | {r['limit']:g} |")
    old=measurements['NOW']
    lines+=['',f"Sampling the old run at the same 3-tick interval gives maximum pad displacement {old['three_tick_maxima']['knees']:.6f}px and fist displacement {old['three_tick_maxima']['hands']:.6f}px. Old tracks use fix19 screen-branch labels. Anatomical identity after occlusions cannot be assumed identical between versions. tracks.json stores all 48 old coordinates and all adjacent distances for 16 new frames.",'',
        '## Support foot sliding (reported only)','',
        f"Stored dx implies 18.42 art px per 3 ticks. vx×0.5/60×3 gives 18.409; the 0.011 difference comes from existing dx rounding, which was retained. The clear support intervals R1–R7 and R9–R14 provide {len(support['rows'])} measurements averaging {support['mean_backward_art_px']:.6f}px backward. Use sole pixel x centroid in the lowest two rows. Exclude ambiguous R15/R16 from continuous chains. Negative means forward motion. Ground registration produces a global lowest row of 132, without proving actual contact in every frame.",'',
        '| Frames | Actual backward px | Target backward px | Actual−target |','|---|---:|---:|---:|']
    for r in support['rows']:
        lines.append(f"| {r['from_frame']}→{r['to_frame']} | {r['backward_art_px']:.6f} | {r['expected_art_px']:.2f} | {r['difference_art_px']:+.6f} |")
    lines+=['','## Run start and stop transitions','',
        'Compare local poses after aligning each clip by its pivot. Replay root motion separately using inherited dx. The lowest sole can alternate feet and cannot identify one anatomical foot path.',
        '', '| Transition | Head Δ(x,y) px / distance | Lowest sole Δ(x,y) px / distance | Result |', '|---|---|---|---|']
    for r in timing['fix20']['transitions']:
        lines.append(f"| {r['before']['clip']}→{r['after']['clip']} | {r['head_delta']} / {r['head_distance']:.4f} | {r['lowest_sole_delta']} / {r['lowest_sole_distance']:.4f} | Pose discontinuity |")
    lines+=['','Retain run_start/run_stop as specified. The new run head/upper body and tucked legs still differ from existing endpoints. In particular, the braking transition cannot be considered seamless merely because the head curve meets its target.','',
        '## Output and validation','',
        '- run_compare.gif and run_compare_slow4.gif show current-game NOW and NEW in two columns, in place over two cycles/96 ticks with a fixed crown line. run_start_stop.gif uses inherited start 9 ticks + new run 96 + inherited stop 8 = 113 ticks, with displacement from stored dx.',
        '- Normal samples every 2 ticks, alternating 30/40ms with an extra 500ms on the final frame before looping. slow4 multiplies all delays by 4. This specified 35ms average cadence differs from exact 60Hz playback. All GIFs were decoded to verify frame RGB hashes, timing and loop flags.',
        '- run-sheet.png shows 16 complete canvases at 3× nearest-neighbor above their corresponding reference models. knee-track.png and run-head-path.png compare old/new tracks. review/ contains 16 independent review images plus start/stop transitions.',
        '- frames/: inherited material plus R1–R16. source/: original splits, warped sources, frozen material labels, before/after color correction and actual rear weapon. timing.json, build-state.json, tracks.json and verification.json hold reproducible measurements.',
        f"- Starting/ending inventories and SHA256: all {result['game_files']} game/ files unchanged, and all {result['protected_files']} existing game+source files unchanged. Branch and HEAD remained fixed and existing uncommitted work was preserved.",'',
        'Recheck from repository root (failed acceptance should return 1; structural/hash issues trigger assertions):','',
        '```powershell', '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix20/build_fix20.py --check', '```','',
        '## Frame inspection and remaining problem poses','',
        (OUT/'visual-review.md').read_text(encoding='utf-8') if (OUT/'visual-review.md').exists() else 'Individual visual reviews pending inclusion.','',
        'Result: completed offline previews and measurements using the required fixed sources. Brightness failures, pad/fist jumps and measurement gaps are retained. Game feel remains unconfirmed.','']
    (OUT/'report.md').write_text('\n'.join(lines),encoding='utf-8')


if __name__=='__main__':
    if '--check' in sys.argv or '--preview' in sys.argv:
        state=read(OUT/'build-state.json')
    else:
        state=build_frames()
    if '--frames' in sys.argv:sys.exit(0)
    if '--check' not in sys.argv:
        from preview_outputs import build
        timing=make_timing(state)
        extra=build(prior,OUT,state,timing)
        timing['fix20'].update(extra)
        write('timing.json',timing)
    timing=read(OUT/'timing.json')
    result=check_outputs(state,timing)
    report(state,timing,result)
    print(json.dumps({k:v for k,v in result.items() if k not in ('measurements','unchanged_fix18_frames','final_source_head_matches')},ensure_ascii=True),flush=True)
    sys.exit(0 if result['accepted'] else 1)
