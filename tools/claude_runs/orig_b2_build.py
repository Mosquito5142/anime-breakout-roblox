"""orig_b2_build.py - builds batch 2: recoloured palettes (tex/<Hero>.png) and the small add-on meshes (tex/<Kit part>.glb + .npz).
The heroes' own meshes are never touched; every colour is one 32 px column of the lower half of the atlas."""
import os,sys,json,struct,numpy as np,cv2
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from orig_b2_view import load,render,D
V=np.array
def rgb(h): return V([int(h[i:i+2],16) for i in (0,2,4)],float)
T_=np.arange(512)/511
def column(h):
    c=rgb(h); k=np.interp(T_,[0,.35,.55],[.62,.93,1])[:,None]; w=(np.interp(T_,[.55,1],[0,.22]))[:,None]
    return c*k+(255-c)*w*(.55 if c.mean()<70 else 1)
def atlas(name,src,cols):
    a=cv2.imread(D+f"src_{src}.png",cv2.IMREAD_UNCHANGED)
    for c,h in cols.items(): a[512:,c*32:c*32+32,:3]=np.round(column(h))[:,None,::-1]; a[512:,c*32:c*32+32,3]=255
    cv2.imwrite(D+name+".png",a)
# ---- geometry: triangle soups (n,3,3) in hero space, body radius 1, front = -Z
def smooth(t):
    n=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); v=np.round(t.reshape(-1,3),4); _,i=np.unique(v,axis=0,return_inverse=True); i=i.ravel()
    s=np.zeros((i.max()+1,3)); np.add.at(s,i,np.repeat(n,3,0)); s=s[i]; return (s/(np.linalg.norm(s,axis=1,keepdims=True)+1e-12)).reshape(-1,3,3)
def pick(h,part,cols,keep=None):
    q=dict(load(h,()))[part]; q=q[np.isin((q[...,3].mean(1)*32).astype(int),cols)][...,:3]; n=smooth(q)
    if keep is not None: m=keep(q.mean(1),n.mean(1)); q,n=q[m],n[m]
    return q,n
def lift(qn,d): return qn[0]+qn[1]*d
def clip(t,f,lo,hi):
    """part of the triangles where lo <= f(vertices) <= hi"""
    for sgn,lim in ((1,lo),(-1,-hi)):
        out=[]; s=f(t)*sgn-lim
        for p,d in zip(t,s):
            if (d>=0).all(): out.append(p); continue
            if (d<0).all(): continue
            poly=[]
            for i in range(3):
                j=(i+1)%3
                if d[i]>=0: poly.append(p[i])
                if (d[i]>=0)!=(d[j]>=0): poly.append(p[i]+(p[j]-p[i])*d[i]/(d[i]-d[j]))
            out+=[[poly[0],poly[i],poly[i+1]] for i in range(1,len(poly)-1)]
        t=np.array(out).reshape(-1,3,3)
        if not len(t): break
    return t
def fan(poly,n=6):
    """star-shaped 2D polygon -> subdivided triangles round its centre"""
    p=V(poly,float); m=[]
    for i in range(len(p)):
        a,b=p[i],p[(i+1)%len(p)]
        for k in range(n):
            u,v=k/n,(k+1)/n
            if k==0: m.append([a*0,a*v,b*v])
            else: m+= [[a*u,a*v,b*v],[a*u,b*v,b*u]]
    return V(m)
def solid(poly,lay,depth):
    """polygon with thickness; lay(xy, up) puts it on the hero"""
    p=V(poly,float); area=np.sum(p[:,0]*np.roll(p[:,1],-1)-np.roll(p[:,0],-1)*p[:,1])
    if area<0: p=p[::-1]
    f=fan(p); top=lay(f.reshape(-1,2),depth).reshape(-1,3,3); w=[]
    for i in range(len(p)):
        a,b=p[i],p[(i+1)%len(p)]
        for k in range(4):
            u,v=a+(b-a)*k/4,a+(b-a)*(k+1)/4; q=lay(V([u,v,v,u]),V([0,0,depth,depth])); w+=[q[[0,1,2]],q[[0,2,3]]]
    return orient(np.concatenate([top,V(w)]),lay(V([[0.,0]]),depth*.4)[0]) # faces point away from a point inside
