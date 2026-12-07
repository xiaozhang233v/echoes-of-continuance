"""Preview-only fix11: reuse fix10, change only bm1/bm2, arc holds, and falls."""
import hashlib
import json
import math
import shutil
import sys
from copy import deepcopy
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
sys.path.insert(0, str(HERE / 'fix10'))
import build_fix10 as previous
from build_fix10 import old, np, Image, ImageDraw, cm, cc, tone, preview, vfx
SOURCE, ROOT, DENSITY, BG = previous.SOURCE, previous.ROOT, previous.DENSITY, previous.BG
old.OUT = previous.OUT = OUT
read, write, image = previous.read, previous.write, previous.image
SEQUENCES = previous.SEQUENCES
save_pair, review_pages, ticks_for, combo_ticks = previous.save_pair, previous.review_pages, previous.ticks_for, previous.combo_ticks

MARKS = {
    'bm1': dict(row='b',source_width=1402,head=[695,130,879,304],grip=[898,470],hip=[670,580],toe=[524,985],angle=-30,ref='b3',foot=[136,148],adj=['b2','b3'],hand=[[846,445],[874,429],[912,426],[933,444],[932,499],[913,517],[861,514],[842,496]]),
    'bm2': dict(previous.MARKS['bm2'],angle=150,source_width=1983),
    'F1': dict(row='j',source_width=1983,head=[510,119,633,242],grip=[489,275],hip=[489,408],toe=[507,716],ref='L3',foot=[103,157],adj=['L3','F2']),
    'F2': dict(row='j',source_width=1983,head=[1445,119,1568,242],grip=[1424,275],hip=[1424,408],toe=[1442,716],ref='L3',foot=[103,157],adj=['F1','j6']),
}

