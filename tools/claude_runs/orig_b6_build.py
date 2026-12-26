"""orig_b6_build.py - builds batch 6: new palettes for the five atlas heroes, their own meshes with a few triangles moved to another palette column
(silver lock, violet lining, sky-blue hair tips), small add-on meshes, a fitted coat for the old Union body, and the wolves with amber eyes."""
import sys; from orig_b6_lib import *; from orig_b6_view import load; import orig_b6_pieces as pc
def P(la,lo,r): a,o=np.radians(la),np.radians(lo); return r*V([np.cos(a)*np.sin(o),np.sin(a),-np.cos(a)*np.cos(o)])
w180=lambda o:(o+180)%360-180
def suit(top,R,col,l0=0,l1=360,n=96,bot=-89.9,m=14,lip=.10,U=(),LA=(),LO=()):
    """cloth fitted to the ball between the neckline top(lon) and bot, from l0 to l1; col(lat,lon,u) with u = degrees under the neckline.
    U, LA, LO = where col changes (degrees under the neckline, latitude, longitude): an edge is laid exactly there"""
    it={}; L=np.r_[np.linspace(l0,l1,n+1),[x for q in LO for x in (q%360,) if l0<q%360<l1]]; L=np.unique(np.round(L,3)); L=L[np.r_[True,np.diff(L)>.25]|np.isin(L,np.round([q%360 for q in LO],3))]; f=lambda x:x if callable(x) else (lambda o:x); top,bot=f(top),f(bot)
    def put(c,q,inside): it.setdefault(c,[]).append(orient(V([[q[0],q[1],q[2]],[q[0],q[2],q[3]]]),inside))
    def lats(o): t,b=top(w180(o)),bot(w180(o)); return np.sort(np.clip(np.r_[np.linspace(t,b,m+1),[t-u for u in U],[x for x in LA]],b,t))[::-1]
    for a,b in zip(L,L[1:]):
        o=w180((a+b)/2); A_,B_=lats(a),lats(b); C=[]
        for x0,y0,x1,y1 in zip(A_,B_,A_[1:],B_[1:]):
            if x0-x1<1e-6 and y0-y1<1e-6: continue
            k=col((x0+x1+y0+y1)/4,o,(A_[0]+B_[0])/2-(x0+x1+y0+y1)/4)
            if C and C[-1][4]==k and C[-1][0]-x1<=6.6 and C[-1][1]-y1<=6.6: C[-1][2:4]=[x1,y1]
            else: C.append([x0,y0,x1,y1,k])
        for x0,y0,x1,y1,k in C: put(k,[P(x0,a,R),P(y0,b,R),P(y1,b,R),P(x1,a,R)],V([0,0,0.]))
        for x,y,sg in ((A_[0],B_[0],1),(A_[-1],B_[-1],-1)):
            if y<-89: continue
            q=[P(x,a,R),P(y,b,R),P(y,b,R-lip),P(x,a,R-lip)]; put(col((x+y)/2-sg*.4,o,.4 if sg>0 else 99),q,np.mean(q,0)-V([0,.2*sg,0]))
    if l1-l0<359:
        for a,sg in ((l0,1),(l1,-1)):
            A_=lats(a)
            for x,y in zip(A_,A_[1:]):
                if x-y>1e-6: q=[P(x,a,R),P(y,a,R),P(y,a,R-lip),P(x,a,R-lip)]; put(col((x+y)/2,w180(a+sg*.5),A_[0]-(x+y)/2),q,np.mean(q,0)+(P((x+y)/2,a+sg*3,R)-P((x+y)/2,a,R)))
    return [(np.concatenate(v),c) for c,v in it.items()]
def neck(front,back,wide,pw=1.): return lambda o: back+(front-back)*max(0,1-abs(w180(o))/wide)**pw
def edge(top,r,w,l0=-180,l1=180,n=110,d=0): # a rolled edge that follows the neckline
    full=l1-l0>=359; L=np.linspace(l0,l1,n+1)[:-1] if full else np.linspace(l0,l1,n+1); return tube([P(top(o)+d,o,r) for o in L],w,8,closed=full)
def patch(poly,la,lo,R,t,roll=0): return solid(poly,on_ball(P(la,lo,1),R,roll),t)
def rect(w,h): return [(-w,-h),(w,-h),(w,h),(-w,h)]

def native(n,s): # a kit mesh in hero space, same place as in the game
    z=np.load(D+"src_"+n+".npz"); t=z["f"][...,:3].astype(float)*s; t-=(t.min((0,1))+t.max((0,1)))/2; return t*V([-1,1,-1.])+z["C"]
