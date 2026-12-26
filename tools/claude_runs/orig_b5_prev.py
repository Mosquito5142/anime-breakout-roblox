"""orig_b5_prev.py <Hero> - offline preview (front, 3/4, side, back) of one hero with the new parts -> tex/_p_<Hero>.png; run one process per hero"""
import sys; from orig_b5_lib import *; from orig_b5_view import load
OUT=json.load(open(D+"parts.json")); TEX=json.load(open(D+"tex_use.json"))
def native(n,s): # a kit mesh in hero space, same place as in the game
    z=np.load(D+"src_"+n+".npz"); t=z["f"][...,:3].astype(float)*s; t-=(t.min((0,1))+t.max((0,1)))/2; return t*V([-1,1,-1.])+z["C"]
def rows(h):
    T,C=[],[]; rd=lambda n:cv2.imread(D+n+".png").astype(float); tex=lambda a,uv:a[np.clip((uv[:,1]*1024).astype(int),0,1023),np.clip((uv[:,0]*1024).astype(int),0,1023)]
    if h in TEX:
        for n,q in load(h,("Blade","Sleeve","Foot","Trim","Hat")): T.append(q[...,:3]); C.append(tex(rd(TEX[h].get(n,h)),q[...,3:].mean(1)))
    else:
        T.append(orient(ball()/.985*.9925,V([0,0,0.]))); C.append(np.tile(rgb("FFD9B8")[::-1],(len(T[0]),1)))
        if h=="GreenHeir": s=2.4687626; s/=np.ptp(np.load(D+"src_"+h+"_Hair.npz")["f"][...,:3].reshape(-1,3),axis=0)[0]; q=native(h+"_Hair",s); T.append(q); C.append(np.tile(rgb({"GreenHeir":"1F5A3C","BlastHothead":"D9602B"}[h])[::-1],(len(q),1)))
    for n in OUT:
        if n.startswith(h+"_") and not n.endswith(("Foot","Gauntlet")): q=np.load(D+n+".npz")["f"]; T.append(q[...,:3]); C.append(tex(rd(h),q[...,3:].mean(1)))
    T,C=np.concatenate(T),np.concatenate(C); return np.hstack([paint(T,C,y) for y in (0,40,90,180)])

h=sys.argv[1]
if h=="small":
    im=[]
    for n,k in (("GreenHeir_Foot","GreenHeir"),("BlastHothead_Gauntlet","BlastHothead")):
        q=np.load(D+n+".npz")["f"]; a=cv2.imread(D+k+".png").astype(float); uv=q[...,3:].mean(1); c=a[(uv[:,1]*1024).astype(int),(uv[:,0]*1024).astype(int)]; im.append(np.hstack([paint((q[...,:3])*2.4,c,y,360) for y in (0,40,90,180)]))
    cv2.imwrite(D+"_small.jpg",np.vstack(im))
else: cv2.imwrite(D+"_p_"+h+".png",rows(h))
