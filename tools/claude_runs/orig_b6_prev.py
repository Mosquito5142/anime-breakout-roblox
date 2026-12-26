"""orig_b6_prev.py - offline preview (front, 3/4, side, back) of the new looks -> tex/_n1.jpg, _n2.jpg; heroes side by side in parallel"""
import sys; from multiprocessing import Pool; from orig_b6_lib import *; from orig_b6_view import load
OUT=json.load(open(D+"parts.json")); TEX=json.load(open(D+"tex_use.json"))
def rows(h):
    T,C=[],[]; rd=lambda n:cv2.imread(D+n+".png").astype(float); tex=lambda a,uv:a[np.clip((uv[:,1]*1024).astype(int),0,1023),np.clip((uv[:,0]*1024).astype(int),0,1023)]
    if h in TEX:
        for n,q in load(h,("Blade","Sleeve","Foot","Trim")):
            if h+"_"+n in OUT: q=np.load(D+"new_"+h+"_"+n+".npz")["f"]
            u=TEX[h].get(n,h); T.append(q[...,:3]); C.append(tex(rd(u or "src_"+h),q[...,3:].mean(1)))
    elif h=="ShadowSummoner":
        T.append(orient(ball()/.985*.9925,V([0,0,0.]))); C.append(np.tile(rgb("FBE3D2")[::-1],(len(T[0]),1)))
        z=np.load(D+h+"_Hair.npz"); q=z["f"][...,:3].astype(float); q=q*2.8545928/np.ptp(q[...,0]); q-=(q.min((0,1))+q.max((0,1)))/2; q=q*V([-1,1,-1.])+z["C"]; T.append(q); C.append(np.tile(rgb("1D2132")[::-1],(len(q),1)))
    n=h+"_Trim" if h!="P_Wolf" else h
    if n in OUT: q=np.load(D+n+".npz")["f"]; T.append(q[...,:3]*(.8 if h=="P_Wolf" else 1)); C.append(tex(rd("P_WolfDark" if h=="P_Wolf" else h),q[...,3:].mean(1)))
    T,C=np.concatenate(T),np.concatenate(C); return np.hstack([paint(T,C,y) for y in (0,40,90,180)])
if __name__=="__main__":
    H=sys.argv[1:] or "ShadowSovereign ShadowSummoner PolearmFighter WindProdigy SnowMaiden GoldenDancer P_Wolf".split()
    with Pool(7) as p: r=p.map(rows,H)
    cv2.imwrite(D+"_n1.jpg",np.vstack(r[:4])); len(r)>4 and cv2.imwrite(D+"_n2.jpg",np.vstack(r[4:]))