def orient(t,c):
    n=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); m=((t.mean(1)-c)*n).sum(1)<0; t=t.copy(); t[m]=t[m][:,::-1]; return t
def frame(d,roll=0):
    d=V(d,float); d/=np.linalg.norm(d); r=np.cross(d,[0,1,0]); r/=np.linalg.norm(r); u=np.cross(r,d); c,s=np.cos(np.radians(roll)),np.sin(np.radians(roll)); return d,r*c+u*s,u*c-r*s
def on_ball(d,R,roll=0):
    d,r,u=frame(d,roll)
    def lay(p,h):
        q=d+p[:,:1]*r+p[:,1:]*u; q/=np.linalg.norm(q,axis=1,keepdims=True); return q*(R+np.reshape(h,(-1,1)) if np.ndim(h) else R+h)
    return lay
def on_plane(c,d,roll=0):
    d,r,u=frame(d,roll); c=V(c,float)
    return lambda p,h: c+p[:,:1]*r+p[:,1:]*u+(np.reshape(h,(-1,1)) if np.ndim(h) else h)*d
def tube(path,w,k=8,closed=True):
    path=V(path,float); n=len(path); nx=np.roll(path,-1,0)-np.roll(path,1,0)
    if not closed: nx[0]=path[1]-path[0]; nx[-1]=path[-1]-path[-2]
    nx/=np.linalg.norm(nx,axis=1,keepdims=True); a=np.cross(nx,[.31,.17,.93]); a/=np.linalg.norm(a,axis=1,keepdims=True); b=np.cross(nx,a)
    th=np.arange(k)/k*2*np.pi; ring=path[:,None]+w*(np.cos(th)[None,:,None]*a[:,None]+np.sin(th)[None,:,None]*b[:,None]); t=[]
    for i in range(n if closed else n-1):
        j=(i+1)%n
        for m in range(k):
            l=(m+1)%k; q=[ring[i,m],ring[j,m],ring[j,l],ring[i,l]]
            for tr in ([q[0],q[1],q[2]],[q[0],q[2],q[3]]): t.append(orient(V([tr]),path[i])[0])
    return V(t)
def band(R,w,d,axis,n=72,t0=0,t1=360):
    """strip round the ball: great-circle-ish band, half width w, thickness d, plane normal = axis, offset along it = axis length kept outside"""
    ax,off=axis; ax=V(ax,float); ax/=np.linalg.norm(ax); f=-V([0,0,1.]); f-=ax*(f@ax); f/=np.linalg.norm(f); s=np.cross(ax,f); t=[]
    def P(a,h,r): q=ax*(off+h)+np.sqrt(max(r*r-(off+h)**2,0))*(np.cos(a)*f+np.sin(a)*s); return q
    A=np.radians(np.linspace(t0,t1,n+1))
    for a,b in zip(A,A[1:]):
        for (h0,r0),(h1,r1) in (((-w,R),(-w,R+d)),((-w,R+d),(0,R+d)),((0,R+d),(w,R+d)),((w,R+d),(w,R))):
            q=V([P(a,h0,r0),P(b,h0,r0),P(b,h1,r1),P(a,h1,r1)]); m=V([[q[0],q[1],q[2]],[q[0],q[2],q[3]]]); t.append(orient(m,P((a+b)/2,0,R+d*.3)))
    return np.concatenate(t)
def spike(at,up,r,h,k=6):
    up=V(up,float); up/=np.linalg.norm(up); a=np.cross(up,[.3,.2,.9]); a/=np.linalg.norm(a); b=np.cross(up,a); at=V(at,float); th=np.arange(k)/k*2*np.pi; ring=at+r*(np.cos(th)[:,None]*a+np.sin(th)[:,None]*b)
    return orient(V([[ring[i],ring[(i+1)%k],at+up*h] for i in range(k)]),at)
