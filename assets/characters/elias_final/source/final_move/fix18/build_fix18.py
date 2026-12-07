"""Preview-only fix17 adapter. All writes are confined to this directory."""
import hashlib
import json
import math
import shutil
import subprocess
import sys
from copy import deepcopy
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
SOURCE = HERE.parent
sys.path.insert(0, str(HERE / 'fix17'))
import build_fix17 as previous

base = previous.base
np, Image, ROOT, preview = base.np, base.Image, base.ROOT, base.preview
from PIL import ImageDraw, ImageFont
import detail_compare as dc
import head_path as hp
import compose_combo as cc

for module in (previous, base, base.base, base.base.prior, base.base.prior.prior,
               base.base.prior.prior.previous, base.old):
    module.OUT = OUT
read, write, image = base.read, base.write, base.image
BASE = HERE / 'fix17'
DENSITY = .35 * 1306 / 86 * 88 / 120
# Reviewed source-pixel contours of the low hand only; other frames need no mask.
HANDS = {
0:[(315,509),(356,509),(356,528),(343,538),(324,535),(315,525)],
1:[(349,509),(386,509),(383,533),(357,533)],
2:[(383,509),(418,509),(416,533),(390,535)],
3:[(440,509),(482,509),(483,523),(478,535),(462,539),(442,530)],
4:[(450,509),(480,509),(480,515),(455,515)],
6:[(466,509),(506,509),(510,531),(504,546),(487,551),(468,543)],
7:[(458,509),(494,509),(496,530),(486,543),(469,540),(458,530)],
8:[(499,509),(542,509),(536,522),(519,525),(510,518)],
9:[(499,509),(544,509),(539,522),(519,534),(508,530)],
10:[(534,509),(568,509),(558,525),(542,528),(539,520)],
13:[(492,509),(511,509),(508,522),(494,519)],
14:[(469,509),(491,509),(488,529),(474,526)],
15:[(439,509),(472,509),(469,535),(456,538),(439,529)],
16:[(406,509),(439,509),(434,536),(421,537),(405,528)],
17:[(374,509),(394,509),(391,516),(397,522),(396,531),(393,537),(386,535),(374,530),(371,521)],
18:[(340,509),(365,509),(363,539),(352,539),(339,530)],
19:[(373,509),(388,509),(385,516),(393,521),(393,527),(388,532),(379,530),(369,525),(367,518)],
20:[(393,509),(420,509),(417,526),(406,526),(393,519)],
21:[(420,509),(448,509),(446,520),(434,521),(422,516)],
22:[(400,509),(429,509),(426,520),(414,521),(401,516)],
23:[(381,509),(410,509),(407,520),(395,520),(381,515)],
24:[(361,509),(391,509),(386,521),(372,521),(360,515)],
25:[(387,509),(416,509),(412,520),(400,520),(387,514)],
26:[(412,509),(441,509),(438,519),(425,519),(413,514)],
27:[(438,509),(466,509),(463,518),(451,518),(438,513)],
37:[(491,509),(514,509),(510,527),(502,530),(490,520)],
38:[(465,509),(496,509),(490,539),(477,542),(464,532)],
39:[(435,509),(474,509),(464,547),(451,555),(433,544)],
40:[(403,509),(441,509),(432,542),(419,548),(401,538)],
41:[(368,509),(408,509),(398,533),(385,540),(368,530)],
42:[(335,509),(372,509),(367,527),(353,536),(334,525)],
43:[(363,509),(395,509),(393,529),(378,540),(360,529)],
44:[(387,509),(424,509),(418,530),(403,540),(385,527)],
45:[(411,509),(451,509),(447,532),(435,542),(412,530)],
46:[(384,509),(423,509),(421,532),(410,540),(385,532)],
47:[(354,509),(395,509),(389,533),(378,539),(352,528)],
}


def head(im):
    a = np.asarray(im)[..., 3] > 0
    top = int(np.nonzero(a)[0].min())
    return dict(y=top, x=float(np.nonzero(a[top:top+16])[1].mean()))


def run_targets(before):
    y = np.array([r['y'] for r in before], dtype=float)
    t = np.arange(48) * 2 * np.pi / 48
    basis = np.array([np.ones(48), np.cos(t), np.sin(t), np.cos(2*t), np.sin(2*t)]).T
    smooth = basis @ np.linalg.lstsq(basis, y, rcond=None)[0]
    amplitude = min(float(np.ptp(smooth)) / 4, 1.5)
    return dict(mean_y=float(y.mean()), mean_x=float(np.mean([r['x'] for r in before])),
                amplitude=amplitude, smooth_y=smooth.tolist(),
                y=(y.mean()+amplitude*np.cos(2*t)).tolist())


