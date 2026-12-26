"""orig_b6_view.py <Hero> <atlas.png> <out.jpg> [ids] - offline painter render of a hero (front, 3/4, side, back); 'ids' prints the palette use per part"""
import sys,os,glob,numpy as np,cv2
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'originality_batch6','tex','')
def load(h,skip=("Blade","Sleeve","Foot")):
    r=[]
    for p in sorted(glob.glob(D+h+"_*.npz")):
        n=os.path.basename(p)[len(h)+1:-4]
        if n in skip: continue
        z=np.load(p); f=z["f"].astype(float); v=f[...,:3]
        v=v-(v.min((0,1))+v.max((0,1)))/2+z["C"]; r.append((n,np.concatenate([v,f[...,3:]],-1)))
    return r
def render(P,img,yaw,S=420):
    T=np.concatenate([q for _,q in P]); a=np.radians(yaw); c,s=np.cos(a),np.sin(a)
    x,y,z=T[...,0],T[...,1],T[...,2]; X=-(x*c+z*s); Z=(-x*s+z*c)   # camera on -Z
    n=np.cross(np.stack([X[:,1]-X[:,0],y[:,1]-y[:,0],Z[:,1]-Z[:,0]],-1),np.stack([X[:,2]-X[:,0],y[:,2]-y[:,0],Z[:,2]-Z[:,0]],-1))
    l=np.linalg.norm(n,axis=1)+1e-9; sh=.72+.28*np.abs(n[:,2]/l)
    uv=T[...,3:].mean(1); H=img.shape[0]; c0=img[np.clip((uv[:,1]*H).astype(int),0,H-1),np.clip((uv[:,0]*H).astype(int),0,H-1)]
    vis=c0[:,3]>90; col=c0[:,:3]*sh[:,None]
    o=np.full((S,S,3),190,np.uint8); k=S/3.6; pts=np.stack([X*k+S/2,S*.56-y*k],-1); pts=(pts*16).astype(np.int32)
    for i in np.argsort(-Z.mean(1)):
        if vis[i]: cv2.fillConvexPoly(o,pts[i],col[i].tolist(),cv2.LINE_8,4)
    return o
if __name__=="__main__":
    h,at,out=sys.argv[1:4]; P=load(h); img=cv2.imread(at,cv2.IMREAD_UNCHANGED)
    cv2.imwrite(out,np.hstack([render(P,img,y) for y in (0,40,90,180)]))
    if len(sys.argv)>4:
        print("==",h)
        for n,q in load(h,()):
            if n=="EyesOpen": continue
            ar=np.linalg.norm(np.cross(q[:,1,:3]-q[:,0,:3],q[:,2,:3]-q[:,0,:3]),axis=1)/2; c=(q[...,3].mean(1)*32).astype(int)
            for k in np.unique(c):
                s=c==k; vv=q[s][...,:3].reshape(-1,3); b=img[700,k*32+16][:3][::-1]
                print(f"{n:7} col{k:2} #{b[0]:02X}{b[1]:02X}{b[2]:02X} area {ar[s].sum():6.2f} tri {s.sum():5} x {vv[:,0].min():.2f}..{vv[:,0].max():.2f} y {vv[:,1].min():.2f}..{vv[:,1].max():.2f} z {vv[:,2].min():.2f}..{vv[:,2].max():.2f}")