def build_mids():
    import detail_compare
    state = read(HERE/'fix10/build-state.json')
    track, alignment = deepcopy(state['track']), deepcopy(state['alignment'])
    track['frames'] = [r for r in track['frames'] if r['id'] not in ('bm1','bm2')]
    records = {r['id']:r for r in track['frames']}
    refcal = records['a3']['body_calibration']
    target_attack = refcal['head_after']['scale']/(1+refcal['head_error_pct']/100)
    target_jump = read(HERE/'fix6/move_scale.json')['frames']['L3']['head_after']['scale']
    source = OUT/'source';source.mkdir(exist_ok=True)
    templates=cm.hp.templates(cm.norm);master=image(SOURCE/'final_combo/tool_master.png')
    marks = {fid:[np.array(m['head'])*2048/m['source_width'],np.array(m['grip'])*2048/m['source_width'],
                 np.array(m['hip'])*2048/m['source_width'],np.array(m['toe'])*2048/m['source_width'],635*2048/m['source_width']] for fid,m in MARKS.items()}
    groups=[('v13/raw/bm1b_body_c1.png',['bm1']),('v12/raw/bmid_body_c1.png',[None,'bm2']),('v13/raw/fall_body_c1.png',['F1','F2'])]
    bodies, split_records, split = cm.split_rows(groups,marks,source)
    pad=math.ceil(2*DENSITY);top=cm.SIZE[1]+pad-int((cm.SIZE[1]+pad)/DENSITY)*DENSITY
    sampler_shift=np.array([1.,(pad-top)/DENSITY+1])
    drawings,audit={},{}
    for r in split_records:
        fid=r['id'];m=MARKS[fid];jump=m['row']=='j';deflect=m['row']=='d'
        body=bodies[fid];origin=np.array(r['body_crop_origin'])
        local=lambda p: np.array(p)-origin
        roi=np.array(m['head'])-np.tile(origin,2)
        target=target_jump if jump else target_attack
        before=cm.norm.head_match(body,roi,templates,(roi[3]-roi[1])/190)
        factor=target/before['scale']
        for _ in range(5):
            scaled=cm.norm.resize_uniform(body,factor)
            after=cm.norm.head_match(scaled,roi*factor,templates,target)
            error=100*(after['scale']/target-1)
            if abs(error)<=2: break
            factor*=target/after['scale']
        assert abs(error)<=2,(fid,error)
        calibration=dict(factor=factor,head_before=before,head_after=after,head_error_pct=error)
        size=(200,175) if jump else (228,139) if deflect else (304,151)
        shift=np.array([0,0] if jump else [48 if fid=='dm1' else 53,-25] if deflect else [22+alignment['pad_x'],-13])
        final_shift=sampler_shift+shift
        sampler=detail_compare.sampler('area_sharp') if jump else old.SAMPLER
        def sample(layer,tool=None):
            p,crop=sampler['combo_pixel'](layer,old.PALETTE,tool)
            canvas=Image.new('RGBA',size)
            if jump:
                px,_=old.SAMPLER['combo_point']((100*DENSITY,158*DENSITY),cm.SIZE,crop)
                canvas.alpha_composite(p,(round(100-px),158-p.height))
            else:
                canvas.alpha_composite(p,tuple(np.array(crop[:2])+shift))
            assert np.count_nonzero(np.asarray(canvas)[...,3])==np.count_nonzero(np.asarray(p)[...,3]),(fid,'clipping')
            return canvas
        sole=int(np.nonzero(np.asarray(scaled)[...,3]>127)[0].max())
        offset=np.rint([(m['foot'][0]-final_shift[0])*DENSITY-local(m['toe'])[0]*factor,
                        (m['foot'][1]-1-final_shift[1])*DENSITY-sole]).astype(int)
        if jump:
            # Existing compose_move.fix6 airborne hip registration, not a grounded rear toe.
            offset=np.rint([100*DENSITY-local(m['hip'])[0]*factor,158*DENSITY-1-sole]).astype(int)
        empty=Image.new('RGBA',cm.SIZE)
        def body_layer():
            result=Image.new('RGBA',cm.SIZE);result.alpha_composite(scaled,tuple(offset));return result
        layer=body_layer();base=sample(layer,empty)
        # Inspect a small region around the annotated rear toe; excludes the front boot.
        def foot(im):
            alpha=np.asarray(im)[...,3]>0;yy,xx=np.nonzero(alpha)
            if jump:
                # Touching boots cannot be split by an arbitrary x cutoff. Use
                # the reviewed source rear-toe marker, registered like the hip.
                return np.array([round(local(m['toe'])[0]*factor/DENSITY+offset[0]/DENSITY+final_shift[0]),yy.max()])
            rear=alpha.copy();rear[:m['foot'][1]-8]=False;rear[:,m['foot'][0]+7:]=False
            return np.array([np.nonzero(rear)[1].max(),yy.max()])
        if not jump:
            offset+=np.rint((np.array(m['foot'])-foot(base))*DENSITY).astype(int)
        layer=body_layer();base=sample(layer,empty)
        x,y,w,h=after['box']
        if jump:
            crop_bottom=math.floor((round(158*DENSITY)-1+pad-top)/DENSITY)+3
            final_shift=np.array([0.,(pad-top)/DENSITY+159-crop_bottom])
        head=(np.array([x,y,x+w,y+h])+np.tile(offset,2))/DENSITY+np.tile(final_shift,2)
        head=tuple(int(v)+(-2 if i<2 else 3) for i,v in enumerate(head))
        r.update(body_calibration=calibration,body_offset_px=offset.tolist(),head_adjustment=None,
                 angle=m.get('angle',0),layer='front' if not jump else 'behind',length_scale=.55 if not jump else 1.,width_scale=1.,
                 annotations_native=m,body_hip=local(m['hip']).tolist())
        hand_final=np.zeros(size[::-1],dtype=bool);tool_pixel=Image.new('RGBA',size)
        if not jump:
            grip=local(m['grip'])*factor+offset
            perspective=cc.PERSPECTIVE
            cc.PERSPECTIVE=perspective|{'bm1','bm2'}
            try:
                tool,matrix=cc.render_tool(master,track['master']['grip'],r,track['master']['shared_scale'],grip,cm.SIZE,DENSITY)
            finally:
                cc.PERSPECTIVE=perspective
            yy,xx=np.nonzero(np.asarray(tool)[...,3]>127)
            theta=math.radians(r['angle'])
            length=float((np.ptp(xx*math.cos(theta)+yy*math.sin(theta))+1)/DENSITY)
            assert abs(length-46*.55)<=.5,(fid,length)
            r['raster_length_art_px']=length
            composed=Image.alpha_composite(layer,tool)
            polygon=[local(p) for p in m['hand']]
            hm=Image.new('L',body.size);ImageDraw.Draw(hm).polygon([tuple(p) for p in polygon],fill=255)
            data=np.array(body);data[...,3]=np.minimum(data[...,3],np.asarray(hm))
            hand=Image.new('RGBA',cm.SIZE);hand.alpha_composite(cm.norm.resize_uniform(Image.fromarray(data),factor),tuple(offset))
            composed.alpha_composite(hand)
            pixel=sample(composed,tool);tool_pixel=sample(tool,tool)
            mask=Image.new('L',size)
            ImageDraw.Draw(mask).polygon([tuple(p*factor/DENSITY+offset/DENSITY+final_shift) for p in polygon],fill=255)
            hand_final=np.asarray(mask)>0
            r.update(grip=local(m['grip']).tolist(),output_grip_px=grip.tolist(),tool_matrix=matrix.tolist(),hand_polygons=[np.array(polygon).tolist()])
        else:
            pixel=base
        excluded=(np.asarray(tool_pixel)[...,3]>0)&~hand_final
        tool_pixel.save(source/(fid+'-weapon.png'))
        original=tone.head_box
        tone.head_box=lambda im,fid=None,exclude=None:head if fid in MARKS else original(im,fid,exclude)
        try: corrected,labels,toned=tone.correct(pixel,fid,exclude=excluded,hand_mask=hand_final if not jump else None)
        finally: tone.head_box=original
        if fid=='bm2':
            prior_record=deepcopy(next(r for r in state['track']['frames'] if r['id']=='bm2'))
            prior_tool,_=cc.render_tool(master,track['master']['grip'],prior_record,
                                       track['master']['shared_scale'],prior_record['output_grip_px'],cm.SIZE,DENSITY)
            prior_tool_pixel=sample(prior_tool,prior_tool)
            prior_tool_pixel.save(source/'bm2-old-weapon.png')
            old_occlusion=(np.asarray(prior_tool_pixel)[...,3]>0)&~hand_final
            shared_body=(np.asarray(base)[...,3]>0)&~old_occlusion&~excluded
            original_pixels=np.asarray(image(HERE/'fix10/frames/combo_bm2.png'))
            pixels=np.array(corrected);pixels[shared_body]=original_pixels[shared_body]
            corrected=Image.fromarray(pixels)
            Image.fromarray(shared_body.astype(np.uint8)*255).save(source/'bm2-shared-body-mask.png')
            toned.update(body_preservation=dict(shared_visible_pixels=int(shared_body.sum()),
                          preserved_from='fix10/frames/combo_bm2.png',
                          newly_revealed_body='Original body sampled and tone_correct applied; old weapon occlusion has no stored body RGB.'),
                         after=tone.stats(corrected,labels))
        if jump:
            yy,xx=np.nonzero(labels>=6);centroid=np.array([xx.mean(),yy.mean()])
            at=np.rint(centroid+[-21,-8]).astype(int)
            back=image(HERE/'back_tool_pixel.png')
            original_at=at.copy()
            corrected.save(source/(fid+'-body-corrected.png'))
            # Keep every existing attachment assertion, nearest valid adjustment first.
            candidates=sorted(((dx,dy) for dx in range(-3,4) for dy in range(-3,4)),key=lambda p:(p[0]**2+p[1]**2,abs(p[0])+abs(p[1]),p))
            for delta in candidates:
                candidate=original_at+delta
                try:
                    result=cm.place_back_tool(back,corrected,r,candidate.tolist())
                except AssertionError:
                    continue
                corrected=result;at=candidate;break
            else:
                raise AssertionError((fid,'No valid back-tool anchor within 3 px'))
            # Same pose_origin formula as fix8 (before the sampler's pixel-origin shift).
            hip_origin=(local(m['hip'])*factor+offset)/DENSITY
            reference=read(HERE/'fix8/pose-origin.json')['reference_hip_art_y']
            r.update(hair_centroid_px=centroid.tolist(),back_tool_top_left=at.tolist(),
                     anchor_adjustment_px=(at-original_at).tolist(),hip_art_px=hip_origin.tolist(),
                     lift_px=float(hip_origin[1]-reference))
        Image.fromarray(labels).save(source/(fid+'-material-labels.png'))
        outid=fid if jump else ('deflect_' if deflect else 'combo_')+fid
        corrected.save(OUT/'frames'/(outid+'.png'));drawings[outid]=corrected
        base.save(source/(fid+'-body-pixel.png'))
        if fid=='bm2':
            assert base.tobytes()==image(HERE/'fix10/source/bm2-body-pixel.png').tobytes(), 'bm2 body moved'
        hip=local(m['hip'])*factor/DENSITY+offset/DENSITY+final_shift
        audit[fid]=dict(reference=m['ref'],foot=foot(base).tolist(),target_foot=foot(base).tolist() if jump else m['foot'],hip=hip.tolist(),
                        head_error_pct=error,tone=toned,record=r,head_box=head)
        assert audit[fid]['foot']==audit[fid]['target_foot'],(fid,audit[fid]['foot'],m['foot'])
        if not jump and not deflect:
            track['frames'].append(r)
            alignment['frames'][outid]=dict(composed_offset=[22,-13],hip_after_relative=float(hip[0]-152))
        print(fid,'foot',audit[fid]['foot'],'hip',hip.tolist(),'head error',error,flush=True)
    write('mid-audit.json',dict(frames=audit,split=split))
    return drawings,track,alignment,audit