def run_checks(frames, target):
    rows = [head(im) for im in frames]
    x, y = (np.array([r[k] for r in rows]) for k in ('x', 'y'))
    errors = dict(y_target_max=float(np.max(np.abs(y-target['y']))),
                  x_range=float(np.ptp(x)), x_mean_error_max=float(np.max(np.abs(x-target['mean_x']))),
                  adjacent_y_max=float(np.max(np.abs(np.diff(np.r_[y,y[0]])))),
                  adjacent_x_max=float(np.max(np.abs(np.diff(np.r_[x,x[0]])))))
    assert errors['y_target_max'] <= .5, errors
    assert errors['x_range'] <= 1, errors
    assert errors['adjacent_y_max'] <= 1 and errors['adjacent_x_max'] <= 1, errors
    return rows, errors


def game_run(manifest):
    clip = manifest['clips']['run']
    strip = image(preview.GAME / clip['sheet'])
    w, h = clip['frame_size']
    return [strip.crop((i*w,0,(i+1)*w,h)) for i in range(48)]


def sample_run(source, offset, size):
    area = dc._area
    sampled = Image.fromarray(area['pixel'](*area['down'](np.asarray(source), 1/DENSITY),
                                          Image.open(SOURCE/'final_air/pal_v6.png')))
    cell = Image.new('RGBA', size)
    cell.alpha_composite(sampled, tuple(offset))
    return cell, sampled


def move_run(source, dx, dy, frame_index, hip=510, ankle=565):
    # Existing vertical leg warp; the low rear hand stays with the torso.
    polygons = [HANDS[frame_index]] if frame_index in HANDS else []
    change = dict(dy_px=dy, hip_y_px=hip, ankle_y_px=ankle,
                  upper_body_polygons_px=polygons)
    vertical = hp.warp_body(source, change)
    if dx == 0:
        return vertical
    # Reuse the existing affine compositor for the horizontal component.
    # Upper body is a rigid integer shift; the same leg band absorbs dx.
    mask = Image.new('L', source.size)
    draw = ImageDraw.Draw(mask)
    draw.rectangle((0,0,source.width-1,hip+dy-1), fill=255)
    for polygon in polygons:
        draw.polygon([(x,y+dy) for x,y in polygon], fill=255)
    upper = np.array(vertical); lower = upper.copy()
    keep = np.asarray(mask)>0
    upper[~keep] = 0; lower[keep] = 0
    upper_layer = Image.new('RGBA', source.size)
    upper_layer.alpha_composite(Image.fromarray(upper), (dx,0))
    band = Image.fromarray(lower).crop((0,hip+dy,source.width,ankle))
    shear = np.array([[1.,-dx/(ankle-hip-dy)],[0.,1.]])
    warped = cc.affine(band, shear, [0,0], [dx,0], band.size)
    result = Image.new('RGBA',source.size)
    result.alpha_composite(warped,(0,hip+dy))
    result.paste(source.crop((0,ankle,source.width,source.height)),(0,ankle))
    result.alpha_composite(upper_layer)
    assert np.array_equal(np.asarray(result)[ankle:], np.asarray(source)[ankle:])
    return result


