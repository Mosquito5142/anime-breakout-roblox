"""orig_b3_build.py - builds batch 3: recoloured palettes (tex/<Hero>.png) and the small add-on meshes (tex/<Kit part>.glb + .npz).
The heroes' own meshes are never touched; every colour is one 32 px column of the lower half of the atlas."""
import os,sys,json,struct,numpy as np,cv2
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from orig_b3_view import load,render,D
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
    p=V(poly,float); z=np.roll(p,-1,0); z=p[:,0]*z[:,1]-p[:,1]*z[:,0]; o=p.mean(0) if z.min()*z.max()<=0 else p[0]*0; p=p-o; m=[]
    for i in range(len(p)):
        a,b=p[i],p[(i+1)%len(p)]
        for k in range(n):
            u,v=k/n,(k+1)/n
            if k==0: m.append([a*0,a*v,b*v])
            else: m+= [[a*u,a*v,b*v],[a*u,b*v,b*u]]
    return V(m)+o
def solid(poly,lay,depth):
    """polygon with thickness; lay(xy, up) puts it on the hero"""
    p=V(poly,float); area=np.sum(p[:,0]*np.roll(p[:,1],-1)-np.roll(p[:,0],-1)*p[:,1])
    if area<0: p=p[::-1]
    f=fan(p); top=lay(f.reshape(-1,2),depth).reshape(-1,3,3); w=[]
    for i in range(len(p)):
        a,b=p[i],p[(i+1)%len(p)]
        for k in range(4):
            u,v=a+(b-a)*k/4,a+(b-a)*(k+1)/4; q=lay(V([u,v,v,u]),V([0,0,depth,depth])); w+=[q[[0,1,2]],q[[0,2,3]]]
    return orient(np.concatenate([top,V(w)]),lay(p.mean(0)[None],depth*.4)[0]) # faces point away from a point inside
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
OUT={}
def part(name,hero,items,skinny=False,C=None,flip=False):
    """items = [(triangles, column)]"""
    P=[];U=[];N=[]
    for t,c in items:
        n=smooth(t); fl=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); fl/=np.linalg.norm(fl,axis=1,keepdims=True)+1e-12; fl=np.repeat(fl[:,None],3,1); n=np.where((n*fl).sum(-1,keepdims=True)>.6,n,fl)
        P.append(t);N.append(n);U.append(np.stack([np.full(n.shape[:2],(c+.5)/32),.78+.15*n[...,1]],-1))
    P,N,U=map(np.concatenate,(P,N,U)); ar=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1); k=ar>1e-9; P,N,U=P[k],N[k],U[k]
    lo,hi=P.min((0,1)),P.max((0,1)); mid=(lo+hi)/2 if C is None else C
    np.savez_compressed(D+name+".npz",f=np.concatenate([P,U],-1),C=(lo+hi)/2)
    q=V([-1,1,-1.]) if flip else V([1,1,1.])
    glb(D+name+".glb",name,((P-(lo+hi)/2)*q).reshape(-1,3),(N*q).reshape(-1,3),U.reshape(-1,2)); OUT[name]=dict(hero=hero,size=(hi-lo).tolist(),C=mid.tolist(),tris=len(P))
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

