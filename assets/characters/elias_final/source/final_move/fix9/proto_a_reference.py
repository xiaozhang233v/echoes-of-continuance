import json,sys
import numpy as np
from PIL import Image,ImageDraw
B=r'C:/Users/<user>/Documents/ChatGPT/CAO_Final/assets/characters/elias_final/source/final_move/fix8/'
G=2522.725;J=730.44;DJ=595.51;AS=.5;H=100.
O=json.load(open(B+'pose-origin.json'))['frames']
img={n:Image.open(B+f'frames/{n}.png').convert('RGBA') for n in 'j1 L1 L2 L3 L4 L5 D1 D2 D3 D4 D5 j6'.split()}
hip={n:O[n]['hip_art_px'][1] for n in O}
hip['j1']=hip['L1'];hip['j6']=hip['L1']
def ext(n):
    a=np.array(img[n])[:,:,3]>0;y=np.where(a.any(1))[0];return hip[n]-y[0],y[-1]-hip[n]
PLAIN=[('D1',2),('D2',3),('D3',3),('D4',2),('D5',2)]
A1=[('D1',1),('D3',1),('D2',5),('D3',5),('D4',3),('D5',1)]
def run(seq,mono):
    # first jump to apex, then double jump; returns (frame,hip_world) per tick, y up
    out=[];y=0;vy=-J
    for t,n in enumerate(['j1']*2+['L1']*3):
        vy+=G*(AS if abs(vy)<H else 1)/60;y+=vy/60;out.append((n,-y+58))
    while vy<0:
        vy+=G*(AS if abs(vy)<H else 1)/60;y+=vy/60;out.append(('L2' if vy<-100 else 'L3',-y+58))
    # double
    vy=-DJ;ticks=[n for n,k in seq for _ in range(k)]
    prev=None;c=58;idx=0;off=0
    for n in ticks+['D5']*100:
        vy+=G*(AS if abs(vy)<H else 1)/60;y+=vy/60
        if vy>=100: break
        p=-y+58
        s=p
        if mono and prev is not None:
            a,b=ext(n)
            if idx<len(ticks): s=max(p,prev[0]+b,prev[1]-a)
            else: off=max(0,off-1.0); s=p+off
        if mono: off=s-p
        idx+=1
        a,b=ext(n);prev=(s-b,s+a);out.append((n,s))
    # fall
    k=0
    while y<0:
        vy+=G*(AS if abs(vy)<H else 1)/60;y+=vy/60;k+=1;n='L4' if k<=6 else 'L5';out.append((n,-y+58))
    out+= [('j6',58)]*5
    return out
def frame(seq,i,W=260,HH=380,base=350):
    S=Image.new('RGBA',(W,HH),(62,66,72,255));d=ImageDraw.Draw(S)
    d.line([(0,base),(W,base)],fill=(150,150,150))
    n,s=seq[min(i,len(seq)-1)]
    im=img[n];S.alpha_composite(im,(W//2-100,int(round(base-s-hip[n]))-0))
    return S
def pair(a,b,i):
    A=frame(a,i);B_=frame(b,i);S=Image.new('RGBA',(A.width*2+4,A.height),(0,0,0,255));S.paste(A,(0,0));S.paste(B_,(A.width+4,0))
    return S.convert('P',palette=Image.ADAPTIVE)
cur=run(PLAIN,False);fix=run(A1,True)
print(len(cur),len(fix))
for name,q in(('cur',cur),('fix',fix)):
    print(name)
    for n,s in q[20:45]:
        a,b=ext(n);print(' ',n,round(s,1),'head',round(s+a,1),'foot',round(s-b,1))
N=max(len(cur),len(fix))
for sl,fn in((1,'cmp1.gif'),(4,'cmp4.gif')):
    fr=[pair(cur,fix,i) for i in range(N)]
    dur=[max(20,int(1000/60*sl))]*N
    fr[0].save(fn,save_all=True,append_images=fr[1:],duration=dur,loop=0,disposal=2)