def star(n,R,r,rot=90): return [((R if i%2==0 else r)*np.cos(np.radians(rot+i*180/n)),(R if i%2==0 else r)*np.sin(np.radians(rot+i*180/n))) for i in range(2*n)]
def disc(r,n=28): return [(r*np.cos(a),r*np.sin(a)) for a in np.arange(n)/n*2*np.pi]
def cross(s,w): return [(-w,s),(w,s),(w,w),(s,w),(s,-w),(w,-w),(w,-s),(-w,-s),(-w,-w),(-s,-w),(-s,w),(-w,w)][::-1]
CROWN=[(-.30,-.13),(.30,-.13),(.34,.17),(.19,.04),(.135,.25),(.06,.07),(0,.34),(-.06,.07),(-.135,.25),(-.19,.04),(-.34,.17)]
OUT={}
def part(name,hero,items,skinny=False,C=None):
    """items = [(triangles, column)]"""
    P=[];U=[];N=[]
    for t,c in items:
        n=smooth(t); fl=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); fl/=np.linalg.norm(fl,axis=1,keepdims=True)+1e-12; fl=np.repeat(fl[:,None],3,1); n=np.where((n*fl).sum(-1,keepdims=True)>.6,n,fl)
        P.append(t);N.append(n);U.append(np.stack([np.full(n.shape[:2],(c+.5)/32),.78+.15*n[...,1]],-1))
    P,N,U=map(np.concatenate,(P,N,U)); ar=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1); k=ar>1e-9; P,N,U=P[k],N[k],U[k]
    lo,hi=P.min((0,1)),P.max((0,1)); mid=(lo+hi)/2 if C is None else C
    np.savez_compressed(D+name+".npz",f=np.concatenate([P,U],-1),C=(lo+hi)/2)
    glb(D+name+".glb",name,(P-(lo+hi)/2).reshape(-1,3),N.reshape(-1,3),U.reshape(-1,2)); OUT[name]=dict(hero=hero,size=(hi-lo).tolist(),C=mid.tolist(),tris=len(P))
def glb(path,name,P,N,U):
    P,N=P*[-1,1,-1],N*[-1,1,-1] # the importer turns it half round again
    key=np.round(np.c_[P,N,U],5); u,i=np.unique(key,axis=0,return_inverse=True); i=i.ravel().astype('<u4'); u=u.astype('<f4'); bufs=[u[:,:3].tobytes(),u[:,3:6].tobytes(),u[:,6:].tobytes(),i.tobytes()]; views=[];o=0
    for b,t in zip(bufs,(34962,34962,34962,34963)): views.append(dict(buffer=0,byteOffset=o,byteLength=len(b),target=t)); o+=len(b)
    j=dict(asset=dict(version="2.0"),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name=name)],meshes=[dict(name=name,primitives=[dict(attributes=dict(POSITION=0,NORMAL=1,TEXCOORD_0=2),indices=3,material=0)])],materials=[dict(pbrMetallicRoughness=dict(baseColorFactor=[1,1,1,1],metallicFactor=0,roughnessFactor=.9))],buffers=[dict(byteLength=o)],bufferViews=views,
      accessors=[dict(bufferView=0,componentType=5126,count=len(u),type="VEC3",min=u[:,:3].min(0).tolist(),max=u[:,:3].max(0).tolist()),dict(bufferView=1,componentType=5126,count=len(u),type="VEC3"),dict(bufferView=2,componentType=5126,count=len(u),type="VEC2"),dict(bufferView=3,componentType=5125,count=len(i),type="SCALAR")])
    js=json.dumps(j).encode(); js+=b" "*(-len(js)%4); bb=b"".join(bufs); bb+=b"\0"*(-len(bb)%4)
    open(path,"wb").write(struct.pack("<III",0x46546C67,2,28+len(js)+len(bb))+struct.pack("<II",len(js),0x4E4F534A)+js+struct.pack("<II",len(bb),0x004E4942)+bb)
rad2=lambda c:c*V([1,0,1.])
outward=lambda c,n:(rad2(c)*n).sum(1)>.15*np.linalg.norm(rad2(c),axis=1)
inward=lambda c,n:(rad2(c)*n).sum(1)<-.15*np.linalg.norm(rad2(c),axis=1)
ang=lambda t:np.degrees(np.arctan2(t[...,0],-t[...,2])) # 0 = front, + = his right

