"""fr_sheet.py : the four proof sheets of the FoxRascal rework, out of the last recordings (a scene starts S seconds into its video)"""
import json,subprocess
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw,ImageFont
D='fox_rework/'; W=422; H=206; font=ImageFont.truetype('arialbd.ttf',18)
def shot(x):
    i,v,s=x; f=f'{D}_s{i}.png'; subprocess.run(['ffmpeg','-y','-loglevel','error','-ss',str(s),'-i',v,'-frames:v','1',f],check=True); return Image.open(f).convert('RGB')
def sheet(out,rec,S,rows,color):
    v=json.load(open(f'{D}_{rec}.json'))["artifacts"]["video"]; ts=[t for _,r in rows for t in r]
    with ThreadPoolExecutor(4) as p: ims=list(p.map(shot,[(i,v,t+S) for i,t in enumerate(ts)]))
    page=Image.new('RGB',(1280,len(rows)*(H+30)),(12,8,20)); d=ImageDraw.Draw(page)
    for n,im in enumerate(ims):
        r,c=divmod(n,3)
        if c==0: d.text((8,r*(H+30)+5),rows[r][0],color,font)
        im=im.resize((W,int(im.height*W/im.width)),Image.LANCZOS); o=(im.height-H)//2; page.paste(im.crop((0,o,W,o+H)),(c*(W+7),r*(H+30)+28))
    page.save(D+out,quality=90); print(out,page.size)
sheet('1_Q_clone_orb.jpg','Q_a',.88,[("1  CLONE POOFS IN, SCULPTS THE ORB IN HIS RIGHT HAND  0-0.95 s",[.12,.42,.85]),("2  ORB STABLE, CLONE GONE  0.95-1.15 s, THEN THE DASH",[1.02,1.12,1.4]),("3  SLAM  1.62 s, AND BACK INTO PLAY",[1.56,1.78,2.0])],(170,235,255))
sheet('2_E_three_clone_shuriken.jpg','E_a',.88,[("1  TWO CLONES, FOUR BLADES  0-1.05 s",[.2,.6,.95]),("2  WIND-UP AND THROW  1.05-1.7 s",[1.18,1.4,1.58]),("3  WIND DOME, THEN THE BALL SLAMS THROUGH  1.7-2.5 s",[1.85,2.02,2.2])],(170,235,255))
sheet('3_R_spirit_fox_orb.jpg','R_a',.85,[("1  THE FOX RISES  0-1.2 s",[.2,.75,1.12]),("2  NINE TAILS FEED THE ORB, SLOW MOTION  1.2-2.8 s",[1.75,2.2,2.72]),("3  COMPRESSION, STILLNESS, EYE GLINT  2.8-3.4 s",[2.86,3.0,3.3]),("4  MANGA FRAME, THEN THE BLAST  3.4-4.2 s",[3.47,3.75,4.05]),("5  DOWN THE STREET, DETONATION  4.2-5.7 s",[4.5,4.9,5.13])],(255,205,120))
sheet('4_fusion_fox_arrow.jpg','F_clash',0,[("FOX SPIRIT ARROW  1  THE TWO STAND UP",[4.35,4.65,5.0]),("2  THE BOW IS DRAWN, THE FOX FEEDS THE TIP",[5.5,6.1,6.8]),("3  LOOSED",[7.0,7.25,7.45])],(222,190,255))