def cloth(prof,l0,l1,col,n=60,t=.03,fold=0.,k=9,inner=None,edge=None,hem=None):
    """a sheet hanging round the body: prof = [(y,r)...] top to bottom, l0..l1 degrees (0 = front, + = his right). returns items"""
    Y=np.array([p[0] for p in prof],float); R=np.array([p[1] for p in prof],float); L=np.radians(np.linspace(l0,l1,n+1)); items={}
    def P(i,j,d):
        f=1+fold*np.cos(L[j]*k)*(i/(len(prof)-1)); r=(R[i]-d)*f; return V([r*np.sin(L[j]),Y[i],-r*np.cos(L[j])])
    def put(c,q,away): items.setdefault(c,[]).append(orient(V([[q[0],q[1],q[2]],[q[0],q[2],q[3]]]),away))
    m=len(prof)-1
    for j in range(n):
        for i in range(m):
            a=np.degrees((L[j]+L[j+1])/2); c=col(a) if callable(col) else col
            if edge is not None and (j<2 or j>=n-2): c=edge(a) if callable(edge) else edge
            if hem is not None and i==m-1: c=hem(a) if callable(hem) else hem
            q=[P(i,j,0),P(i,j+1,0),P(i+1,j+1,0),P(i+1,j,0)]; mid=np.mean(q,0); o=rad2(mid)/np.linalg.norm(rad2(mid))
            put(c,q,mid-o); w=[P(i,j,t),P(i,j+1,t),P(i+1,j+1,t),P(i+1,j,t)]; put(c if inner is None else (inner(a) if callable(inner) else inner),w,np.mean(w,0)+o)
        for i in (0,m): q=[P(i,j,0),P(i,j+1,0),P(i,j+1,t),P(i,j,t)]; put(c,q,np.mean(q,0)+V([0,-1 if i==0 else 1,0]))
    if l1-l0<359:
        for j,s in ((0,1),(n,-1)):
            for i in range(m):
                q=[P(i,j,0),P(i+1,j,0),P(i+1,j,t),P(i,j,t)]; e=P(i,j+s,0)-P(i,j,0); put(c if edge is None else (edge(np.degrees(L[j])) if callable(edge) else edge),q,np.mean(q,0)+e)
    return [(np.concatenate(v),c) for c,v in items.items()]
def shell(k,col,top=-5.,gap=.014,n=144):
    """a fitted suit over an old Union body: radius from the measured map tex/_radius.txt"""
    from scipy.ndimage import maximum_filter,gaussian_filter
    r=[l for l in open(D+"_radius.txt").read().strip().split("--")[k].strip().split("\n") if ":" in l]; la=V([int(l.split(":")[0]) for l in r],float); m=V([[float(x) for x in l.split(":")[1].split()] for l in r]).copy()
    m=np.where((la>-15)[:,None]&(np.abs(np.abs((np.arange(72)*5+180)%360-180)-90)<=20)[None],np.minimum(m,np.median(m,1,keepdims=True)+.01),m) # the ears are not the suit
    M=np.pad(m,((3,3),(0,0)),mode="edge"); M=maximum_filter(M,3,mode=("nearest","wrap")); M=np.maximum(gaussian_filter(M,1,mode=("nearest","wrap")),maximum_filter(np.pad(m,((3,3),(0,0)),mode="edge"),(1,3),mode=("nearest","wrap")))[3:-3]+gap
    def R(lat,lon):
        i=np.clip((12-lat)/3,0,len(la)-1.001); j=(lon%360)/5; a,b=int(i),int(j); u,v=i-a,j-b; g=lambda x,y:M[x,y%72]; return (g(a,b)*(1-v)+g(a,b+1)*v)*(1-u)+(g(a+1,b)*(1-v)+g(a+1,b+1)*v)*u
    A=np.r_[top,np.arange(top-1.5,-88,-3.),-89.9]; items={}
    def P(a,o,d=0): r=R(a,o)-d; a,o=np.radians(a),np.radians(o); return r*V([np.cos(a)*np.sin(o),np.sin(a),-np.cos(a)*np.cos(o)])
    for j in range(n):
        o0,o1=j*360/n,(j+1)*360/n; mo=((o0+o1)/2+180)%360-180
        for a,b in zip(A,A[1:]): q=[P(a,o0),P(a,o1),P(b,o1),P(b,o0)]; items.setdefault(col((a+b)/2,mo),[]).append(orient(V([[q[0],q[1],q[2]],[q[0],q[2],q[3]]]),V([0,0,0.])))
        q=[P(top,o0),P(top,o1),P(top,o1,.12),P(top,o0,.12)]; items.setdefault(col(top-.7,mo),[]).append(orient(V([[q[0],q[1],q[2]],[q[0],q[2],q[3]]]),np.mean(q,0)-V([0,1,0])))
    return [(np.concatenate(v),c) for c,v in items.items()],R,P