def strip(A,B,lay,t): # a raised strip between two matching polylines (concave shapes a fan cannot do)
    T=[]; A,B=V(A,float),V(B,float)
    for i in range(len(A)-1):
        c=(A[i]+A[i+1]+B[i]+B[i+1])/4; lo=lay(c[None],-.05)[0]; q=lay(V([A[i],A[i+1],B[i+1],B[i]]),t); T.append(orient(V([[q[0],q[1],q[2]],[q[0],q[2],q[3]]]),lo))
        for e in (A,B): w=lay(V([e[i],e[i+1],e[i+1],e[i]]),V([0,0,t,t])); T.append(orient(V([[w[0],w[1],w[2]],[w[0],w[2],w[3]]]),lay(c[None],t*.5)[0]))
    for e in (0,-1): w=lay(V([A[e],B[e],B[e],A[e]]),V([0,0,t,t])); m=lay(((A[len(A)//2]+B[len(A)//2])/2)[None],t*.5)[0]; T.append(orient(V([[w[0],w[1],w[2]],[w[0],w[2],w[3]]]),m))
    return np.concatenate(T)
def zig(pts,w,lay,t,sub=4): # a mitred zigzag; pts in the plane of lay, w = half width at each point
    p=V(pts,float); w=np.broadcast_to(w,len(p)).astype(float); d=np.diff(p,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); n=np.c_[-d[:,1],d[:,0]]; m=np.r_[n[:1],(n[1:]+n[:-1]),n[-1:]]; m/=np.linalg.norm(m,axis=1,keepdims=True)
    k=np.r_[1,1/np.clip((m[1:-1]*n[1:]).sum(1),.55,1),1]; A,B=p+m*(w*k)[:,None],p-m*(w*k)[:,None]; u=np.linspace(0,len(p)-1,(len(p)-1)*sub+1); f=lambda q:np.stack([np.interp(u,range(len(p)),q[:,i]) for i in (0,1)],1); return strip(f(A),f(B),lay,t)
def on_cloth(lon,prof): # x = arc length round the body (+ = his right), y = height; laid on a sheet of radius prof(y)
    Y,Rr=np.array(prof,float).T
    def lay(p,h): r=np.interp(p[:,1],Y,Rr)+(np.reshape(h,-1) if np.ndim(h) else h); a=np.radians(lon)+p[:,0]/1.15; return np.stack([r*np.sin(a),p[:,1],-r*np.cos(a)],1)
    return lay
def scale(poly,k,o=(0,0)): return [(x*k+o[0],y*k+o[1]) for x,y in poly]
SHIELD=[(-.36,.30),(-.18,.27),(0,.33),(.18,.27),(.36,.30),(.37,.02),(.28,-.20),(0,-.40),(-.28,-.20),(-.37,.02)]
def crest(lay,k,d,o=(0,0)): # our own mark: a shield with a broken blade. columns: 20 silver, 21 crimson, 22 charcoal, 23 bright steel
    r=np.radians(16); rot=lambda P_:[(x*np.cos(r)-y*np.sin(r),x*np.sin(r)+y*np.cos(r)) for x,y in P_]; g=lambda P_:scale(rot(P_),k,o)
    return [(solid(scale(SHIELD,k,o),lay,d),20),(solid(scale(SHIELD,k*.84,o),lay,d+.012),21),
      (solid(g([(-.055,-.13),(.055,-.13),(.055,.035),(.022,.0),(-.008,.05),(-.055,.015)]),lay,d+.026),23),(solid(g([(-.02,.085),(.012,.045),(.045,.085),(.085,.06),(.075,.17),(.035,.255),(-.01,.18)]),lay,d+.026),23),
      (solid(g([(-.14,-.175),(.14,-.175),(.14,-.13),(-.14,-.13)]),lay,d+.034),22),(solid(g([(-.028,-.28),(.028,-.28),(.028,-.175),(-.028,-.175)]),lay,d+.03),22)]
def big(h,part,col,n): q=dict(load(h,()))[part]; q=q[(q[...,3].mean(1)*32).astype(int)==col][...,:3]; l=pc.comps(q); c=np.bincount(l); return q[c[l]==n]
TIPS=[.62,.88]
def wolf_eyes(W): # laid on the head where a ray from in front meets it
    def z(x,y):
        a,b,c=W[:,0,:2],W[:,1,:2],W[:,2,:2]; d=(b[:,0]-a[:,0])*(c[:,1]-a[:,1])-(c[:,0]-a[:,0])*(b[:,1]-a[:,1]); d=np.where(np.abs(d)<1e-9,1e9,d); u=((x-a[:,0])*(c[:,1]-a[:,1])-(c[:,0]-a[:,0])*(y-a[:,1]))/d; v=((b[:,0]-a[:,0])*(y-a[:,1])-(x-a[:,0])*(b[:,1]-a[:,1]))/d; k=(u>=0)&(v>=0)&(u+v<=1); return (W[k,0,2]*(1-u[k]-v[k])+W[k,1,2]*u[k]+W[k,2,2]*v[k]).min()
    E=[]
    for s in (1,-1):
        pts=[(s*(.40+dx),1.15+dy) for dx in (-.08,0,.08) for dy in (-.04,.04)]; Z=[z(*q) for q in pts]; print("wolf eye depth",np.round(Z,2)); c=V([s*.40,1.15,np.median(Z)-.02]); c[2]+=.0
        E.append(solid([(-.17*s,-.075),(.02*s,-.085),(.19*s,.105),(.0,.05)],lambda p,h,c=c,s=s:c+np.stack([p[:,0],p[:,1],np.abs(p[:,0]*0)+s*p[:,0]*.35-(np.reshape(h,-1) if np.ndim(h) else h)],1),.06))
    return np.concatenate(E)

def true_(name,cols): # no lift towards white at the light end: the stage lights bleach pale cloth
    a=cv2.imread(D+name+".png",cv2.IMREAD_UNCHANGED)
    for c,h in cols.items(): k=np.interp(T_,[0,.35,.6,1],[.60,.84,.92,.97])[:,None]; a[512:,c*32:c*32+32,:3]=np.round(rgb(h)*k*[.96,.99,1])[:,None,::-1]
    cv2.imwrite(D+name+".png",a)
COL=lambda q:(q[...,3].mean(1)*32).astype(int)
def regrade(name,hero,moves,drop=None):
    """a hero's own mesh with its own shading; moves = [(mask, new column)]; drop = triangles left out"""
    q=dict(load(hero,()))[name[len(hero)+1:]].copy(); masks=[(f(q),c) for f,c in moves]; k=~drop(q) if drop else np.ones(len(q),bool)
    for m,c in masks: q[m,:,3]=(c+.5)/32; print(name,"col",c,"tris",m.sum())
    q=q[k]; P=q[...,:3]; a=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1)>1e-9; q=q[a]; P=q[...,:3]; N=smooth(P); f=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); f/=np.linalg.norm(f,axis=1,keepdims=True)+1e-12; f=np.repeat(f[:,None],3,1); N=np.where((N*f).sum(-1,keepdims=True)>.35,N,f)
    lo,hi=P.min((0,1)),P.max((0,1)); mid=(lo+hi)/2; np.savez_compressed(D+"new_"+name+".npz",f=q,C=mid); glb(D+name+".glb",name,(P-mid).reshape(-1,3),N.reshape(-1,3),q[...,3:].reshape(-1,2)); OUT[name]=dict(hero=hero,size=(hi-lo).tolist(),C=mid.tolist(),tris=len(q),own=drop is None)
def piece(col,ids): # welded pieces of one colour
    def f(q): m=COL(q)==col; r=np.zeros(len(q),bool); r[np.where(m)[0]]=np.isin(pc.comps(q[m][...,:3]),ids); return r
    return f
def turned_in(col,ids):
    def f(q): P=q[...,:3]; n=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-12; return piece(col,ids)(q)&inward(P.mean(1),n)
    return f
def wrap_(front,back,r0,r1,w): # one turn of cloth: close to the neck behind, looser in front
    p=[]
    for o in np.linspace(-180,177,90):
        a=np.radians(o); u=(np.cos(a)*.5+.5)**1.6; l=np.radians(back+(front-back)*u+1.1*np.sin(a*5)); q=(r0+(r1-r0)*u)+.012*np.sin(a*7); p.append(V([np.cos(l)*np.sin(a),np.sin(l),-np.cos(l)*np.cos(a)])*q)
    return tube(p,w,8,closed=True)
# 1 ---- ShadowSovereign: midnight navy coat with a violet lining, one silver-white lock in front
atlas("ShadowSovereign","ShadowSovereign",{3:"1C2440",20:"6D3EC4",21:"EEF1F7"})
regrade("ShadowSovereign_Hair","ShadowSovereign",[(piece(2,[32]),21)]); regrade("ShadowSovereign_Body","ShadowSovereign",[(turned_in(3,[0,1]),20)])
# 2 ---- ShadowSummoner: an open forest-emerald coat over a dark suit, bronze trim
blank("ShadowSummoner",{0:"243D34",1:"18211E",2:"182B24",3:"A8843C",4:"EBC34B",5:"35584B"})
t=neck(-36,-7,60); CO=[(-.13,1.075),(-.22,1.14),(-.40,1.19),(-.62,1.235),(-.86,1.29),(-1.02,1.335),(-1.08,1.35)]
part("ShadowSummoner_Trim","ShadowSummoner",suit(t,1.045,lambda la,lo,u:5 if u<2.6 else 1,U=(2.6,))+[(edge(t,1.05,.04),5)]+cloth(CO,30,330,0,110,.04,.02,12,inner=2,edge=3,hem=3)
  +[(tube([(1.10*np.sin(o),-.13,-1.10*np.cos(o)) for o in np.radians(np.linspace(30,330,80))],.06,8,closed=False),5)]
  +[(np.concatenate([solid(disc(.085,18),on_plane((s*.64,-.52,-1.04),(s*.5,0,-.87)),.08) for s in (1,-1)]),4),(tube([(.64*x,-.52-.12*(1-x*x),-1.12-.03*(1-x*x)) for x in np.linspace(-1,1,14)],.022,6,closed=False),4)],flip=True)
# 3 ---- PolearmFighter: chestnut-burgundy hair, charcoal uniform with gunmetal buttons, crimson scarf
atlas("PolearmFighter","PolearmFighter",{2:"6B3A2A",3:"3B3F46",4:"9AA1AD",20:"A62B38",21:"7E1F2B"})
part("PolearmFighter_Trim","PolearmFighter",[(wrap_(-39,-11,1.045,1.105,.082),20),(wrap_(-47,-18,1.045,1.075,.082),21),(wrap_(-43,-14.5,1.05,1.12,.05),20),(tail((21,-48),(27,-76),.085,.06,1.12),20),(tail((31,-47),(42,-70),.07,.055,1.11),21),(solid(disc(.10,18),on_ball(P(-43,22,1),1.17),.10),21)])
# 4 ---- WindProdigy: pale sky-blue cloak with silver trim, espresso hair, a sky-haired spirit
WP={2:"3B2A22",3:"CFE3F0",4:"98A4B4"}; atlas("WindProdigy","WindProdigy",WP); true_("WindProdigy",{3:"CFE3F0"}); atlas("WindProdigy_gear","WindProdigy",{4:"C3CCD6",8:"8ED6FF",9:"D6F0FF"})
# 5 ---- SnowMaiden: silver hair with ice-blue tips, slate robe, a short sky-blue shoulder wrap instead of the long scarf
SM={2:"E3E6EE",3:"2A3442",8:"C4E4F7",20:"C4E4F7",21:"F4FAFF",22:"8FBED6"}; atlas("SnowMaiden","SnowMaiden",SM); atlas("SnowMaiden_hair","SnowMaiden",SM)
a=cv2.imread(D+"SnowMaiden_hair.png",cv2.IMREAD_UNCHANGED); m=np.interp(T_,TIPS,[0,1])[:,None]; a[512:,2*32:3*32,:3]=np.round(column("E3E6EE")*(1-m)+column("8FBED6")*m)[:,None,::-1]; cv2.imwrite(D+"SnowMaiden_hair.png",a)
regrade("SnowMaiden_Body","SnowMaiden",[],drop=piece(8,[2,3]))
top=neck(-43,-13,100); low=lambda o:top(o)-29-2.2*np.cos(np.radians(o)*12)
part("SnowMaiden_Trim","SnowMaiden",suit(top,1.21,lambda la,lo,u:21 if la<low(lo)+3.8 else 20,bot=low,n=144)+[(solid(disc(.085,18),on_ball(P(-49,0,1),1.20),.09),22),(solid(disc(.045,14),on_ball(P(-49,0,1),1.20),.11),21)])
# 6 ---- GoldenDancer: copper hair, frost-silver armour, silver trim (her sword keeps its gold)
atlas("GoldenDancer","GoldenDancer",{2:"B5653A",3:"D6E6F2",4:"8C99AB",8:"8A4A2A"}); true_("GoldenDancer",{3:"D6E6F2"})
# 7 ---- the shadow wolves, with amber eyes; the pale one is the same mesh with another palette
W=np.load(D+"src_P_Wolf.npz")["f"].astype(float); src=cv2.imread(D+"src_P_Wolf.png"); uv=W[...,3:].mean(1); g=src[(uv[:,1]*1023).astype(int),(uv[:,0]*1023).astype(int)].mean(1); W=W[...,:3]
EY=wolf_eyes(W); part("P_Wolf","P_WolfDark",[(W[g>=22],0),(W[g<22],1),(EY,2)]); OUT["P_Wolf"]["own"]=True
blank("P_WolfDark",{0:"3C3B3A",1:"141216",2:"EBC34B"}); blank("P_WolfPale",{0:"E8ECF4",1:"3A3440",2:"EBC34B"})
json.dump(OUT,open(D+"parts.json","w"),indent=1)
TEX=dict(ShadowSovereign={},PolearmFighter={},WindProdigy=dict(Gear="WindProdigy_gear"),SnowMaiden=dict(Hair="SnowMaiden_hair",Blade=0,Stow=0,Gear=0),GoldenDancer=dict(Blade=0,Stow=0)) # 0 = keeps its old texture
json.dump(TEX,open(D+"tex_use.json","w"),indent=1)
for k,v in OUT.items(): print(k,"tris",v["tris"],"size",np.round(v["size"],3),"C",np.round(v["C"],3))