def generate_vfx(clips, track, alignment):
    rows, master = vfx.tool_points(track, alignment)
    heads = vfx.head_boxes(track, alignment, master)
    vfx.OUT = OUT / 'vfx'
    vfx.OUT.mkdir(exist_ok=True)
    vfx.SWINGS = dict(attack_1={'m1','m2','a3','a4','m3','a5'},
                     attack_2={'b3','b4','b5'},attack_3={'c3','cm1','c4'})
    layers, metas = {}, {}
    for name in vfx.ATTACKS:
        clip = clips[name]
        layers[name] = {'front': [], **({'back': []} if name == 'attack_3' else {})}
        tail_age=0
        for i, f in enumerate(clip['frames']):
            for j in range(f['ticks']):
                tail=f['phase'] in ('hold','recovery')
                if not tail:tail_age=0
                partial = deepcopy(clip)
                partial['frames'][i]['dx'] *= (j+1)/f['ticks']
                current = vfx.attack_frames(name, partial, rows, master, heads)
                for side in layers[name]:
                    frame=current[side][i]
                    if tail and tail_age>=4:
                        frame=Image.new('RGBA',frame.size)
                    layers[name][side].append(frame)
                if tail:tail_age+=1
        metas[name] = vfx.save_clip(name, layers[name],dict(frame_ticks=[1]*clip['ticks'],ticks=clip['ticks'],tail_frames=0))
        clips[name]['vfx'] = metas[name]
    write('vfx/manifest.json',dict(clips=metas,swings={k:sorted(v) for k,v in vfx.SWINGS.items()},
          algorithm='fix10 per-tick root evaluation; attack_2 births b3/b4/b5; consecutive hold/recovery ticks blank after four, with no reset on pose changes.'))
    return layers, rows