def plane(q): # best plane through points: centre, normal
    p=q.reshape(-1,3); c=(p.min(0)+p.max(0))/2; n=np.linalg.svd(p-p.mean(0),full_matrices=False)[2][2]; return c,n
def blank(name,cols):
    a=np.full((1024,1024,4),255,np.uint8); cv2.imwrite(D+"src__blank.png",a); atlas(name,"_blank",cols)
sub=lambda lo,hi:(lambda c,n:np.all((c>V(lo))&(c<V(hi)),axis=1))
P_ALL=dict(SHOW={})
# 1 ---- OrangeReaper: midnight navy robe, white scarf, steel greatblade with an icy edge
atlas("OrangeReaper","OrangeReaper",{2:"F07A1E",3:"1F2A4A",4:"F2F4F8",20:"F2F4F8",21:"C9D5E3",22:"7FD0F5",23:"2E3444",24:"8C98AB",9:"8C98AB"})
atlas("OrangeReaper_steel","OrangeReaper",{5:"7FD0F5",6:"C9D5E3",7:"3A4356"})
st,_=pick("OrangeReaper","Stow",[7]); pc=st.reshape(-1,3); bl=pc[pc[:,1]>-.45]; c0=bl.mean(0); ax=np.linalg.svd(bl[:,:2]-c0[:2],full_matrices=False)[2][0]; ax=ax*np.sign(ax[1]); ay=V([ax[1],-ax[0]])
s_=(pc[:,:2]-c0[:2])@ax; w_=(pc[:,:2]-c0[:2])@ay

def slab(poly,c,e1,e2,z0,t): # both faces of a plate lying in e1/e2, z0 = its middle plane, t = half thickness
    o=[]
    for sg in (1,-1): o.append(solid(poly,lambda p,h,sg=sg: np.c_[c[0]+p[:,:1]*e1[0]+p[:,1:]*e2[0],c[1]+p[:,:1]*e1[1]+p[:,1:]*e2[1],np.full((len(p),1),z0)+sg*np.broadcast_to(np.reshape(h,(-1,1)) if np.ndim(h) else h,(len(p),1))],t))
    return np.concatenate(o)
W=lambda poly,t:slab(poly,c0,ax,ay,1.155,t)
great=[(W([(-1.30,-.29),(1.24,-.40),(1.44,-.24),(1.44,.31),(-1.30,.30)],.098),21),(W([(-1.18,-.31),(1.235,-.425),(1.47,-.245),(1.47,-.10),(1.30,-.20),(-1.18,-.17)],.112),22),
  (W([(-1.05,.06),(1.05,.04),(1.15,.09),(1.05,.14),(-1.05,.16)],.108),23),(W([(-1.42,-.36),(-1.24,-.42),(-1.24,.42),(-1.42,.36)],.15),23)]
def hub(s,w): q=c0[:2]+ax*s+ay*w; return V([q[0],q[1],1.155])
ch=[] # a chain wound round the root of the blade, one end hanging from the guard
for k in range(3):
    sc=-1.02+k*.20
    for j in range(10):
        a=j/10*2*np.pi; m=hub(sc+.10*np.sin(a)*.5,.36*np.cos(a))+V([0,0,.135*np.sin(a)]); a2=(j+.5)/10*2*np.pi
        e=V([*(ay*-.36*np.sin(a)),.135*np.cos(a)]); e=e/np.linalg.norm(e); f=V([ax[0],ax[1],0]) if j%2 else np.cross(e,V([ax[0],ax[1],0]))
        ch.append(tube([m+e*.085*np.cos(b)+f*.05*np.sin(b) for b in np.arange(10)/10*2*np.pi],.021,6))
