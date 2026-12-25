import sys
from PIL import Image
n=['RubberCaptain','RubberAwakened','TriplePirate','FoxRascal','BlindfoldMage','CurseTyrant','OrangeFighter']
D='tools/claude_runs/originality_batch1/'
I=[Image.open(D+x+'_%s.jpg'%sys.argv[1]) for x in n]
w=800;b=(0,int(I[0].height*.12),I[0].width,int(I[0].height*.88));h=int((b[3]-b[1])*w/I[0].width);c=Image.new('RGB',(w*2,h*4))
for i,x in enumerate(I):c.paste(x.crop(b).resize((w,h)),((i%2)*w,i//2*h))
c.save(D+'_sheet_%s.jpg'%sys.argv[1])
