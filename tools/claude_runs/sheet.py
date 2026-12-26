"""sheet.py <out> <in> ... - puts screenshots in one picture, two across."""
import sys; from PIL import Image
d="fusion_wave1/"; I=[Image.open(d+f+".jpg") for f in sys.argv[2:]]; w=760; I=[i.resize((w,i.height*w//i.width)) for i in I]; h=max(i.height for i in I)
s=Image.new("RGB",(2*w,h*-(-len(I)//2)))
for n,i in enumerate(I): s.paste(i,(n%2*w,n//2*h))
s.save(d+sys.argv[1]+".jpg",quality=85)