if 1: great.append((np.concatenate(ch),24))
part("OrangeReaper_Hat","OrangeReaper",great)
def scarf(front,back,r,w,lon=179,z=1.0): # a rolled scarf that dips under the chin; hugs the ball of radius r
    p=[]
    for o in np.linspace(-lon,lon,56):
        a=np.radians(o); lat=np.radians(back+(front-back)*(np.cos(a)*.5+.5)**1.6); p.append(V([np.cos(lat)*np.sin(a),np.sin(lat),-np.cos(lat)*np.cos(a)])*r)
    return tube(p,w,10,closed=True)
def tail(a,b,w,t,R): # a flat scarf end on the ball, from lon/lat a to b
    def at(o,l): o,l=np.radians(o),np.radians(l); return V([np.cos(l)*np.sin(o),np.sin(l),-np.cos(l)*np.cos(o)])
    d=at((a[0]+b[0])/2,(a[1]+b[1])/2); up=at(*b)-at(*a); L=np.linalg.norm(up); dd,r,u=frame(d); roll=np.degrees(np.arctan2(-(up@r),up@u))
    return solid([(-w,-L/2),(w,-L/2),(w*1.35,L/2),(0,L/2-.05),(-w*1.35,L/2)],on_ball(d,R,roll),t)
part("OrangeReaper_Trim","OrangeReaper",[(scarf(-37,-9,1.07,.075),20),(solid(disc(.10,16),on_ball((.0,-.62,-.79),1.09),.09),20),(tail((3,-42),(16,-66),.075,.045,1.115),20),(tail((-3,-42),(-12,-61),.07,.04,1.115),20)])
# 2 ---- SpinningCaptain: slate jacket, navy cloak, short crimson scarf, compass and crossed blades on the back
atlas("SpinningCaptain","SpinningCaptain",{2:"1E232D",4:"4A4F57",8:"1E2B4A",5:"33302F",7:"2E2A2B",20:"8E1B2C",21:"D5DBE3",22:"16213C",23:"C8A24A",24:"8E96A0"})
crav=[lift(piece("SpinningCaptain","Body",[3],n),.022) for n in (416,252)]; q3,n3=pick("SpinningCaptain","Body",[3],sub((-.17,-1.02,-.9),(.17,-.72,-.5))); crav.append(lift((q3,n3),.02))
sh,_=pick("SpinningCaptain","Body",[9],sub((-.4,-1,1.1),(.4,-.1,1.5))); cs,ns=plane(sh); ns=ns*np.sign(ns[2]); print("shield",cs,ns)
bk=lambda roll=0:on_plane(cs-ns*.02,ns,roll); blade=[(-.018,-.34),(.018,-.34),(.034,.22),(.0,.36),(-.034,.22)]
part("SpinningCaptain_Trim","SpinningCaptain",[(np.concatenate(crav),20),(scarf(-34,-9,1.09,.07),20),(solid(disc(.45,40),bk(),.10),21),(solid(disc(.405,40),bk(),.118),22)]
  +[(solid([(x,y) for x,y in blade],bk(r),.140+.004*i),21) for i,r in enumerate((45,-45))]+[(solid([(-.09,-.215),(.09,-.215),(.09,-.185),(-.09,-.185)],bk(r),.156),23) for r in (45,-45)]
  +[(solid(star(4,.30,.062),bk(),.166),23),(solid(disc(.055,16),bk(),.182),21)])