def build_run(manifest):
    before = game_run(manifest)
    target = run_targets([head(im) for im in before])
    rows, after = [], []
    (OUT/'frames').mkdir(exist_ok=True)
    (OUT/'source').mkdir(exist_ok=True)
    for i, old in enumerate(before):
        source_path = SOURCE/f'final_run/derived/run48/frame-{i}.png'
        source = image(source_path)
        _, sampled = sample_run(source, [0,0], old.size)
        box, original_box = sampled.getbbox(), old.getbbox()
        offset = [original_box[j]-box[j] for j in range(2)]
        rebuilt, _ = sample_run(source,offset,old.size)
        assert rebuilt.tobytes() == old.tobytes(), (i, 'Original run not reproduced')
        measured = head(old)
        dx = round((target['mean_x']-measured['x'])*DENSITY)
        dy = round((target['y'][i]-measured['y'])*DENSITY)
        candidates = []
        # Calibrate the integer source displacement against the unchanged area sampler.
        # This corrects quantization only; no finished pixels are translated or repainted.
        for attempt in range(5):
            moved = move_run(source,dx,dy,i)
            cell, _ = sample_run(moved,offset,old.size)
            actual = head(cell)
            ey, ex = target['y'][i]-actual['y'], target['mean_x']-actual['x']
            candidates.append((abs(ey)*4+abs(ex),dx,dy,moved,cell,actual))
            if abs(ey)<=.5 and abs(ex)<=.4:
                break
            dy += round(ey*DENSITY) if abs(ey)>.5 else 0
            dx += (1 if ex>0 else -1) if abs(ex)>.4 else 0
        _,dx,dy,moved,cell,actual = min(candidates,key=lambda c:c[0])
        # All source rows at/below the ankle, including both soles, are exact.
        assert np.array_equal(np.asarray(moved)[565:],np.asarray(source)[565:])
        # Quantization/outline cannot change any of the lower output pixels.
        fixed_row = math.ceil(565/DENSITY)+offset[1]+4
        assert np.array_equal(np.asarray(cell)[fixed_row:],np.asarray(old)[fixed_row:]), (i,'Feet changed')
        moved.save(OUT/'source'/f'run48_{i}.png')
        cell.save(OUT/'frames'/f'run48_{i}.png')
        after.append(cell)
        rows.append(dict(id=f'run48_{i}',source=source_path.relative_to(SOURCE).as_posix(),
                         before=measured,after=actual,target_y=target['y'][i],target_x=target['mean_x'],
                         dx_source_px=dx,dy_source_px=dy,hip_source_y=510,ankle_source_y=565,
                         upper_body_polygons_px=[HANDS[i]] if i in HANDS else [],
                         sample_offset=offset,fixed_output_from_row=fixed_row,
                         source_sha256=hashlib.sha256(source_path.read_bytes()).hexdigest()))
        print('run',i,'shift',dx,dy,'head',actual,flush=True)
    data = dict(source_px_per_art_px=DENSITY,target=target,frames=rows)
    write('run-head.json',data)
    _, data['acceptance'] = run_checks(after,target)
    write('run-head.json',data)
    return before,after,data


def build_fall(manifest):
    shutil.copytree(BASE/'frames',OUT/'frames',dirs_exist_ok=True)
    mids = read(BASE/'build-state.json')['mids']
    origins = read(HERE/'fix15/pose-origin.json')
    row = mids['ja1']['record']
    raw = row['hip_art_px'][1]-origins['reference_hip_art_y']
    assert math.isclose(raw,row['raw_lift_px'])
    cap = min(raw,12.)
    needs_ramp = abs(raw-cap)>1.5
    lifts = [raw-(raw-cap)*i/7 for i in range(1,7)]+[cap] if needs_ramp else [cap]
    clips = deepcopy(manifest['clips'])
    clips.update(deepcopy(read(BASE/'timing.json')['new_clips']))
    frames = []
    pose = image(OUT/'frames/ja1.png')
    strip = Image.new('RGBA',(200*len(lifts),175))
    for i,lift in enumerate(lifts):
        cell = Image.new('RGBA',pose.size)
        cell.paste(pose,(0,-round(lift)))
        assert np.count_nonzero(np.asarray(cell)[...,3])==np.count_nonzero(np.asarray(pose)[...,3])
        filename = f'frames/ja1-fall-{i}.png'
        cell.save(OUT/filename);strip.paste(cell,(200*i,0))
        frames.append(dict(drawing='move_ja1',ticks=1 if i<len(lifts)-1 else 14-i,
                           dx=0.,vx=[0.,0.],phase='preview',pose_lift_px=lift,
                           baked_shift_y_px=-round(lift),frame_file=filename))
    strip.save(OUT/'jump_fall.png')
    clips['jump_fall'].update(frames=frames,ticks=14,loop=False,hold_last=True,next=None,
                              sheet='jump_fall.png',frame_size=[200,175],pivot=[100,158])
    clips['jump_fall_long'].update(frames=[dict(frames[-1],ticks=6)],ticks=6,loop=False,
                                   hold_last=True,next=None,sheet=frames[-1]['frame_file'],
                                   frame_size=[200,175],pivot=[100,158],preview_only=True)
    origins['frames']['ja1'] = dict(hip_art_px=row['hip_art_px'],raw_lift_px=raw,
                                  lift_px=cap,landing_cap_applied=raw>12,
                                  ramp_lift_px=lifts,ramp_triggered=needs_ramp,
                                  max_continuous_hip_step_px=(raw-cap)/7 if needs_ramp else raw-cap)
    write('pose-origin.json',origins)
    return clips,mids,origins