def piece(h,part,cols,ntri): # one welded piece of a part, known by its triangle count
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    q,n=pick(h,part,cols); _,i=np.unique(np.round(q.reshape(-1,3),4),axis=0,return_inverse=True); i=i.reshape(-1,3); k=i.max()+1; e=np.r_[i[:,:2],i[:,1:]]
    l=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(k,k)),False)[1][i[:,0]]; j=[a for a in np.unique(l) if (l==a).sum()==ntri]; assert len(j)==1; return q[l==j[0]],n[l==j[0]]
# 1 ---- RoyalPrince
atlas("RoyalPrince","RoyalPrince",{2:"C9CED8",3:"B87333",4:"1C1C22",5:"8E1B2C"})
# 2 ---- CheckeredBlade
atlas("CheckeredBlade","CheckeredBlade",{2:"3A2226",5:"1F6F78",6:"1F6F78",9:"E8BB98",4:"BB9846",10:"3A2226",11:"3A2226",20:"E8E1CF",21:"C4252E",22:"D5DBE3",23:"14505A"})
a=cv2.imread(D+"CheckeredBlade.png",cv2.IMREAD_UNCHANGED); s=cv2.imread(D+"src_CheckeredBlade.png",cv2.IMREAD_UNCHANGED); a[512:,6*32:7*32]=s[512:,6*32:7*32]
for c,h in {12:"2F6FD0",13:"D3DAE3"}.items(): a[512:,c*32:c*32+32,:3]=np.round(column(h))[:,None,::-1]
cv2.imwrite(D+"CheckeredBlade_steel.png",a) # sword, sheath and sandals: the wrap stays black, the blade is silver with a blue edge
def stripes():
    q,n=pick("CheckeredBlade","Body",[5,6],lambda c,n:outward(c,n)&(c[:,1]<.0)&(np.linalg.norm(c,axis=1)>1.03)); q=q+n*.016
    th=ang(q); th=np.where(th-th[:,:1]>180,th-360,np.where(th-th[:,:1]<-180,th+360,th)); s=th/360*18+q[...,1]*2.2; base=np.floor(s.min(1)); out=[]
    for k in range(4):
        # carry the stripe coordinate through the clip as a fourth number
        lo=base+k; r=[]
        for p,d,l in zip(q,s,lo):
            if d.max()<l or d.min()>l+.42: continue
            w=np.c_[p,d][None]; w=clip4(w,l,l+.42)
            if len(w): r.append(w[...,:3])
        if r: out.append(np.concatenate(r))
    return np.concatenate(out)
def clip4(t,lo,hi):
    for sgn,lim in ((1,lo),(-1,-hi)):
        out=[]
        for p in t:
            d=p[:,3]*sgn-lim
            if (d<0).all(): continue
            poly=[]
            for i in range(3):
                j=(i+1)%3
                if d[i]>=0: poly.append(p[i])
                if (d[i]>=0)!=(d[j]>=0): poly.append(p[i]+(p[j]-p[i])*d[i]/(d[i]-d[j]))
            out+=[[poly[0],poly[i],poly[i+1]] for i in range(1,len(poly)-1)]
        t=np.array(out).reshape(-1,3,4)
    return t