# 3 ---- SpikyAngler: warm orange jacket with white trim, charcoal shorts, brown boots, red rod, royal blue headband
atlas("SpikyAngler","SpikyAngler",{2:"20242C",3:"E07A2A",5:"F4F5F2",6:"F4F5F2",20:"2456C8",21:"33363F",22:"1B3F96"})
atlas("SpikyAngler_gear","SpikyAngler",{3:"6E472B",5:"E3CFA4",7:"5E1019",9:"C4202E",6:"F4F5F2"})
part("SpikyAngler_Trim","SpikyAngler",[(lift(piece("SpikyAngler","Body",[3],648),.012),21)])
tilt=V([0,1,-.10]); kn=V([1.02,.47,.42])
part("SpikyAngler_Hat","SpikyAngler",[(band(1.035,.085,.045,(tilt,.60)),20),(solid([(0,.05),(.05,0),(0,-.05),(-.05,0)],on_ball((0,.70,-.76),1.075),.03),5)])
# 4 ---- HauntedSwordsman: silver-white hair with violet tips, plum long coat, silver trim, ivory scabbard, amethyst ring
HP={2:"E3E6EE",3:"3A2A5C",4:"2B2D36",5:"C9CED8",6:"D5DBE3",7:"DFC4B2",20:"3A2A5C",21:"D5DBE3",22:"6B49A8",23:"9A63E0",24:"241A3D",25:"F1EDE2"}
atlas("HauntedSwordsman","HauntedSwordsman",HP)
atlas("HauntedSwordsman_gear","HauntedSwordsman",{**HP,5:"F1EDE2",10:"7B52C4"})   # scabbard, hilt, blade
atlas("HauntedSwordsman_foot","HauntedSwordsman",{**HP,3:"C9CED8",4:"2B2D36",5:"2A2140"})
a=cv2.imread(D+"HauntedSwordsman.png",cv2.IMREAD_UNCHANGED); si,vi=rgb("E3E6EE"),rgb("7B52C4")
k=np.interp(T_,[0,.30],[.70,1])[:,None]; m=np.interp(T_,[.66,.90],[0,1])[:,None]; a[512:,2*32:3*32,:3]=np.round((si*(1-m)+vi*m)*k)[:,None,::-1]
# violet irises: same drawing, new hue
top=a[:512,:,:3].astype(np.uint8); hs=cv2.cvtColor(top,cv2.COLOR_BGR2HSV).astype(int); iris=(hs[...,2]>45)&(hs[...,2]<215)&(np.arange(512)[:,None]>150); hs[...,0]=np.where(iris,134,hs[...,0]); hs[...,1]=np.where(iris,np.clip(hs[...,1]*1.2+95,0,190),hs[...,1]); hs[...,2]=np.where(iris,np.clip(hs[...,2]*1.12,0,255),hs[...,2]); a[:512,:,:3]=cv2.cvtColor(hs.astype(np.uint8),cv2.COLOR_HSV2BGR)
cv2.imwrite(D+"HauntedSwordsman_eyes.png",a)
b=cv2.imread(D+"HauntedSwordsman.png",cv2.IMREAD_UNCHANGED); b[512:,2*32:3*32]=a[512:,2*32:3*32]; cv2.imwrite(D+"HauntedSwordsman_hair.png",b)
part("HauntedSwordsman_Trim","HauntedSwordsman",
  cloth([(-.50,1.02),(-.66,1.06),(-.84,1.11),(-1.02,1.17),(-1.18,1.23),(-1.24,1.25)],24,336,20,96,.035,.025,11,inner=22,edge=21,hem=21)
  +cloth([(.02,1.27),(-.05,1.245),(-.20,1.17),(-.36,1.09)],58,302,20,72,.035,inner=22,edge=21)
  +[(tube([(1.26*np.sin(t),.03,-1.26*np.cos(t)) for t in np.radians(np.linspace(58,302,60))],.026,8,closed=False),21)]
  +[(lift(piece("HauntedSwordsman","Body",[3],296),.03),21),(solid([(0,.17),(.13,0),(0,-.17),(-.13,0)],on_ball((0,-.80,-.62),1.075),.05),21),(solid([(0,.115),(.085,0),(0,-.115),(-.085,0)],on_ball((0,-.80,-.62),1.075),.085),23)])