def ground_previews(manifest, clips, drawings, effects):
    combos = {label:combo_ticks(c) for label,c in (('NOW',manifest['clips']),('NEW',clips))}
    files = []
    for name in ('combo_compare',):
        tracks = {label:(combos[label]['ticks'] if name.startswith('combo') else ticks_for(c['deflect']))
                  for label,c in (('NOW',manifest['clips']),('NEW',clips))}
        frames = []
        for i in range(max(map(len,tracks.values()))+18):
            pair = Image.new('RGB',(768,360),BG)
            for col,label in enumerate(('NOW','NEW')):
                ticks = tracks[label]; t = ticks[min(i,len(ticks)-1)]
                done = i >= len(ticks)
                fid = 'idle_armed' if done else t['id']
                im = drawings[fid]
                pivot = manifest['clips']['idle_armed']['pivot'] if done else [152,149] if name.startswith('combo') else [114,137]
                panel = Image.new('RGBA',(384,360),(*BG,255))
                d=ImageDraw.Draw(panel);d.fontmode='1'
                d.text((10,10),f'{label} | {fid} | tick {i+1}',fill=preview.TEXT)
                d.line((20,281,364,281),fill=preview.GROUND)
                # Deflect poses already encode recoil (see final_combo/deflect/tool_track).
                anchor = np.array([160+round(t['root_x']) if name.startswith('combo') else 180,280])
                fx = effects[label].get(t.get('clip')) if not done and name.startswith('combo') else None
                fx_pivot = (vfx.ORIGIN.astype(int) if label=='NEW' else manifest['clips'][t['clip']]['vfx']['pivot']) if fx else None
                if fx and 'back' in fx: panel.alpha_composite(fx['back'][t['clip_tick']],tuple(anchor-fx_pivot))
                panel.alpha_composite(im,tuple(anchor-pivot))
                if fx: panel.alpha_composite(fx['front'][t['clip_tick']],tuple(anchor-fx_pivot))
                pair.paste(panel.convert('RGB'),(col*384,0))
            frames.append(pair.resize((1536,720),Image.Resampling.NEAREST))
        files += save_pair(name,frames)
        review_pages(name,frames)
        print(name,'rendered and decoded',flush=True)
    return combos, files


