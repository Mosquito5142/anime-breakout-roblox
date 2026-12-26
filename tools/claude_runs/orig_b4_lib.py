"""orig_b4_lib.py - geometry and palette helpers of batch 3, without its heroes"""
import os,sys,json,struct,numpy as np,cv2
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'originality_batch4','tex','')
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
def plane(q): # best plane through points: centre, normal
    p=q.reshape(-1,3); c=(p.min(0)+p.max(0))/2; n=np.linalg.svd(p-p.mean(0),full_matrices=False)[2][2]; return c,n
def blank(name,cols):
    a=np.full((1024,1024,4),255,np.uint8); cv2.imwrite(D+"src__blank.png",a); atlas(name,"_blank",cols)
sub=lambda lo,hi:(lambda c,n:np.all((c>V(lo))&(c<V(hi)),axis=1))
P_ALL=dict(SHOW={})
def scarf(front,back,r,w,lon=179,z=1.0): # a rolled scarf that dips under the chin; hugs the ball of radius r
    p=[]
    for o in np.linspace(-lon,lon,56):
        a=np.radians(o); lat=np.radians(back+(front-back)*(np.cos(a)*.5+.5)**1.6); p.append(V([np.cos(lat)*np.sin(a),np.sin(lat),-np.cos(lat)*np.cos(a)])*r)
    return tube(p,w,10,closed=True)
def tail(a,b,w,t,R): # a flat scarf end on the ball, from lon/lat a to b
    def at(o,l): o,l=np.radians(o),np.radians(l); return V([np.cos(l)*np.sin(o),np.sin(l),-np.cos(l)*np.cos(o)])
    d=at((a[0]+b[0])/2,(a[1]+b[1])/2); up=at(*b)-at(*a); L=np.linalg.norm(up); dd,r,u=frame(d); roll=np.degrees(np.arctan2(-(up@r),up@u))
    return solid([(-w,-L/2),(w,-L/2),(w*1.35,L/2),(0,L/2-.05),(-w*1.35,L/2)],on_ball(d,R,roll),t)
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
