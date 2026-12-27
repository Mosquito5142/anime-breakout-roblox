"""or_big.py out rec:t rec:t ... : big stills (2 abreast) out of the last recordings, cut at the same time"""
import sys,json,subprocess
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
D='orange_reaper_rework/'
def g(x):
    i,a=x; r,t=a.split(':'); t=str(float(t)); v=json.load(open(f'{D}_{r}.json'))["artifacts"]["video"]; f=f'{D}_{sys.argv[1]}_{i}.png'
    subprocess.run(['ffmpeg','-y','-loglevel','error','-ss',t,'-i',v,'-frames:v','1',f],check=True); return Image.open(f).convert('RGB').resize((800,482))
with ThreadPoolExecutor(4) as p: L=list(p.map(g,enumerate(sys.argv[2:])))
P=Image.new('RGB',(1600,482*((len(L)+1)//2)))
for i,m in enumerate(L): P.paste(m,(i%2*800,i//2*482))
P.save(D+sys.argv[1]+'.jpg',quality=88)
