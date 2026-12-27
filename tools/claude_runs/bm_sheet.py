"""bm_sheet.py : proof sheet r1_cutscene_sheet.jpg from the last recording of R at A0. The scene starts at S in it."""
import json,subprocess,sys
from PIL import Image,ImageDraw,ImageFont
D='blindfold_r_rework/'; v=json.load(open(D+'_R_a.json'))["artifacts"]["video"]; S=float(sys.argv[1])
shots=[("1  LEVITATION + HAND SIGN  0.0-1.1 s",[.3,.65,.95]),("2  TWIN SPHERES, SLOW-MO  1.1-2.4 s",[1.3,1.8,2.3]),("3  VENN OVERLAP, THEN STILLNESS  2.4-3.7 s",[2.85,3.1,3.6]),("4  VIOLET GENESIS + LAUNCH  3.7-4.6 s",[3.8,4.05,4.42]),("5  ERASING CORRIDOR + IMPACT  4.6-5.9 s",[4.8,5.1,5.36])]
W=422;H=206; font=ImageFont.truetype('arialbd.ttf',18); sheet=Image.new('RGB',(1280,5*(H+30)),(12,8,20)); d=ImageDraw.Draw(sheet)
for r,(t,ts) in enumerate(shots):
    y=r*(H+30); d.text((8,y+5),t,(214,190,255),font)
    for c,s in enumerate(ts):
        subprocess.run(['ffmpeg','-y','-loglevel','error','-ss',str(s+S),'-i',v,'-frames:v','1',D+'_f.png'],check=True)
        im=Image.open(D+'_f.png').convert('RGB'); im=im.resize((W,int(im.height*W/im.width)),Image.LANCZOS); o=(im.height-H)//2; sheet.paste(im.crop((0,o,W,o+H)),(c*(W+7),y+28))
sheet.save(D+'r1_cutscene_sheet.jpg',quality=90); print(sheet.size)
