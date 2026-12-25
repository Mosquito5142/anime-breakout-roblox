# builds the per-hero recoloured textures of the originality pass (same UVs, only swatches change)
import os
import numpy as np
from PIL import Image
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),"originality_batch1","tex")
def rgb(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)],float)
LUM=np.array([.299,.587,.114])
def ramp(px,target):
    """keep the painted light-to-dark ramp of a swatch, change its colour"""
    l=px@LUM; ref=np.percentile(l,70); k=(l/ref)[...,None]; t=rgb(target)
    return np.clip(np.where(k<=1,t*k,t+(255-t)*np.clip((k-1)*.8,0,1)),0,255)
def cells(name,src,edits,copy=()):
    a=np.asarray(Image.open(os.path.join(D,src)).convert("RGBA")).astype(float).copy(); o=a.copy()
    for (cx,cy),t in edits.items():
        s=np.s_[cy*64:cy*64+64,cx*64:cx*64+64]; q=np.s_[5*64:6*64,0:64] if (o[s][...,:3]@LUM).mean()<60 and (rgb(t)@LUM)>90 else s # near-black swatches have no usable shading: take a plain one's
        a[s][...,:3]=ramp(o[q][...,:3],t)
    for (dx,dy),(sx,sy) in copy: a[dy*64:dy*64+64,dx*64:dx*64+64]=o[sy*64:sy*64+64,sx*64:sx*64+64]
    Image.fromarray(a.round().astype("uint8"),"RGBA").save(os.path.join(D,name))
A="src_106194625602876.png"
cells("RubberCaptain_body.png",A,{(0,5):"1F7A72",(4,5):"2B3A67",(6,6):"7A5230",(5,5):"D9A93A",(4,7):"D6E4F0",(5,7):"B4C6DA",(0,4):"C9B8F0"},[((1,5),(0,7))]) # vest, sash, shorts, buttons, awakened hair and sash; the scar swatch becomes skin
cells("RubberCaptain_cloud.png",A,{(4,7):"C9B8F0",(5,7):"A996DA"})
cells("TriplePirate_head.png",A,{(0,6):"B8BDC7",(2,6):"DDE1E8",(1,6):"8E1B2C"}) # hair, bandana
cells("TriplePirate_body.png",A,{(0,6):"26304E",(1,6):"26304E",(1,5):"1F7A4A",(5,5):"B8BDC7"}) # coat, sash, earrings
cells("TriplePirate_blade.png",A,{(1,5):"1C1C22",(1,6):"1C1C22"}) # hilts; the guards are gold already
cells("BlindfoldMage.png",A,{(4,7):"C7D6E8",(5,7):"A9BDD6",(4,6):"E6E8F0",(5,6):"E6E8F0",(7,7):"D9A93A"})
# fighter: 32 px columns under the painted eyes
def cols(name,edits,tip=None):
    a=np.asarray(Image.open(os.path.join(D,"src_79602501288371.png")).convert("RGBA")).astype(float).copy(); o=a.copy()
    for c,t in edits.items():
        s=np.s_[512:1024,c*32:c*32+32]; a[s][...,:3]=ramp(o[s][...,:3],t)
    if tip: # the bright end of the hair swatch is the tips
        k=np.clip((np.arange(512)/511-.55)/.45,0,1)[:,None,None]; s=np.s_[512:1024,64:96]; a[s][...,:3]=a[s][...,:3]*(1-k*.75)+rgb(tip)*k*.75
    Image.fromarray(a.round().astype("uint8"),"RGBA").save(os.path.join(D,name))
cols("OrangeFighter_main.png",{2:"D6DCE6",3:"1F3C88",4:"F07C1E",6:"9AA6B8",7:"1F3C88"},"A9DDF5") # hair, gi, trim, brows, chest emblem hidden in the gi
cols("OrangeFighter_boot.png",{4:"1C1C22",5:"F2F2F2"})
cells("TriplePirate_eyes.png",A,{(0,6):"8FA0B8",(1,6):"4A5468"},[((1,5),(1,7))]) # iris, brows; the scar becomes skin
