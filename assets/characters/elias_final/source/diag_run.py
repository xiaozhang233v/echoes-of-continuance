import json, numpy as np
from PIL import Image, ImageDraw
F='out/frames/'; A=json.load(open(F+'anchors.json'))
Z=5; W=90; H=96
ims=[Image.open(F+f'run16_{i}.png').convert('RGBA') for i in range(16)]
def place(i):
    c=Image.new('RGBA',(W,H)); im=ims[i]; a=A[f'run16_{i}']
    x=round(W/2-a['ax']); y=round(H-4-im.height-a['lift']); c.paste(im,(x,y),im); return c
rows=[]
sheet=Image.new('RGB',(W*Z*8,H*Z*2),(30,40,45))
for i in range(16):
    cur=place(i); prev=place((i-1)%16)
    bg=Image.new('RGBA',(W,H),(30,40,45,255))
    p=np.asarray(prev).copy(); p[...,3]=(p[...,3]*0.35).astype(np.uint8)
    # tint prev red
    p[...,0]=255; p[...,1]=80; p[...,2]=80
    bg.alpha_composite(Image.fromarray(p)); bg.alpha_composite(cur)
    big=bg.resize((W*Z,H*Z),Image.NEAREST); d=ImageDraw.Draw(big); d.text((6,6),f'{i} {"key"+str(i//2) if i%2==0 else "tween"}',fill=(255,255,255))
    sheet.paste(big,((i%8)*W*Z,(i//8)*H*Z))
sheet.save('out/diag_run_onion.png'); print(sheet.size)