hoops=[(tube([(x+0*a,-.32+.115*np.cos(a),-.07+.115*np.sin(a)) for a in np.arange(24)/24*2*np.pi],.024),22) for x in (1.13,-1.13)]
part("CheckeredBlade_Trim","CheckeredBlade",[(stripes(),20),(band(1.012,.085,.035,((0,1,0),.63),t0=-100,t1=100),21)])
part("CheckeredBlade_Hat","CheckeredBlade",hoops)
# 3 ---- CrimsonCaptain
atlas("CrimsonCaptain","CrimsonCaptain",{3:"D6D3CC",4:"1F2A4A",5:"E2AE87",20:"A3202B",21:"3A3346",22:"16161A",23:"CAA755"})
cape=lambda c,n:np.linalg.norm(c,axis=1)>1.0
edge=pick("CrimsonCaptain","Body",[4],lambda c,n:outward(c,n)); e=lift(edge,.012); th=np.abs(ang(e)); front=th[e[...,1]<-.3].min()
print("cape opens at",front)
lin=lift(pick("CrimsonCaptain","Body",[4],inward),.012)
shirt=pick("CrimsonCaptain","Body",[3],lambda c,n:(c[:,2]<0)&(np.abs(c[:,0])<.95)&(c[:,1]<-.4)&((c*n).sum(1)>.5)&(np.linalg.norm(c,axis=1)>1.0))
vest=clip(clip(lift(shirt,.02),lambda t:np.abs(t[...,0])+.45*(t[...,1]+1),.36,9),lambda t:t[...,1],-1.2,-.60)
patch=[(.27*np.cos(a)*(1+.10*np.sin(a)),.27*np.sin(a)-.01) for a in np.arange(30)/30*2*np.pi]
eye=V([-.40,.09,-.91]); axis=np.cross(eye/np.linalg.norm(eye),[.93,.36,0.]); 
part("CrimsonCaptain_Trim","CrimsonCaptain",[(lin,20),(clip(e,lambda t:np.abs(ang(t)),0,front+7),20),(clip(e,lambda t:t[...,1],-1.2,-1.05),20),(vest,21),(solid(patch,on_ball(eye,1.045),.05),22),(band(1.012,.035,.028,(axis,0.)),22)]
  +[(solid(disc(.035,12),on_ball((x,y,-.62),1.07),.05),23) for x,y in ((.36,-.80),(-.36,-.80))])
# 4 ---- SpottedSurgeon
atlas("SpottedSurgeon","SpottedSurgeon",{3:"8FA6B8",4:"7C8A3A",5:"7C8A3A",20:"F1F3F6",21:"E3B72A",22:"1C1C23",23:"7C8A3A",24:"D19D74",25:"33333D"})
a=cv2.imread(D+"SpottedSurgeon.png",cv2.IMREAD_UNCHANGED); s=cv2.imread(D+"src_SpottedSurgeon.png",cv2.IMREAD_UNCHANGED)
b=a.copy(); b[512:,3*32:5*32]=s[512:,3*32:5*32]; cv2.imwrite(D+"SpottedSurgeon_gear.png",b) # sword, sheath: white cord stays; sleeve: black band stays
b=a.copy(); b[512:,4*32:5*32]=b[512:,3*32:4*32]; cv2.imwrite(D+"SpottedSurgeon_cap.png",b) # the spots melt into the cap
capq=pick("SpottedSurgeon","Hair",[3],lambda c,n:(c[:,1]>.66)&((c*n).sum(1)>.3))
part("SpottedSurgeon_Hat","SpottedSurgeon",[(clip(lift(capq,.045),lambda t:t[...,1],lo,hi),20) for lo,hi in ((.80,.92),(1.06,1.16))]+[(solid(disc(.13,20),on_plane((0,1.31,0),(0,1,.001)),.1),20),(solid(cross(.15,.052),on_plane((0,.53,-1.12),(0,.06,-1)),.125),20)])
collar=piece("SpottedSurgeon","Body",[5],176)
chest=V([0,-.84,-.62])
part("SpottedSurgeon_Trim","SpottedSurgeon",[(lift(collar,.02),21),(solid(disc(.29),on_ball(chest,1.03),.052),23),(solid(cross(.17,.06),on_ball(chest,1.05),.055),20)])
# 5 ---- StarDelinquent
atlas("StarDelinquent","StarDelinquent",{3:"7A1F2B",4:"3A3D45",6:"4A3226",20:"D9DFE7",21:"4A1119",22:"9AA4B2"})
badge=on_plane((0,.71,-1.06),(0,.12,-1))
part("StarDelinquent_Hat","StarDelinquent",[(solid(disc(.255,32),badge,.13),3),(solid(disc(.225,32),badge,.168),22),(solid(disc(.195,32),badge,.176),21),(solid(star(4,.12,.045,45),badge,.186),22),(solid(star(4,.21,.05),badge,.20),20)])
# 6 ---- GoldenNightLord
atlas("GoldenNightLord","GoldenNightLord",{2:"E3E6EE",3:"6E2230",4:"232027",5:"E0B23C",6:"E0B23C",20:"E8BE4A",21:"B98A22"})
hb=pick("GoldenNightLord","Hair",[6],lambda c,n:(c[:,1]>.35))[0].reshape(-1,3); th=[]
for a0 in range(-75,76,15):
    if abs(a0)<16: continue
    m=np.abs(ang(hb)-a0)<4; p=hb[m]; p=p[np.argsort(-p[:,1])[:4]].mean(0); d=p/np.linalg.norm(p); th.append((spike(p-V([0,.03,0]),d*.5+V([0,1,0]),.05,.17),20))