def double_timeline(manifest,clips,mids):
    """Same fix16 60 Hz Euler loop, with one apex double-jump input."""
    ph = base.physics(manifest)
    speed = math.sqrt(2*ph['gravity']*manifest['physics_reference']['double_jump_extra_art_px']-
                      ph['apex_hang_speed']**2*ph['apex_compensation_scale'])
    origins = read(HERE/'fix15/pose-origin.json')['frames']
    origins.update({fid:r['record'] for fid,r in mids.items() if fid in base.AIR})
    result = {}
    for side,active in [('NOW',manifest['clips']),('FIX17',dict(manifest['clips'],**read(BASE/'timing.json')['new_clips'])),('NEW',clips)]:
        rows=[];x=0.
        def append(name,age,height=0.,**kw):
            nonlocal x
            index,f=base.frame_at(active[name],age)
            fid=f['drawing'].removeprefix('move_').removeprefix('deflect_')
            lift=f.get('pose_lift_px',origins.get(fid,{}).get('lift_px',0.)) if side!='NOW' and name.startswith('jump') else 0.
            rows.append(dict(clip=name,frame_index=index,id=fid,height_px=height,root_x=x,
                             pose_lift_px=lift,**kw))
        for age in range(12):append('idle',age)
        vx=0.
        for name,n in [('run_start',9),('run',12)]:
            phase=0.
            for age in range(n):
                vx=min(ph['run_speed'],vx+ph['run_accel']/60);x+=vx/60
                append(name,int(phase) if name=='run' else age)
                phase+=max(.35,min(1.,vx/ph['run_speed'])) if name=='run' else 1.
        height=0.;vy=-ph['jump_speed'];fired=False;double_age=-1;segment='';age=0
        for air_tick in range(1,181):
            impulse = not fired and vy>=0
            if impulse:
                fired=True;double_age=0;vy=-speed
            scale=0. if air_tick==1 else ph['apex_gravity_scale'] if abs(vy)<ph['apex_hang_speed'] else 1.
            vy+=ph['gravity']/60*scale;height=max(0.,height-vy/60);x+=ph['run_speed']/60
            if height==0:
                for age in range(active['jump_land']['ticks']):append('jump_land',age)
                break
            if double_age>=0 and double_age<active['double_jump']['ticks']:name='double_jump'
            elif fired and vy<100:name='double_jump_rise' if vy<-100 else 'double_jump_apex'
            else:name='jump_takeoff' if air_tick<=5 else 'jump_rise' if vy<-100 else 'jump_apex' if vy<100 else 'jump_fall'
            age=age+1 if name==segment else 0;segment=name
            append(name,age,height,air_tick=air_tick,vy=vy,gravity_scale=scale,double_impulse=impulse)
            if fired:double_age+=1
        else:raise AssertionError('Double jump did not land')
        for age in range(12):append('idle',age)
        result[side]=rows
    for side in ('FIX17','NEW'):
        for a,b in zip(result['NOW'],result[side]):
            assert all(a[k]==b[k] for k in ('height_px','root_x'))
    return result,dict(double_jump_speed=speed,input='First tick after first apex vy >= 0; 18-tick R1-R8 then D5 until vy >= 100.')


def art(manifest):
    cells,drawings=base.load_art(manifest)
    for name in ('double_jump','double_jump_rise','double_jump_apex','jump_fall_long'):
        clip=manifest['clips'][name];w,h=clip['frame_size'];strip=image(preview.GAME/clip['sheet'])
        for i,f in enumerate(clip['frames']):
            cells[name,i]=strip.crop((i*w,0,(i+1)*w,h))
    drawings.update({f'run48_{i}':image(OUT/f'frames/run48_{i}.png') for i in range(48)})
    return cells,drawings


def drawing_for(row,side,manifest,clips,cells,drawings):
    name=row['clip'];clip=manifest['clips'][name]
    lift=row['pose_lift_px']
    if side=='NEW' and name in ('jump_fall','jump_fall_long'):
        frame=clips[name]['frames'][row['frame_index']]
        return image(OUT/frame['frame_file']),[100,158],row['height_px']
    if side=='NEW' and name=='run':
        return drawings[row['id']],clip.get('pivot',manifest['character_canvas']['pivot']),0.
    if side!='NOW' and (name in base.SEQUENCES or name.startswith('jump')):
        return drawings[row['id']],[100,158],row['height_px']+lift
    return cells[name,row['frame_index']],clip.get('pivot',manifest['character_canvas']['pivot']),row['height_px']