gp,_=pick("HauntedSwordsman","Gear",[5]); gp=gp.reshape(-1,3); gc=gp.mean(0); gx=np.linalg.svd(gp-gc,full_matrices=False)[2][0]; gx=gx*np.sign(gx[1]); ga=np.cross(gx,[0,0,1.]); ga/=np.linalg.norm(ga); gb=np.cross(gx,ga)
rr=np.linalg.norm((gp-gc)-np.outer((gp-gc)@gx,gx),axis=1).max(); print("scabbard radius",rr)
def ringat(t,r,w): return tube([gc+gx*t+r*(np.cos(b)*ga+np.sin(b)*gb) for b in np.arange(20)/20*2*np.pi],w,6)
part("HauntedSwordsman_Hat","HauntedSwordsman",[(np.concatenate([ringat(t,rr*.98,.030) for t in (.78,.70,.62,.54,.46,-.30,-.38)]),22),(np.concatenate([ringat(t,rr*1.0,.034) for t in (.86,.38,-.22,-.46)]),21)])
# the ring itself: a band round the curled finger, the amethyst looking forward
part("HauntedSwordsman_Ring","HauntedSwordsman",[(tube([(.088*np.sin(t),0,-.100*np.cos(t)) for t in np.arange(30)/30*2*np.pi],.026,8),21),(solid(disc(.050,14),on_plane((0,0,-.100),(0,0.001,-1)),.036),21),(spike((0,0,-.130),(0,.001,-1),.044,.045,6),23)],flip=True)
# 5 ---- GoldenChampion: crimson suit, gold trim, a rayed sun on the chest
blank("GoldenChampion",{0:"B8323A",1:"FFD23B",2:"F2F4F8",3:"8C2029"})
def gc_col(la,lo): return 1 if la>-10 else 2 if la>-12.6 else 3 if la<-64 else 1 if la<-58 else 0
suit,Rg,Pg=shell(0,gc_col); front=lambda la:V([0,np.sin(np.radians(la)),-np.cos(np.radians(la))])
fc=front(-37); on=on_ball(fc,1.135)
smile=tube(on(V([(.10*np.cos(t),.10*np.sin(t)+.015) for t in np.radians(np.linspace(205,335,16))]),.075),.017,6,closed=False)
part("GoldenChampion_Trim","GoldenChampion",suit+[(solid(star(12,.27,.18),on,.055),1),(solid(disc(.165,28),on,.068),2),(solid(disc(.145,28),on,.075),1),(smile,3),
  (np.concatenate([solid([(x*s+.0,y) for x,y in ((.030,.035),(.062,.035),(.062,.085),(.030,.085))],on,.09) for s in (1,-1)]),3)]
  +[(tail((s*46,-13),(s*24,-54),.045,.03,1.150),1) for s in (1,-1)],flip=True)
# 6 ---- FrostfireProdigy: glacier slate on his right, bronze on his left, a split mantle on the shoulders
blank("FrostfireProdigy",{0:"344E6B",1:"6B3E26",2:"BFE3F5",3:"E89A3A",4:"26394F",5:"4E2C1A"})
sd=lambda a,b:(lambda o:a if (o+180)%360-180>0 else b)
def ff_col(la,lo): s=0 if lo>0 else 1; return 2+s if la>-10 or -60<la<-54 else 4+s if abs(lo)<4 or la<-66 else s
suit,Rf,Pf=shell(1,ff_col)
mant=cloth([(-.10,1.13),(-.16,1.17),(-.34,1.20),(-.60,1.24),(-.86,1.29),(-1.06,1.34),(-1.13,1.355)],80,280,sd(0,1),100,.035,.03,10,inner=sd(4,5),edge=sd(2,3),hem=sd(2,3))
part("FrostfireProdigy_Trim","FrostfireProdigy",suit+mant+[(tube([(1.15*np.sin(t),-.10,-1.15*np.cos(t)) for t in np.radians(np.linspace(a,b,40))],.045,8,closed=False),c) for a,b,c in ((62,180,2),(180,298,3))]
  +[(solid(disc(.10,18),on_ball((s*.62,-.24,-.72),1.10),.06),c) for s,c in ((1,2),(-1,3))],flip=True)
