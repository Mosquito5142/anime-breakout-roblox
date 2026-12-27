"""cm_sheet.py : the three proof sheets of the CrimsonMoon rework, out of the last recordings (a scene starts S seconds into its video)"""
import json,subprocess
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw,ImageFont
D='crimson_moon_rework/'; W=422; H=206; font=ImageFont.truetype('arialbd.ttf',18)
def shot(x):
    i,(rec,s),out=x; v=json.load(open(f'{D}_{rec}.json'))['artifacts']['video']; f=f'{D}_sh{out[0]}_{i}.png'; subprocess.run(['ffmpeg','-y','-loglevel','error','-ss',str(s),'-i',v,'-frames:v','1',f],check=True); return Image.open(f).convert('RGB')
def sheet(out,rows,color):
    ts=[(rec,t+S) for _,rec,S,r in rows for t in r]
    with ThreadPoolExecutor(4) as p: ims=list(p.map(shot,[(i,x,out) for i,x in enumerate(ts)]))
    page=Image.new('RGB',(1280,len(rows)*(H+30)),(12,8,20)); d=ImageDraw.Draw(page)
    for n,im in enumerate(ims):
        r,c=divmod(n,3)
        if c==0: d.text((8,r*(H+30)+5),rows[r][0],color,font)
        im=im.resize((W,int(im.height*W/im.width)),Image.LANCZOS); o=(im.height-H)//2; page.paste(im.crop((0,o,W,o+H)),(c*(W+7),r*(H+30)+28))
    page.save(D+out,quality=90); print(out,page.size)
B=.88
sheet('1_Q_inferno_spread.jpg',[("1  EYES, HAND-SEALS, INHALE, FIRE  0-1.3 s","bal",.6,[.3,.95,1.4]),("2  ONE LANE 13 STUDS WIDE TO THE BOSS  1.3-2.1 s","bal",.6,[1.6,1.75,1.9]),("3  IN PLAY: ONLY THE LANE WAS HIT, THE FIRE CREEPS OUT","bal",0,[3.1,4.0,4.6]),("4  IT DIES OUT, THE OUTER BLOCKS STILL STAND","bal",0,[5.2,6.0,8.0])],(255,190,110))
sheet('2_E_armored_fox.jpg',[("1  IT RISES IN FLAME, THE ARMOR LOCKS ON  0-1.0 s","E_a",B,[.35,.62,.8]),("2  ALL NINE TAILS ARMORED; ROAR  1.0-1.55 s","E_a",B,[1.18,1.4,1.55]),("3  TWIN BLADES, X-SLASH, CHARGE  1.7-2.2 s","CE_a",0,[2.36,2.44,2.75]),("4  THROUGH THE BOSS  2.45 s","E_a",B,[2.3,2.5,2.6])],(150,190,255))
sheet('3_R_twin_meteors.jpg',[("1  HE RISES, THE SHADOW SPREADS, HIS EYES  0-1.1 s","R_a",B,[.4,.75,1.0]),("2  THE FIRST METEOR  1.1-2.5 s","R_a",B,[1.6,2.1,2.35]),("3  IMPACT AND CRATER  2.5-3.4 s","R_a",B,[2.54,2.68,3.1]),("4  IT IS QUIET. HE LOOKS UP: THE SECOND, BIGGER ONE  3.4-4.4 s","R_a",B,[3.65,3.9,4.2]),("5  ON THE BOSS  4.4-5.9 s","R_a",B,[4.46,4.62,5.0]),("6  AWAKENED A4: IT SPLITS IN TWO","R_a4",B,[4.36,4.48,4.66])],(255,170,130))
