"""orig_b6_look.py - offline views (front, 3/4, side, back, below) of the pulled meshes, one row per mesh"""
import cv2,numpy as np,glob,os
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'originality_batch6','tex','')
def view(t,yaw,pitch,S=380):
    a,b=np.radians(yaw),np.radians(pitch); x,y,z=t[...,0],t[...,1],t[...,2]; X=x*np.cos(a)+z*np.sin(a); Z=-x*np.sin(a)+z*np.cos(a); Y=y*np.cos(b)-Z*np.sin(b); Z=y*np.sin(b)+Z*np.cos(b)
    n=np.cross(np.stack([X[:,1]-X[:,0],Y[:,1]-Y[:,0],Z[:,1]-Z[:,0]],-1),np.stack([X[:,2]-X[:,0],Y[:,2]-Y[:,0],Z[:,2]-Z[:,0]],-1)); l=np.linalg.norm(n,axis=1)+1e-9
    k=S/(np.ptp(t.reshape(-1,3),axis=0).max()*1.25); im=np.full((S,S,3),190,np.uint8)
    for i in np.argsort(Z.mean(1)):
        if n[i,2]<=0: continue
        c=int(60+180*n[i,2]/l[i]); cv2.fillConvexPoly(im,(np.stack([X[i]*k+S/2,S/2-Y[i]*k],-1)*16).astype(np.int32),(c,c,c),cv2.LINE_8,4)
    return im
if __name__=="__main__":
    R=[]
    for p in sorted(glob.glob(D+"*_*.npz")):
        t=np.load(p)["f"][...,:3].astype(float); t=t-(t.min((0,1))+t.max((0,1)))/2; R.append(np.hstack([view(t,y,q) for y,q in ((0,0),(40,0),(90,0),(180,0),(0,-60),(0,60))])); print(len(R),os.path.basename(p),len(t))
    cv2.imwrite(D+"_look.jpg",np.vstack(R))
