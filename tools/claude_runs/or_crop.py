"""or_crop.py out x0,y0,x1,y1 cols rec:t ... : zoomed crops (fractions of the frame) out of the last recordings"""
import sys,json,subprocess
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
D='orange_reaper_rework/'; out=sys.argv[1]; b=[float(x) for x in sys.argv[2].split(',')]; n=int(sys.argv[3])
def times(a):
    if "+" not in a: return [a]
    r,t=a.split(":"); s,q=t.split("+"); d,k=q.split("*"); return [f"{r}:{float(s)+float(d)*i:.2f}" for i in range(int(k))]
def g(x):
    i,a=x; r,t=a.split(':'); v=json.load(open(f'{D}_{r}.json'))["artifacts"]["video"]; f=f'{D}_{out}_{i}.png'
    subprocess.run(['ffmpeg','-y','-loglevel','error','-ss',t,'-i',v,'-frames:v','1',f],check=True); m=Image.open(f).convert('RGB'); m=m.crop([int(b[k]*(m.width,m.height)[k%2]) for k in range(4)]); w=1600//n; return m.resize((w,m.height*w//m.width),Image.LANCZOS)
with ThreadPoolExecutor(6) as p: L=list(p.map(g,enumerate([y for a in sys.argv[4:] for y in times(a)])))
w,h=L[0].size; P=Image.new('RGB',(w*n,h*-(-len(L)//n)))
for i,m in enumerate(L): P.paste(m,(i%n*w,i//n*h))
P.save(D+out+'.jpg',quality=90)
