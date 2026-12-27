"""mn_sheet.py : the three proof sheets of the MaskedNinja rework, out of the last recordings (a scene starts S seconds into its video)"""
import json,subprocess
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw,ImageFont
D='masked_ninja_polish/'; W=422; H=206; font=ImageFont.truetype('arialbd.ttf',18)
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
SHEETS=[('1_Q_lightning_blade.jpg',[("1  LOW CROUCH, LIGHTNING SHRIEKS ROUND THE RIGHT HAND  0-0.74 s","Q_A0",B,[.25,.45,.66]),("2  GONE: AFTERIMAGES DOWN THE STREET, INTO THE CHEST  0.74-1.35 s","Q_A0",B,[.8,.9,1.2]),("3  IMPACT FRAME AND THE JAGGED SLASH  1.35 s","Q_A0",B,[1.32,1.42,1.5]),("4  HOME AGAIN, INTO THE PIERCING DASH","Q_A0",B,[1.62,1.75,2.0])],(150,225,255)),
('2_E_kamui_blackholes.jpg',[("1  CUTSCENE: THE EYE OPENS, THE PICTURE TURNS ROUND IT  0-0.74 s","E_A0",B,[.2,.42,.63]),("2  CUTSCENE: THE FOUR TEAR OPEN BEHIND THE PADDLES","E_A0",B,[.86,.98,1.16]),("3  CUTSCENE: THE CORD, THE BLOCKS GO IN, THE EXIT AT THE BOSS","E_A0",B,[1.28,1.42,1.8]),("4  IN PLAY: THE FOUR LIVE HOLES BEHIND THE PADDLE","SAVE@0,.25,1,1",0,[.35,.5,.62]),("5  IN PLAY: A LOST BALL IS WARPED TO THE BOSS","SAVE@.1,0,.9,1",0,[.8,.92,1.2])],(255,90,110)),
('3_R_winged_titan.jpg',[("1  CRIMSON GLINT, THE GIANT RISES  0-1.1 s","R_A0",B,[.28,.62,.95]),("2  CROSSED ARMS, WINGS, THE TWIN STARS  1.1-2.65 s","R_A0",B,[1.25,1.85,2.5]),("3  THE LAUNCH AND THE IMPACT FRAME  2.65-3.45 s","R_A0",B,[2.8,3.06,3.2]),("4  THE BARRAGE OUT OF THE RIFTS  3.45-5.2 s","R_A0",B,[3.95,4.2,4.4]),("5  INTO THE BOSS","R_A0",B,[4.6,4.75,4.95])],(140,205,255))]
for q in SHEETS:
    if len(sys.argv)<2 or sys.argv[1] in q[0]: sheet(*q)