crown=on_plane((0,.70,-.92),(0,.35,-1))
part("GoldenNightLord_Hat","GoldenNightLord",th+[(solid(CROWN,crown,.13),20),(solid([(0,.09),(.05,0),(0,-.09),(-.05,0)],crown,.145),21)])
coat=piece("GoldenNightLord","Body",[4],2332); k=np.cross(coat[0][:,1]-coat[0][:,0],coat[0][:,2]-coat[0][:,0]); k/=np.linalg.norm(k,axis=1,keepdims=True)+1e-12; o=rad2(coat[0].mean(1)); k=(k*o).sum(1)>.7*np.linalg.norm(o,axis=1); coat=(coat[0][k],coat[1][k]); g=lift(coat,.012); g=g[np.linalg.norm(g,axis=2).max(1)>1.13]; f0=np.abs(ang(g))[g[...,1]<-.3].min(); print("vest opens at",f0)
hem=clip(g,lambda t:t[...,1],-.86,-.74); hem=hem[np.linalg.norm(hem.mean(1),axis=1)>1.2]
low=on_ball((0,-.93,-.60),1.03); belt=on_ball((0,-1.08,-.30),1.05)
part("GoldenNightLord_Trim","GoldenNightLord",[(clip(g,lambda t:np.abs(ang(t)),0,f0+7),20),(hem,20),(solid(V(CROWN)*.82,low,.14),20),(solid([(0,.22),(.2,0),(0,-.2),(-.2,0)],belt,.14),20)]
  +[(spike(V([x*s,-.63-.27*(1-(x-.05)/.42),-.70+.18*(1-(x-.05)/.42)*.9])*1.0,V([x*s*.9,.9,-.9]),.035,.12),20) for x in (.20,.33,.45) for s in (1,-1)])
# gloves for the surgeon: the shared hand's own geometry, palm and wrist in black, fingers bare (the shared hand stays as it is)
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
for n in ("Hand","Point"):
    z=np.load(D+n+"_Fair.npz"); t=z["f"][...,:3].astype(float); _,i=np.unique(np.round(t.reshape(-1,3),4),axis=0,return_inverse=True); i=i.reshape(-1,3); k=i.max()+1
    e=np.r_[i[:,:2],i[:,1:]]; l=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(k,k)),False)[1][i[:,0]]
    dark=np.zeros(len(t),bool); info=[]
    for j in np.unique(l):
        v=t[l==j].reshape(-1,3); w=np.ptp(v,0); info.append((round(float(v[:,2].mean()),2),w.round(2).tolist())); dark[l==j]=v[:,2].mean()<-.1 or (w>.35).sum()>=3
    print(n,"dark",dark.sum(),"of",len(t),info)
    part(n+"_Glove","SpottedSurgeon",[(t[dark],22),(t[~dark],24)],C=z["C"])
json.dump(OUT,open(D+"parts.json","w"),indent=1)
if __name__=="__main__":
    from concurrent.futures import ThreadPoolExecutor
    def show(h):
        im=cv2.imread(D+h+".png",cv2.IMREAD_UNCHANGED).copy()
        if h=="SpottedSurgeon": im=cv2.imread(D+"SpottedSurgeon.png",cv2.IMREAD_UNCHANGED)
        return np.hstack([render([(n,q) for n,q in load(h)],im,y) for y in (0,40,90,180)])
    cv2.imwrite(D+"_new.jpg",np.vstack(list(ThreadPoolExecutor(6).map(show,["RoyalPrince","CheckeredBlade","CrimsonCaptain","SpottedSurgeon","StarDelinquent","GoldenNightLord"]))))
    for k,v in OUT.items(): print(k,v)