json.dump(OUT,open(D+"parts.json","w"),indent=1)
TEX={h:{} for h in ("OrangeReaper","SpinningCaptain","SpikyAngler","HauntedSwordsman","GoldenChampion","FrostfireProdigy")}
TEX["OrangeReaper"]={"Blade":"OrangeReaper_steel","Stow":"OrangeReaper_steel"}
TEX["SpikyAngler"]={k:"SpikyAngler_gear" for k in ("Blade","Stow","Foot")}
TEX["HauntedSwordsman"]={"Blade":"HauntedSwordsman_gear","Stow":"HauntedSwordsman_gear","Gear":"HauntedSwordsman_gear","Foot":"HauntedSwordsman_foot","Hair":"HauntedSwordsman_hair","EyesOpen":"HauntedSwordsman_eyes"}
json.dump(TEX,open(D+"tex_use.json","w"),indent=1)
def rows(h):
    im={}
    def g(n):
        if n not in im: im[n]=cv2.imread(D+n+".png",cv2.IMREAD_UNCHANGED)
        return im[n]
    T=[];C=[];VI=[]
    for n,q in load(h,("Blade","Sleeve","Foot","Ring")):
        a=g(TEX[h].get(n,h)); uv=q[...,3:].mean(1); c=a[np.clip((uv[:,1]*1024).astype(int),0,1023),np.clip((uv[:,0]*1024).astype(int),0,1023)]; T.append(q[...,:3]); C.append(c[:,:3]); VI.append(c[:,3]>90)
    if h in ("GoldenChampion","FrostfireProdigy"): b=ball(); T.append(b); C.append(np.tile([160,190,240],(len(b),1))); VI.append(np.ones(len(b),bool))
    T,C,VI=map(np.concatenate,(T,C,VI)); return np.hstack([paint(T[VI],C[VI],y) for y in (0,40,90,180)])
def ball(n=40):
    P=lambda a,o:.985*V([np.cos(a)*np.sin(o),np.sin(a),-np.cos(a)*np.cos(o)]); t=[]
    for i in range(n//2):
        for j in range(n): a,b=-np.pi/2+i*np.pi/(n//2),-np.pi/2+(i+1)*np.pi/(n//2); o,p=j*2*np.pi/n,(j+1)*2*np.pi/n; t+=[[P(a,o),P(a,p),P(b,p)],[P(a,o),P(b,p),P(b,o)]]
    return orient(V(t),V([0,0,0.]))
def paint(T,C,yaw,S=440): # z-buffered, back faces culled, like the engine
    a=np.radians(yaw); c,s=np.cos(a),np.sin(a); x,y,z=T[...,0],T[...,1],T[...,2]; X=-(x*c+z*s); Z=(-x*s+z*c); q=np.stack([X,y,-Z],-1); n=np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0]); l=np.linalg.norm(n,axis=1)+1e-9; f=n[:,2]/l
    k=S/3.6; px=X*k+S/2; py=S*.54-y*k; img=np.full((S,S,3),190,np.uint8); zb=np.full((S,S),1e9); sh=.70+.30*np.clip(np.abs(f)*.6+n[:,1]/l*.4,0,1)
    for i in np.argsort(-Z.mean(1)):
        if f[i]*CULL<=0: continue
        cv2.fillConvexPoly(img,(np.stack([px[i],py[i]],-1)*16).astype(np.int32),(C[i]*sh[i]).tolist(),cv2.LINE_8,4)
    return img
CULL=1
if __name__=="__main__":
    from concurrent.futures import ProcessPoolExecutor
    for k,v in OUT.items(): print(k,"tris",v["tris"],"size",np.round(v["size"],2),"C",np.round(v["C"],2))
    for n,h in (("_n1",list(TEX)[:3]),("_n2",list(TEX)[3:])): cv2.imwrite(D+n+".jpg",np.vstack([rows(x) for x in h]))
