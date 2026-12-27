"""or_sheet.py : the three proof sheets of the OrangeReaper rework, out of the last recordings (a scene starts S seconds into its video)"""
import json,subprocess
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw,ImageFont
D='orange_reaper_rework/'; W=422; H=206; font=ImageFont.truetype('arialbd.ttf',18)
def shot(x):
    i,(rec,s),out=x; rec,_,box=rec.partition('@'); v=json.load(open(f'{D}_{rec}.json'))['artifacts']['video']; f=f'{D}_sh{out[0]}_{i}.png'; subprocess.run(['ffmpeg','-y','-loglevel','error','-ss',str(s),'-i',v,'-frames:v','1',f],check=True); m=Image.open(f).convert('RGB'); return m.crop([int(float(b)*(m.width,m.height)[k%2]) for k,b in enumerate(box.split(','))]) if box else m
def sheet(out,rows,color):
    ts=[(rec,t+S) for _,rec,S,r in rows for t in r]
    with ThreadPoolExecutor(6) as p: ims=list(p.map(shot,[(i,x,out) for i,x in enumerate(ts)]))
    page=Image.new('RGB',(1280,len(rows)*(H+30)),(12,8,20)); d=ImageDraw.Draw(page)
    for n,im in enumerate(ims):
        r,c=divmod(n,3)
        if c==0: d.text((8,r*(H+30)+5),rows[r][0],color,font)
        im=im.resize((W,int(im.height*W/im.width)),Image.LANCZOS); o=(im.height-H)//2; page.paste(im.crop((0,o,W,o+H)),(c*(W+7),r*(H+30)+28))
    page.save(D+out,quality=90); print(out,page.size)
B=.88
import sys
SHEETS=[('1_Q_crescent_fixed.jpg',[("1  GRIP, SPIRIT ENERGY COILS ALONG THE BLADE  0-0.7 s","Q_a0",B,[.2,.45,.62]),("2  THE DIAGONAL CUT AND THE MOON IT LETS GO  0.75-0.95 s","Q_a0",B,[.78,.86,.94]),("3  THE SMOOTH SHARP EDGE LEADS INTO THE BOSS, THE JAGGED SIDE TRAILS","Q_a0",B,[1.02,1.14,1.28]),("4  IMPACT, THE BOSS TAKES IT  1.45 s","Q_a0",B,[1.46,1.52,1.62]),("5  IN PLAY WITHOUT A SCENE (TEAM Q, ZOOMED): THE EDGE LEADS HERE TOO","TQ0@.38,.2,.62,.38",0,[1.16,1.22,1.3]),("6  IN PLAY, A6 TWIN CRESCENTS (ZOOMED): OUT THROUGH THE SIDE BLOCKS, EDGE FIRST","R_T6@.28,.2,.72,.53",0,[7.08,7.16,7.24]),],(150,220,255)),
('2_E_flash_step.jpg',[("1  DOWN ON HIS FINGERTIPS, THEN GONE  0-0.7 s","E_a0",B,[.2,.5,.78]),("2  WARP 1, WARP 2: WHITE-AND-INDIGO AFTERIMAGES, CROSSED CUTS","E_a0",B,[.93,1.18,1.36]),("3  WARP 3, INTO THE BOSS","E_a0",B,[1.55,1.72,1.82]),("4  AWAKENED A2: FOUR WARPS","E_a2",B,[.98,1.3,1.8])],(200,215,255)),
('3_R_spirit_mask_eclipse.jpg',[("1  HIS HAND WIPES ACROSS HIS FACE  0-0.85 s","R_a0",B,[.4,.72,.82]),("2  THE HALF-MASK LOCKS ON, BOTH EYES BLACK AND GOLD  0.9-1.4 s","R_a0",B,[.9,1.05,1.3]),("3  SLOW MOTION: THE BLACK BLADE, INDIGO AND CRIMSON PRESSURE  1.4-2.8 s","R_a0",B,[1.8,2.3,2.7]),("4  DEAD STILL, THE GOLDEN GLINT, THE CLEAVE  2.8-3.55 s","R_a0",B,[2.95,3.13,3.56]),("5  THE ECLIPSE CRESCENT, SHARP EDGE FIRST  3.6-4.2 s","R_a0",B,[3.72,3.88,4.06]),("6  THE STREET SPLITS  4.2-5.9 s","R_a0",B,[4.24,4.4,4.75]),("7  IN PLAY: THE MASK STAYS ON THE LIVE BALL FOR 6 S","mask_live",B,[7.2,9.0,11.4])],(255,170,170))]
for q in SHEETS:
    if len(sys.argv)<2 or sys.argv[1] in q[0]: sheet(*q)