def preview_all(manifest,clips,mids,run_data):
    ticks,ph=base.timelines(manifest,clips,mids)
    double,inputs=double_timeline(manifest,clips,mids)
    before17=read(BASE/'timing.json')['timelines']['NEW']['jump']
    tracks=dict(jump={s:ticks[s]['jump'] for s in ('NOW','NEW')},
                dj={s:double[s] for s in ('NOW','NEW')},run={})
    for side in ('NOW','NEW'):
        tracks['run'][side]=[dict(clip='run',frame_index=i%48,id=f'run48_{i%48}',height_px=0.,root_x=0.,pose_lift_px=0.) for i in range(96)]
    cells,drawings=art(manifest);files=[]
    (OUT/'review').mkdir(exist_ok=True)
    for name,columns in tracks.items():
        width=880 if name=='dj' else 320
        count=max(map(len,columns.values()));renders=[]
        for i in range(count):
            pair=Image.new('RGB',(width*4,720),preview.BG)
            for col,side in enumerate(('NOW','NEW')):
                row=columns[side][min(i,len(columns[side])-1)]
                im,pivot,height=drawing_for(row,side,manifest,clips,cells,drawings)
                original=preview.PIVOT;preview.PIVOT=tuple(pivot)
                try:frame=preview.render_frame(im,height,f'{side} | {row["id"]} | tick {i+1}',row['root_x'] if name=='dj' else 0.,pixel_text=True,canvas_width=width)
                finally:preview.PIVOT=original
                if name=='run':
                    line=round((330-pivot[1]+run_data['target']['mean_y'])*2)
                    ImageDraw.Draw(frame).line((60,line,580,line),fill=(220,120,120))
                pair.paste(frame,(col*width*2,0))
            renders.append(pair)
        files+=base.save_pair(name+'_compare',renders[::2])
        # Every tick is decoded and available in labelled pages, including odd GIF omissions.
        for start in range(0,count,8):
            # Crop each column around the character for readable per-tick review.
            page=Image.new('RGB',(1200,4*400),preview.BG);draw=ImageDraw.Draw(page)
            for j,frame in enumerate(renders[start:start+8]):
                for col,side in enumerate(('NOW','NEW')):
                    row=columns[side][min(start+j,len(columns[side])-1)]
                    im,pivot,height=drawing_for(row,side,manifest,clips,cells,drawings)
                    box=im.getbbox();root_x=round(row['root_x']) if name=='dj' else 0
                    left=col*width*2+2*(160+root_x-pivot[0]+box[0])-12
                    top=max(0,min(370,2*(330-pivot[1]-round(height)+box[1])-10))
                    crop=frame.crop((left,top,left+300,top+350))
                    x=(j%2)*600+col*300;y=(j//2)*400
                    page.paste(crop,(x,y+35));draw.text((x+5,y+8),f'{side} tick {start+j+1} {row["id"]}',fill=preview.TEXT)
            page.save(OUT/'review'/f'{name}-{start+1:03}.png')
    def landing(rows,side):
        i=next(i for i,r in enumerate(rows) if r['clip']=='jump_land')
        world=[]
        for row in rows[i-1:i+1]:
            im,pivot,height=drawing_for(row,side,manifest,clips,cells,drawings)
            world.append(330-pivot[1]-round(height)+im.getbbox()[3]-1)
        return dict(ticks=[i,i+1],sole_world_y_px=world,downward_step_px=world[1]-world[0])
    falls={name:{'fix17':landing(prior,'FIX17'),'fix18':landing(current,'NEW')} for name,prior,current in
           [('single_jump',before17,tracks['jump']['NEW']),('double_jump',double['FIX17'],double['NEW'])]}
    timing=dict(tick_rate=60,old_clips=manifest['clips'],new_clips=clips,physics=ph,
                double_jump_input=inputs,timelines=tracks,fix17_double_timeline=double['FIX17'],
                landing=falls,files=files,mids=mids,
                preview_drawing_files={f'run48_{i}':f'frames/run48_{i}.png' for i in range(48)})
    write('timing.json',timing)
    return timing


def plot_head(data):
    canvas=Image.new('RGB',(1500,820),preview.BG);draw=ImageDraw.Draw(canvas)
    font=ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',21)
    draw.text((35,15),'Run head path · 48 frames/48 ticks · original measurement method · art pixels',fill='white',font=font)
    colors={'before':'#eea36b','after':'#71e1c6','target':'#db8ed6'}
    for panel,key,limits in [(0,'y',(23,31)),(1,'x',(117,123))]:
        top=100+panel*350;bottom=top+260
        xy=lambda i,v:(100+i/47*1340,bottom-(v-limits[0])/(limits[1]-limits[0])*260)
        draw.text((20,top-35),'Crown y (positive downward)' if key=='y' else 'Head x centroid',fill='white',font=font)
        for v in range(limits[0],limits[1]+1):
            y=xy(0,v)[1];draw.line((100,y,1440,y),fill='#404650');draw.text((45,y-12),str(v),fill='white',font=font)
        for label in ('before','after','target'):
            values=[r[label][key] if label!='target' else r['target_'+key] for r in data['frames']]
            draw.line([xy(i,v) for i,v in enumerate(values)],fill=colors[label],width=3)
        for i in (0,12,24,36,47):
            x=xy(i,limits[0])[0];draw.text((x-8,bottom+8),str(i),fill='white',font=font)
        for i in (0,24):
            x=xy(i,limits[0])[0];draw.line((x,top,x,bottom),fill='#b5a871',width=2)
    for i,(label,text) in enumerate([('before','NOW'),('after','NEW'),('target','Target')]):
        draw.text((1000+i*150,50),text,fill=colors[label],font=font)
    draw.text((80,780),'x: centroid of opaque pixels in top 16 rows. y: first opaque row. Vertical lines: footstep 0/24.',fill='white',font=font)
    canvas.save(OUT/'run-head-path.png')


def check_outputs():
    baseline=read(OUT/'baseline.json')
    paths={p.relative_to(ROOT).as_posix() for folder in (ROOT/'game',SOURCE) for p in folder.rglob('*') if p.is_file() and not p.is_relative_to(OUT)}
    assert paths==set(baseline),'Protected inventory changed'
    for path,digest in baseline.items():
        assert hashlib.sha256((ROOT/path).read_bytes()).hexdigest()==digest,path
    for name,args in [('branch',['branch','--show-current']),('head',['rev-parse','HEAD'])]:
        assert subprocess.check_output(['git',*args],cwd=ROOT,encoding='utf-8').strip()==(OUT/f'initial-{name}.txt').read_text(encoding='utf-8').strip()
    unchanged=[]
    for path in (BASE/'frames').glob('*.png'):
        assert path.read_bytes()==(OUT/'frames'/path.name).read_bytes(),path.name
        unchanged.append(path.name)
    data=read(OUT/'run-head.json');manifest=read(preview.GAME/'manifest.json')
    old=game_run(manifest);new=[image(OUT/f'frames/run48_{i}.png') for i in range(48)]
    measured,metrics=run_checks(new,data['target'])
    for i,row in enumerate(data['frames']):
        assert row['after']==measured[i]
        assert np.array_equal(np.asarray(old[i])[row['fixed_output_from_row']:],np.asarray(new[i])[row['fixed_output_from_row']:])
        source=image(SOURCE/row['source']);moved=image(OUT/f'source/run48_{i}.png')
        assert np.array_equal(np.asarray(source)[565:],np.asarray(moved)[565:])
        expected=move_run(source,row['dx_source_px'],row['dy_source_px'],i)
        assert expected.tobytes()==moved.tobytes()
        if i in (17,19):
            interior=np.asarray(source)[...,3]>127
            for _ in range(16):interior=dc.morphology(interior,dc.NDIMAGE.generate_binary_structure(2,1),True)
            interior[:510]=False;interior[565:]=False
            assert not np.any(interior & (np.asarray(moved)[...,3]<128)),(i,'Hand mask splits solid thigh')
        rebuilt,_=sample_run(moved,row['sample_offset'],new[i].size)
        assert rebuilt.tobytes()==new[i].tobytes()
    timing=read(OUT/'timing.json');prior=read(BASE/'timing.json')
    origin=read(OUT/'pose-origin.json')['frames']['ja1']
    assert origin['landing_cap_applied'] and origin['lift_px']==12.
    assert math.isclose(origin['raw_lift_px'],origin['hip_art_px'][1]-read(HERE/'fix15/pose-origin.json')['reference_hip_art_y'])
    assert origin['ramp_lift_px']==[origin['raw_lift_px']-(origin['raw_lift_px']-12)*i/7 for i in range(1,7)]+[12.]
    for name,clip in prior['new_clips'].items():
        if name!='jump_fall':assert clip==timing['new_clips'][name],name
    for name in ('run','double_jump','double_jump_rise','double_jump_apex'):
        assert timing['new_clips'][name]==manifest['clips'][name]
    for rows in (timing['timelines']['dj']['NOW'],timing['timelines']['dj']['NEW'],timing['fix17_double_timeline']):
        impulse=next(r for r in rows if r.get('double_impulse'))
        assert math.isclose(impulse['vy'],-timing['double_jump_input']['double_jump_speed']+timing['physics']['gravity']/60)
        assert [r['id'] for r in rows if r['clip']=='run'][:2]==['run48_0','run48_0']
    for name in ('jump_fall','jump_fall_long'):
        clip=timing['new_clips'][name]
        assert clip['hold_last'] and not clip['loop']
        assert all(f['drawing']=='move_ja1' for f in clip['frames'])
        for f in clip['frames']:
            cell=Image.new('RGBA',(200,175));cell.paste(image(OUT/'frames/ja1.png'),(0,-round(f['pose_lift_px'])))
            assert cell.tobytes()==image(OUT/f['frame_file']).tobytes()
    assert timing['timelines']['jump']['NOW']==prior['timelines']['NOW']['jump']
    for new_row,old_row in zip(timing['timelines']['jump']['NEW'],prior['timelines']['NEW']['jump']):
        assert new_row['height_px']==old_row['height_px']
        if new_row['clip']!='jump_fall':assert new_row==old_row
    for meta in timing['files']:
        factor=meta['speed_divisor'];delays=[(30 if i%2==0 else 40)*factor for i in range(meta['stored_frames'])];delays[-1]+=500*factor
        assert delays==meta['durations_ms']
        with Image.open(OUT/meta['file']) as gif:
            assert gif.n_frames==meta['stored_frames'] and gif.info['loop']==0
            for i,delay in enumerate(delays):
                gif.seek(i);assert gif.info['duration']==delay
                assert hashlib.sha256(gif.convert('RGB').tobytes()).hexdigest()==meta['decoded_rgb_sha256'][i]
    result=dict(accepted=True,run=metrics,game_files=sum(p.startswith('game/') for p in paths),
                protected_files=len(paths),unchanged_fix17_frames=unchanged,branch_and_head_unchanged=True,
                feet_exact=True,gif_decoded_check=True,landing=timing['landing'])
    write('verification.json',result)
    print(json.dumps(result,ensure_ascii=True),flush=True)
    return result


def report(result):
    run=read(OUT/'run-head.json');origin=read(OUT/'pose-origin.json')['frames']['ja1'];timing=read(OUT/'timing.json')
    lines=['# fix18 fall and run preview — 2026-11-15','','Offline preview only. No game changes or confirmation of game feel.',
           '', '## Falling', '',
           'Remove F1/F2. jump_fall / jump_fall_long and the double jump after R1–R8 and D5 all use fix17 ja1 with unchanged PNG bytes. jump_fall retains 14 ticks, jump_fall_long 6. Both use hold_last without looping.',
           f"- pose_origin raw lift={origin['raw_lift_px']:.9f}, final pose cap=12 px, landing_cap_applied=true.",
           '- L3 registered hip is 90.4032323794. Applying the cap directly puts the ja1 hip at 104.1547583223, a 13.7515 px change exceeding 1.5 and triggering a six-tick baked ramp.',
           f"- Under the fix15 seven-interval method, the first six ticks use lifts {', '.join(f'{v:.6f}' for v in origin['ramp_lift_px'][:-1])}, then hold 12. The hip changes {origin['max_continuous_hip_step_px']:.6f} px per ramp tick, reducing the jump but still exceeding 1.5 px. Rounded baked pixel steps are 2 px.",'',
           '| Landing sole drop (art px) | fix17 | fix18 |','|---|---:|---:|']
    for name,label in [('single_jump','Single jump'),('double_jump','Double jump')]:
        d=timing['landing'][name];lines.append(f"| {label} | {d['fix17']['downward_step_px']} | {d['fix18']['downward_step_px']} |")
    lines+=['','Measure the lowest opaque pixel from the last airborne frame to the first grounded frame, including physical height, pivot and lift rounding. Original ja1/F2 soles both sit at y157 with final lift 12, so the drop does not decrease further.',
            'Single jump uses the fix17 timeline and physics. Since fix17 has no double-jump timeline, use fix16 60Hz Euler with current physics, entering double jump on the tick after the first apex. R1–R8 take 18 ticks, then D5 until vy>=100. The FIX17 column uses the fix17 fall sequence on the same trajectory as NEW, without substituting old fix15 physics for the current game.',
            '', '## Run', '',
            'Sources: final_run/derived/run48/frame-0.png through frame-47.png (1000×800). Use original pix_rows.down / pixel sampling and final_air/pal_v6.png via detail_compare._area. This run pipeline has no tone_correct step and received no additional color changes. Resampling all 48 original frames matches current game RGBA pixel for pixel.',
            f"- Source pixel density {DENSITY:.12f}. Use original sampled-frame to game-canvas offsets without recalculating anchor/lift.",
            '- Crown y is the first alpha row. x is the centroid of all opaque pixels in the first 16 rows starting there, exactly reproducing the specified original range.',
            '- Smoothing amplitude: fit original y with a constant and first/second periodic Fourier components. Take half of the smoothed half peak-to-peak amplitude, capped at 1.5.',
            f"- Target y(t)={run['target']['mean_y']:.6f}+{run['target']['amplitude']:.6f} cos(4πt/48), x={run['target']['mean_x']:.6f}. Footsteps 0/24 coincide with maximum downward displacement.",
            '- For y use warp_body in final_combo/head_path.py. For x reuse compose_combo.affine to shear the same leg segment horizontally while shifting the upper body by integer pixels. Source hip line 510, fixed line 565. Protect hanging arms through the existing upper_body_polygons mechanism. Source RGBA is identical at and below 565. No shifting finished pixels or new sampling/deformation algorithm.',
            f"- Acceptance: maximum y target error {result['run']['y_target_max']:.6f} ≤0.5 px; x range {result['run']['x_range']:.6f} ≤1 px; adjacent y {result['run']['adjacent_y_max']:.6f} and x {result['run']['adjacent_x_max']:.6f} ≤1 px including the loop seam.",
            '- Original soles and fixed lower regions match pixel for pixel at source resolution and on the final 228×135 canvas.',
            '', '## Files and validation', '',
            '- jump_compare / dj_compare / run_compare pair NOW current game strips and NEW at normal speed and _slow4. Run stays in place for 96 ticks (two loops), with a fixed line at mean crown height. NOW single jump uses the saved fix17 current-game timeline; double-jump columns share one current-physics input scenario.',
            '- Sample GIFs every 2 ticks with alternating 30/40ms durations and an extra 500ms on the final frame. slow4 multiplies all durations by 4. The specified 35ms average is not exact 60Hz playback. Decode every GIF frame to validate RGB hashes and timing.',
            '- frames/ contains all 10 original fix17 PNGs, 48 NEW run frames and baked ja1 variants. source/ holds 48 corrected originals and review/ covers all ticks. run-head-path.png and run-head.json retain curves and per-frame measurements.',
            f"- Inventories and SHA256 match for {result['game_files']} game/ files and {result['protected_files']} existing game+source files. All 10 fix17 frames retain their bytes. Outside falling, clip timing is unchanged. Run remains 48 frames at 1 tick each with events 0/24. Branch and HEAD are unchanged.",
            '- This pass leaves fix17 brightness as recorded. The six frames outside ±4 remain unresolved.',
            '', 'Recheck from repository root:', '', '```powershell',
            '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix18/build_fix18.py --check',
            '```', '', '## Frame inspection', '',
            (OUT/'visual-review.md').read_text(encoding='utf-8') if (OUT/'visual-review.md').exists() else 'Pending.', '',
            'Offline numerical, pixel, preview and visual checks only. No interactive playtest or confirmation of feel.','']
    (OUT/'report.md').write_text('\n'.join(lines),encoding='utf-8')


if __name__ == '__main__':
    manifest = read(preview.GAME / 'manifest.json')
    before = game_run(manifest)
    if '--baseline-test' in sys.argv:
        run_checks(before, run_targets([head(im) for im in before]))
    elif '--run' in sys.argv:
        build_run(manifest)
    else:
        if '--check' not in sys.argv:
            clips,mids,origins=build_fall(manifest)
            if '--reuse-run' not in sys.argv:build_run(manifest)
            data=read(OUT/'run-head.json');plot_head(data)
            preview_all(manifest,clips,mids,data)
        result=check_outputs();report(result)