def jump_previews(drawings, mids, now_drawings):
    saved = read(HERE/'fix8/timing.json')
    now = deepcopy(saved['clips']['stand_jump']['ticks'])
    variants, start, physics = old.jump_timelines(drawings)
    dj = variants['B flip']
    new = deepcopy(now)
    for ticks in (new,dj):
        take = [i for i,t in enumerate(ticks) if t['segment']=='jump_takeoff']
        land = [i for i,t in enumerate(ticks) if t['segment']=='jump_land']
        assert len(take)==5 and len(land)==5,(take,land)
        for indices,seq in ((take,SEQUENCES['jump_takeoff']),(land,SEQUENCES['jump_land'])):
            for i,fid in zip(indices,[fid for fid,n in seq for _ in range(n)]):
                ticks[i]['id']=fid
                if fid in ('jt','jl'):
                    ticks[i]['render_height_px']=ticks[i]['height_px']
                    ticks[i]['pose_lift_px']=0.
    for ticks in (new,dj):
        for t in ticks:
            if t['id'] in ('L4','L5'):
                t['id']={'L4':'F1','L5':'F2'}[t['id']]
                lift=mids[t['id']]['record']['lift_px']
                t.update(pose_lift_px=lift,render_height_px=t['height_px']+lift)
    # Current game sheets already bake in the pose-origin lift.
    for t in now:
        t.update(pose_lift_px=0.,render_height_px=t['height_px'])
    cloud = read(HERE/'fix8/vfx/manifest.json')
    strip=image(HERE/'fix8/vfx'/cloud['file']);w,h=cloud['frame_size']
    clouds=[strip.crop((i*w,0,(i+1)*w,h)) for i,n in enumerate(cloud['frame_ticks']) for _ in range(n)]
    source=variants['NOW'][start+1]; pose=drawings[source['id']]
    yy,xx=np.nonzero(np.asarray(pose)[...,3]>0);sole=int(yy.max()); xs=xx[yy==sole]
    spawn=[60+round(source['slide_x_px'])+float(xs.min()+xs.max())/2,
           172-round(source['render_height_px'])+sole+1]
    files=[]
    for name,panels in (('jump_compare',{'NOW':now,'NEW':new}),('dj_final',{'NEW':dj})):
        frames=[]; running=name=='dj_final';width=720 if running else 320
        for i in range(len(next(iter(panels.values())))):
            pair=Image.new('RGB',(width*2*len(panels),720),BG)
            for col,(label,ticks) in enumerate(panels.items()):
                t=ticks[i];effect=None
                age=i-start-1
                if running and 0<=age<len(clouds):
                    effect=(clouds[age],tuple(round(spawn[k]-cloud['pivot'][k]) for k in (0,1)))
                panel=preview.render_frame((now_drawings if label=='NOW' else drawings)[t['id']],t['render_height_px'],
                    f'{label} | {t["id"]} | tick {i+1}',t['slide_x_px'] if running else 0,
                    pixel_text=True,canvas_width=width,vfx=effect)
                pair.paste(panel,(col*width*2,0))
            frames.append(pair)
        files+=save_pair(name,frames);review_pages(name,frames)
        print(name,'rendered and decoded',flush=True)
    for ticks,base in ((new,now),(dj,saved['clips']['double_jump']['ticks'])):
        assert all(all(t[k]==b[k] for k in ('height_px','vy_px_s','slide_x_px')) for t,b in zip(ticks,base))
    return dict(NOW=now,NEW=new,double_jump=dj,physics=physics,
                cloud=dict(spawn_tick=start+2,world_position_px=spawn,world_locked=True,duration_ticks=15)),files


def make_clips(manifest):
    clips=previous.make_clips(manifest)
    for name in ('jump_fall','jump_fall_long'):
        clip=clips[name]
        for f in clip['frames']:
            f['drawing']={'move_L4':'move_F1','move_L5':'move_F2'}[f['drawing']]
        clip.update(preview_only=True,source_sheet=clip.pop('sheet'),
                    frame_files=['frames/'+f['drawing'].removeprefix('move_')+'.png' for f in clip['frames']])
    clips['double_jump']['fall']=[['F1',6],['F2','until landing']]
    return clips


def tip_checks(track, alignment):
    rows,_=vfx.tool_points(track,alignment)
    master=image(SOURCE/'final_combo/tool_master.png')
    raster={}
    for fid in ('b2','bm1','b3','b5','bm2','b6'):
        r=deepcopy(next(r for r in track['frames'] if r['id']==fid))
        perspective=cc.PERSPECTIVE;cc.PERSPECTIVE=perspective|{'bm1','bm2'}
        try:
            tool,_=cc.render_tool(master,track['master']['grip'],r,track['master']['shared_scale'],
                                  r['output_grip_px'],tuple(track['output_size_px']),DENSITY)
        finally:cc.PERSPECTIVE=perspective
        pixel,crop=old.SAMPLER['combo_pixel'](tool,old.PALETTE,tool)
        canvas=Image.new('RGBA',(304,151))
        shift=np.array(alignment['frames']['combo_'+fid]['composed_offset'])+[alignment['pad_x'],0]
        canvas.alpha_composite(pixel,tuple(np.array(crop[:2])+shift))
        yy,xx=np.nonzero(np.asarray(canvas)[...,3]>0)
        tip=rows[fid]['tip']+alignment['pivot']
        # Locate the sampled pixel nearest the same master blade-end landmark.
        k=((xx-tip[0])**2+(yy-tip[1])**2).argmin()
        raster[fid]=[int(xx[k]),int(yy[k])]
    checks=[]
    for ids in (('b2','bm1','b3'),('b5','bm2','b6')):
        ys=[raster[fid][1] for fid in ids]
        geometric=[float(rows[fid]['tip'][1]+alignment['pivot'][1]) for fid in ids]
        checks.append(dict(ids=list(ids),tip_pixels=[raster[fid] for fid in ids],tip_y_px=ys,
                           adjacent_delta_px=np.abs(np.diff(ys)).tolist(),range_px=max(ys)-min(ys),
                           geometric_tip_y_px=geometric,geometric_range_px=max(geometric)-min(geometric),
                           geometric_within_25=max(geometric)-min(geometric)<=25))
    return checks


