"""orig_b6_pieces.py - offline: the welded pieces of every body/hair colour of the four atlas heroes, and views of the untouched heroes"""
import numpy as np,cv2,sys; from orig_b6_lib import *; from orig_b6_view import load
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
H=("ShadowSovereign","PolearmFighter","WindProdigy","SnowMaiden","GoldenDancer")
def comps(q):
    _,i=np.unique(np.round(q.reshape(-1,3),4),axis=0,return_inverse=True); i=i.reshape(-1,3); k=i.max()+1; e=np.r_[i[:,:2],i[:,1:]]; return connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(k,k)),False)[1][i[:,0]]
if __name__=="__main__":
    for h in H:
        for n,q in load(h,()):
            if n not in ("Body","Hair"): continue
            c=(q[...,3].mean(1)*32).astype(int)
            for k in np.unique(c):
                t=q[c==k][...,:3]; l=comps(t); b=[]
                for a in np.unique(l): p=t[l==a].reshape(-1,3); b.append((len(p)//3,p.min(0).round(2).tolist(),p.max(0).round(2).tolist()))
                print(h,n,"col",k,"pieces",len(b),sorted(b,key=lambda x:-x[0])[:14])
    R=[]
    for h in H:
        a=cv2.imread(D+f"src_{h}.png"); T=[];C=[]
        for n,q in load(h,("Blade","Sleeve","Foot")): uv=q[...,3:].mean(1); T.append(q[...,:3]); C.append(a[(uv[:,1]*1023).astype(int),(uv[:,0]*1023).astype(int)].astype(float))
        T,C=np.concatenate(T),np.concatenate(C); R.append(np.hstack([paint(T,C,y) for y in (0,40,90,180)]))
    cv2.imwrite(D+"_o1.jpg",np.vstack(R[:2])); cv2.imwrite(D+"_o2.jpg",np.vstack(R[2:]))
