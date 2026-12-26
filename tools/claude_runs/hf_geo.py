import sys; from hf_pull import *
for h in sys.argv[1:]:
    z=np.load(G+h+"_Hair.npz"); q=z["f"].astype(float); inf=json.load(open(G+h+"_Hair.json")); im=np.array(Image.open(G+inf["tex"].split("/")[-1]+".png"))
    p=q[...,:3]; lo,hi=p.min((0,1)),p.max((0,1)); p=(p-(lo+hi)/2)*(z["size"]/(hi-lo))+z["C"]
    # แยกชิ้น (island) ด้วยตำแหน่งจุด
    key=np.round(p.reshape(-1,3),4); _,ix=np.unique(key,axis=0,return_inverse=True); ix=ix.reshape(-1,3); par=list(range(ix.max()+1))
    def fd(a):
        while par[a]!=a: par[a]=par[par[a]]; a=par[a]
        return a
    for a,b,c in ix: par[fd(a)]=fd(b); par[fd(b)]=fd(c)
    lab=np.array([fd(a) for a in ix[:,0]]); u,cn=np.unique(lab,return_counts=True); print("==",h,len(q),"tris",len(u),"islands")
    for l in u[np.argsort(-cn)][:14]:
        s=lab==l; v=p[s].reshape(-1,3); uv=q[s][...,3:5].reshape(-1,2); r=np.linalg.norm(v,axis=1); c=im[np.clip((uv[:,1]*1024).astype(int),0,1023),np.clip((uv[:,0]*1024).astype(int),0,1023)]
        print(f"tri {s.sum():5} x{v[:,0].min():.2f}..{v[:,0].max():.2f} y{v[:,1].min():.2f}..{v[:,1].max():.2f} z{v[:,2].min():.2f}..{v[:,2].max():.2f} r{r.min():.3f}..{r.max():.3f} uv {uv.min(0).round(2)}{uv.max(0).round(2)} col {c.min(0)}{c.max(0)} mean{c.mean(0).round()}")
