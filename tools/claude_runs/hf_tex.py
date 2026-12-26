"""hf_tex.py - ทำเท็กซ์เจอร์เฉพาะผม: พื้นที่ใน atlas ที่ผมไม่ได้ใช้ ถมด้วยสีผมเอง mip ย่อแล้วจึงไม่ดูดสีชิ้นอื่นมาเป็นสีเทา"""
import glob,cv2,numpy as np
from hf_pull import *
rep=[]
for f in sorted(glob.glob(G+"*.npz")):
    n=os.path.basename(f)[:-4]; q=np.load(f)["f"].astype(float); inf=json.load(open(G+n+".json")); a=np.array(Image.open(G+inf["tex"].split("/")[-1].split("=")[-1]+".png").convert("RGBA")); W=a.shape[0]
    uv=q[...,3:5]*W; mask=np.zeros((W,W),np.uint8)
    for t in uv: p=np.round(t*16-8).astype(np.int32); cv2.fillConvexPoly(mask,p,1,cv2.LINE_8,4); cv2.polylines(mask,[p],True,1,1,cv2.LINE_8,4)
    ar=np.linalg.norm(np.cross(q[:,1,:3]-q[:,0,:3],q[:,2,:3]-q[:,0,:3]),axis=1); ce=np.clip(uv.mean(1).astype(int),0,W-1); cc=a[ce[:,1],ce[:,0],:3].astype(float); mean=(cc*ar[:,None]).sum(0)/ar.sum()
    o=a.copy(); o[...,3]=255; m1=mask>0; k=np.ones((3,3),np.uint8)
    # atlas เป็นคอลัมน์สี 32 พิกเซล: ถมจากจุดที่ใช้จริงที่ใกล้ที่สุด ไกลกว่า 1/16 ของรูปใช้สีเฉลี่ยของผม
    d,l=cv2.distanceTransformWithLabels((~m1).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); lut=np.zeros((l.max()+1,3)); lut[l[m1]]=a[m1][:,:3]
    near=lut[l]; w=np.clip((d-W/16)/(W/16),0,1)[...,None]; o[...,:3]=np.where(m1[...,None],a[...,:3],np.round(near*(1-w)+mean*w)); Image.fromarray(o).save(G+n+"_tex.png")
    cols=sorted({(int(x)//(W//32)) for x in uv[...,0].ravel()}); full=a[...,:3].reshape(-1,3).mean(0); rep.append((n,W,m1.mean().round(3),cols,mean.round().astype(int).tolist(),full.round().astype(int).tolist(),o[...,:3].reshape(-1,3).mean(0).round().astype(int).tolist()))
print("part size used columns hair-mean old-top-mip new-top-mip"); [print(*r) for r in rep]