def attack2_sheet(clips, drawings, effects):
    ticks=ticks_for(clips['attack_2'])[:14]
    sheet=Image.new('RGB',(384*4,240*4),BG)
    for i,t in enumerate(ticks):
        panel=Image.new('RGBA',(384,240),(*BG,255));d=ImageDraw.Draw(panel);d.fontmode='1'
        d.text((10,10),f'NEW | {t["id"]} | tick {i+1}',fill=preview.TEXT)
        anchor=np.array([160+round(t['root_x']),200]);d.line((20,201,364,201),fill=preview.GROUND)
        panel.alpha_composite(drawings[t['id']],tuple(anchor-[152,149]))
        panel.alpha_composite(effects['attack_2']['front'][i],tuple(anchor-vfx.ORIGIN.astype(int)))
        sheet.paste(panel.convert('RGB'),((i%4)*384,(i//4)*240))
    sheet.resize((sheet.width*2,sheet.height*2),Image.Resampling.NEAREST).save(OUT/'attack2_ticks.png')


def check_outputs():
    timing=read(OUT/'timing.json');state=read(OUT/'build-state.json')
    integrity=old.protected_check()
    protected_paths={p.relative_to(ROOT).as_posix() for base in (ROOT/'game',HERE)
                     for p in base.rglob('*') if p.is_file() and not p.is_relative_to(OUT)}
    assert protected_paths==set(read(OUT/'baseline.json')), 'Files added or removed outside fix11'
    assert (OUT/'initial-branch.txt').read_text(encoding='utf-8').strip()==__import__('subprocess').check_output(
        ['git','branch','--show-current'],cwd=ROOT,text=True,encoding='utf-8').strip()
    prior=read(HERE/'fix10/timing.json')
    for name in SEQUENCES:
        a,b=deepcopy(timing['new_clips'][name]),deepcopy(prior['new_clips'][name])
        a.pop('vfx',None);b.pop('vfx',None)
        assert a==b,(name,'Changed fix10 timing/parameters')
    assert timing['combo']==prior['combo'], 'Combo tick/root curve changed'
    for name in ('NEW','double_jump'):
        actual,expected=timing['jump'][name],prior['jump'][name]
        assert len(actual)==len(expected)
        for a,b in zip(actual,expected):
            aa,bb=deepcopy(a),deepcopy(b)
            if b['id'] in ('L4','L5'):
                assert a['id']=={'L4':'F1','L5':'F2'}[b['id']]
                for key in ('id','pose_lift_px','render_height_px'):
                    aa.pop(key);bb.pop(key)
            assert aa==bb,(name,a,b)
    changed={'combo_bm1.png','combo_bm2.png'}
    for p in (HERE/'fix10/frames').glob('*.png'):
        if p.name not in changed:
            assert p.read_bytes()==(OUT/'frames'/p.name).read_bytes(),p.name
    checks=tip_checks(state['track'],state['alignment'])
    assert all(r['range_px']<=25 for r in checks),checks
    idle,idle_labels=tone.idle_reference()
    tone_target=tone.stats(idle,idle_labels)|tone.stats(idle,idle_labels,tone.HAIR)
    for fid in ('F1','F2'):
        row=state['mids'][fid];record=row['record'];im=image(OUT/'frames'/f'{fid}.png')
        assert im.size==(200,175) and abs(row['head_error_pct'])<=3
        assert not record['visibility']['failures'] and max(map(abs,record['anchor_adjustment_px']))<=3
        body=image(OUT/'source'/f'{fid}-body-corrected.png');mask=np.asarray(body)[...,3]>0
        assert np.array_equal(np.asarray(im)[mask],np.asarray(body)[mask])
        x0,y0,x1,y1=body.getbbox();assert 0<x0<x1<200 and 0<y0<y1<175
        assert y1==158,(fid,'Airborne foot registration drifted')
        assert abs(record['hip_art_px'][1]-record['lift_px']-90.40323237942081)<1e-8
        t=row['tone']
        for name in tone.NAMES.values():
            assert t['after'][name]['n']>0
            assert all(abs(t['after'][name][k]-tone_target[name][k])<=4+1e-9 for k in ('p10','median'))
        for name in tone.HAIR.values():
            assert all(abs(t['hair_after'][name][k]-tone_target[name][k])<=4+1e-9 for k in ('p10','median','p90','mean'))
        scarf=tone.distribution_errors(t['after'],tone_target)[tone.NAMES[4]]
        assert scarf['palette_max']<=.01 and abs(scarf['blue_red'])<=1.5
    for fid in ('bm1','bm2'):
        im=image(OUT/'frames'/f'combo_{fid}.png')
        assert cm.component_count(np.asarray(im)[...,3]>0)==1,(fid,'Disconnected hand/weapon')
    shared=np.asarray(Image.open(OUT/'source/bm2-shared-body-mask.png'))>0
    assert np.array_equal(np.asarray(image(OUT/'frames/combo_bm2.png'))[shared],
                          np.asarray(image(HERE/'fix10/frames/combo_bm2.png'))[shared]), 'bm2 visible body recolored'
    for name in vfx.ATTACKS:
        clip=timing['new_clips'][name];meta=clip['vfx'];w,h=meta['frame_size']
        for side in ('front','back'):
            if side not in meta:continue
            strip=image(OUT/meta[side]);tick=0;tail_age=0
            for f in clip['frames']:
                for j in range(f['ticks']):
                    tail=f['phase'] in ('hold','recovery')
                    if not tail:tail_age=0
                    if tail and tail_age>=4:
                        assert strip.crop((tick*w,0,(tick+1)*w,h)).getbbox() is None,(name,f['drawing'],j)
                    if tail:tail_age+=1
                    tick+=1
    required=['combo_compare','jump_compare','dj_final']
    assert {f['file'] for f in timing['files']}=={n+s+'.gif' for n in required for s in ('','_slow4')}
    for f in timing['files']:
        with Image.open(OUT/f['file']) as gif:
            elapsed=0
            for i in range(gif.n_frames):gif.seek(i);gif.load();elapsed+=gif.info['duration']
            assert elapsed==f['duration_ms'] and gif.height==720
    for name in required:
        durations={f['file']:f['duration_ms'] for f in timing['files']}
        assert durations[name+'_slow4.gif']==durations[name+'.gif']*4
    for name in ('attack2_ticks.png','fall-sheet.png','report.md'):
        assert (OUT/name).is_file(),name
    print(json.dumps(integrity|dict(gifs=6,checks='raster, timing, integrity, tone and VFX passed; geometric exception recorded',tip_checks=checks),ensure_ascii=True))


def report(timing):
    lines=['# Second-strike opening correction and falling-arm preview — fix11','',
           'Offline previews only. No game integration, playtest or confirmation of input feel. No network, new source art, browser, computer-use, commits, pushes or branch switches.',
           'Reuse fix10 splitting, head calibration, 120 px sampling, tone_correct, weapon composition, per-tick VFX, GIF encoding and preview functions. Apart from the specified bm1/bm2/F1/F2, arc lifetime and associated metadata, other fix10 frames are byte-identical copies.',
           '', '## Scope and comparison method','',
           'NOW reads character and combo arcs directly from the current game/manifest and textures. The current airborne textures already bake in the upward pose_origin offset, so NOW adds only physical height. NEW uses the unbaked fix10 frames, path and render lift.',
           'All three strike timings, lunges, events, cancel/chain windows, takeoff and landing inserts, R1–R8 roll and cloud path parameters come from fix10. jump_fall plays F1×6 then holds F2, and jump_fall_long is F2. Double jump proceeds through roll and D5 before F1/F2.',
           'bm1 uses v13/raw/bm1b_body_c1.png with source fist center (898,470). bm2 uses the original body and grip. Angles are -30° and 150°, length_scale=0.55, width_scale=1.0, both on the front layer. Unarmed bm2 matches fix10 pixel for pixel. The 2863 body pixels exposed in both versions retain fix10 RGBA. Body pixels newly exposed by moving the weapon use the sampled and color-corrected original.',
           '', '## Vertical blade-tip movement','',
           'Track the same farthest point on the master blade and locate the nearest opaque pixel on the final 120 px weapon. Lunge affects x only. For each three-pose group measure maximum y minus minimum y as the pixel span. Unrounded geometry is reported separately.',
           '| Transition | Pixel tip y | Adjacent pixel change | Pixel span | Geometric span / px |','|---|---|---|---:|---:|']
    for r in timing['tip_checks']:
        lines.append(f"| {' → '.join(r['ids'])} | {r['tip_y_px']} | {r['adjacent_delta_px']} | {r['range_px']} | {r['geometric_range_px']:.3f} |")
    lines+=['','Borderline case: b5→bm2→b6 spans 25 px in the raster but 25.209803 px in continuous endpoint geometry, exceeding a strict floating-point check by 0.209803 px. The specified angle, 0.55 length, original body and grip are preserved without moving the weapon to hide the discrepancy.']
    lines+=['','## Arcs','',
            "SWINGS['attack_2']={b3,b4,b5}. bm1/bm2 generate no new trails, though bm2 can show the previous swing decaying normally. Continuous hold/recovery in the three strikes displays at most the first 4 ticks; all VFX layers then turn transparent. Pose changes do not reset the timer, preventing trails from reappearing on c6 after c5 clears. Seeds, trajectory algorithm, shapes, colors, line widths and head masking are unchanged.",'',
            '## Falling frames','',
            'F1/F2 are the left/right poses from v13/raw/fall_body_c1.png on a 200×175 canvas, pivot (100,158). Reuse existing airborne hip registration x=100 and full tone_correct. Lift=(local hip × scale + placement offset)/DENSITY−90.40323237942081, matching existing pose_origin without an L5 cap or new easing.',
            '| Frame | Head scale error | Back weapon top left | Anchor adjustment | Hip height | Lift | Body bbox |','|---|---:|---|---|---:|---:|---|']
    for fid in ('F1','F2'):
        row=timing['mids'][fid];r=row['record'];box=image(OUT/'source'/f'{fid}-body-corrected.png').getbbox()
        lines.append(f"| {fid} | {row['head_error_pct']:+.3f}% | {r['back_tool_top_left']} | {r['anchor_adjustment_px']} | {r['hip_art_px'][1]:.3f} | {r['lift_px']:.3f} | {box} |")
    lines+=['','Round the hair centroid +(-21,-8) to place the back weapon, keeping all connectivity/occlusion assertions. F1/F2 receive full color correction across five body materials and two hair groups. All existing quantile/distribution thresholds passed. source/ retains the segmented, sampled and fully corrected bodies, material masks and attack weapon images. mid-audit.json retains full calibration and color statistics.','',
            '## Frame-by-frame visual review','']
    visual=OUT/'visual-review.md'
    lines += [visual.read_text(encoding='utf-8') if visual.exists() else 'Frame-by-frame visual inspection is pending. Visual acceptance remains open.']
    integrity=timing['integrity']
    lines+=['','## File integrity and reproduction','',
            f"The set and SHA-256 of all {integrity['game_files']} game/ files match the start of this pass. All {integrity['protected_files']} protected inputs retain their hashes, including fix10 scripts and outputs. Baseline hashes are in baseline.json.",'',
            'GIFs use 2× nearest-neighbor, a dark gray background and English top labels. The writer checks decoded RGB and cumulative duration frame by frame. slow4 lasts exactly four times as long as normal. fall-sheet.png uses 3× nearest-neighbor.',
            '| GIF | Logical ticks | Duration / ms |','|---|---:|---:|']
    for f in timing['files']:lines.append(f"| {f['file']} | {f['tick_count']} | {f['duration_ms']} |")
    lines+=['','```powershell','& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix11/build_fix11.py','& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix11/build_fix11.py --check','```',
            '`--previews` rebuilds previews from saved frames/measurements. All output stays in fix11/.','']
    (OUT/'report.md').write_text('\n'.join(lines),encoding='utf-8')


def main():
    if '--check' in sys.argv:check_outputs();return
    old.protected_check()
    for folder in ('frames','source'):(OUT/folder).mkdir(exist_ok=True)
    manifest=read(ROOT/'game/assets/characters/elias/manifest.json')
    drawings=preview.load_drawings(manifest)
    drawings.update({p.stem:image(p) for p in (HERE/'fix8/frames').glob('*.png')})
    for name in (*vfx.ATTACKS,'deflect','idle_armed'):
        clip=manifest['clips'][name];strip=image(ROOT/'game/assets/characters/elias'/clip['sheet']);w,h=clip['frame_size']
        for i,f in enumerate(clip['frames']):
            drawings[f['drawing'] if name!='idle_armed' else name]=strip.crop((i*w,0,(i+1)*w,h))
            if name=='idle_armed':break
    now_drawings=drawings.copy()
    for name in ('jump_takeoff','jump_rise','jump_apex','jump_fall','jump_fall_long','jump_land'):
        clip=manifest['clips'][name];strip=image(ROOT/'game/assets/characters/elias'/clip['sheet']);w,h=clip['frame_size']
        for i,f in enumerate(clip['frames']):now_drawings[f['drawing'].removeprefix('move_')]=strip.crop((i*w,0,(i+1)*w,h))
    if '--previews' in sys.argv:
        state=read(OUT/'build-state.json')
    else:
        for p in (HERE/'fix10/frames').glob('*.png'):shutil.copyfile(p,OUT/'frames'/p.name)
        new,track,alignment,mids=build_mids()
        state=dict(track=track,alignment=alignment,mids=mids)
        write('build-state.json',state)
    track,alignment,mids=(state[k] for k in ('track','alignment','mids'))
    drawings.update({p.stem:image(p) for p in (OUT/'frames').glob('*.png')})
    for fid in ('L3','j6'):shutil.copyfile(HERE/'fix8/frames'/f'{fid}.png',OUT/'frames'/f'{fid}.png')
    clips=make_clips(manifest)
    effects,rows=generate_vfx(clips,track,alignment)
    combos,files=ground_previews(manifest,clips,drawings,{'NOW':previous.stored_vfx(manifest['clips']),'NEW':effects})
    jumps,jump_files=jump_previews(drawings,mids,now_drawings);files+=jump_files
    attack2_sheet(clips,drawings,effects)
    old.contact_sheet(drawings,['L3','F1','F2','j6'],'fall-sheet.png',3,4)
    timing=dict(tick_rate=60,old_clips={k:manifest['clips'][k] for k in SEQUENCES},
                new_clips={k:clips[k] for k in (*SEQUENCES,'double_jump','jump_fall','jump_fall_long')},
                combo=combos,jump=jumps,mids=mids,tip_checks=tip_checks(track,alignment),files=files,integrity=old.protected_check())
    write('timing.json',timing);report(timing);check_outputs()


if __name__=='__main__':main()


