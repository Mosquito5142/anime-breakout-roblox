# builds the per-hero recoloured textures of the originality pass (same UVs, only swatches change)
import os
import numpy as np
from PIL import Image
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),"originality_batch1","tex")
O2=D.replace("originality_batch1","originality_batch1_r2")
def rgb(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)],float)
LUM=np.array([.299,.587,.114])
def ramp(px,target):
    """keep the painted light-to-dark ramp of a swatch, change its colour"""
    l=px@LUM; ref=np.percentile(l,70); k=(l/ref)[...,None]; t=rgb(target)
    return np.clip(np.where(k<=1,t*k,t+(255-t)*np.clip((k-1)*.8,0,1)),0,255)
def cells(name,src,edits,copy=(),flat={},stripes={}):
    a=np.asarray(Image.open(os.path.join(D,src)).convert("RGBA")).astype(float).copy(); o=a.copy()
    for (cx,cy),t in edits.items():
        s=np.s_[cy*64:cy*64+64,cx*64:cx*64+64]; q=np.s_[5*64:6*64,0:64] if (o[s][...,:3]@LUM).mean()<60 and (rgb(t)@LUM)>90 else s # near-black swatches have no usable shading: take a plain one's
        a[s][...,:3]=ramp(o[q][...,:3],t)
    for (dx,dy),(sx,sy) in copy: a[dy*64:dy*64+64,dx*64:dx*64+64]=o[sy*64:sy*64+64,sx*64:sx*64+64]
    for (cx,cy),t in flat.items(): a[cy*64:cy*64+64,cx*64:cx*64+64,:3]=rgb(t)
    for (cx,cy),(rows,t) in stripes.items():
        for y0,y1 in rows: a[cy*64+y0:cy*64+y1,cx*64:cx*64+64,:3]=rgb(t)
    Image.fromarray(a.round().astype("uint8"),"RGBA").save(os.path.join(O2,name))
A="src_106194625602876.png"
# vest crimson-orange, sash cream, shorts another blue, buttons teal, scar swatch = skin; awakened form keeps its white, sash deep blue
cells("RubberCaptain_body_r2.png",A,{(0,5):"DB5420",(4,5):"EADCB0",(6,6):"2F6FB8",(5,5):"1F7A8C",(0,4):"3F5FB8"},flat={(1,5):"F5C8A0"})
def soft_skin(name): # the shadow painted round the old scar uses the dark end of the skin swatch: keep that end light
    import os; from PIL import Image as I
    f=os.path.join(os.path.dirname(os.path.abspath(__file__)),"originality_batch1_r2","tex",name); im=I.open(f); px=im.load(); lim=(244,199,159)
    for x in range(64):
        for y in range(448,512):
            q=px[x,y]; px[x,y]=tuple(int(l-(l-c)*.12) if c<l else c for c,l in zip(q,lim))+tuple(q[3:])
    im.save(f)
soft_skin("RubberCaptain_body_r2.png")
cells("RubberCaptain_hat_r2.png",A,{(0,5):"1F5F9A"}) # straw stays, band deep blue
cells("RubberCaptain_cloud_r2.png",A,{(4,7):"E6DDF8",(5,7):"D2C4F0"})
# coat shifted to teal green, trousers to deep teal, sash to rust, earrings silver
cells("TriplePirate_body_r2.png",A,{(0,6):"2F8A78",(1,6):"1E4A55",(1,5):"A5552A",(5,5):"C2C8D2"})
cells("TriplePirate_bandana_r2.png",A,{(1,6):"1B4A2C"},stripes={(1,6):([(13,15),(18,20)],"8FB08A")}) # dark forest green with a fine pale line
cells("TriplePirate_eyes_r2.png",A,{},[((1,5),(1,7))]) # scar swatch = skin
cells("TriplePirate_blade_r2.png",A,{(1,5):"7A3B22",(1,6):"1C1C22",(5,4):"DCE6EE"}) # red-brown, black and white hilts
# coat a little bluer, collar line silver, buttons lost in the coat
cells("BlindfoldMage_body_r2.png",A,{(4,6):"1E3044",(5,6):"2F4C6E",(7,7):"C4CCD8",(5,5):"2F4C6E"})
def cols(name,edits):
    a=np.asarray(Image.open(os.path.join(D,"src_79602501288371.png")).convert("RGBA")).astype(float).copy(); o=a.copy()
    for c,t in edits.items():
        s=np.s_[512:1024,c*32:c*32+32]; a[s][...,:3]=ramp(o[s][...,:3],t)
    Image.fromarray(a.round().astype("uint8"),"RGBA").save(os.path.join(O2,name))
cols("OrangeFighter_r2.png",{3:"E2571C",4:"1D4A73",5:"EADFC0",7:"E2571C"}) # redder orange, steel blue undershirt, wristbands and boots, cream soles; the old emblem takes the colour of the gi
