"""orig_b5_build.py - builds batch 5: new palettes for the four atlas heroes (their own meshes are not touched), small add-on meshes, fitted
outfits for the two old Union bodies, the boot with a dark sole and the bracer. Heroes look down -Z here; +X is the hero's right."""
import sys; from orig_b5_lib import *; from orig_b5_view import load; import orig_b5_pieces as pc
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
# 1 ---- GreenHeir: green suit, open white tactical vest with light-gray trim, black belt; white boots with dark soles
blank("GreenHeir",{0:"1F8F6A",1:"F1F3F6",2:"AEB6C0",3:"1E1E24",4:"177356",5:"E9ECEF",6:"7F8894"})
t=neck(-37,-7,62); vt=lambda o:-10-13*max(0,1-abs(w180(o))/72)
part("GreenHeir_Trim","GreenHeir",suit(t,1.045,lambda la,lo,u:4 if u<2.6 or la<-73 or abs(lo)<1 else 0,U=(2.6,),LA=(-73,),LO=(1,-1))+suit(vt,1.085,lambda la,lo,u:2 if abs(lo)<27 or u<3 or la<-58.6 or 88<abs(lo)<90 or 148<abs(lo)<151.5 else 0 if abs(lo)>=151.5 else 1,24,336,100,lambda o:-61.,U=(3,),LA=(-58.6,),LO=(27,-27,88,-88,90,-90,148,-148,151.5,-151.5))
  +[(edge(t,1.055,.045),0),(band(1.045,.045,.035,(V([0,1.,0]),-.905)),3),(patch(rect(.085,.05),-60,0,1.07,.05),2),(patch(rect(.05,.022),-60,0,1.07,.062),3)]
  +[(np.concatenate([patch(rect(.095,.075),-46,s*56,1.08,.05) for s in (1,-1)]),2),(np.concatenate([patch(rect(.10,.026),-41.5,s*56,1.08,.066) for s in (1,-1)]),6),(np.concatenate([patch(rect(.075,.02),-32,s*48,1.08,.03,roll=s*8) for s in (1,-1)]),6)],flip=True)
z=np.load(D+"src_boot.npz"); b=z["f"][...,:3].astype(float); b-=(b.min((0,1))+b.max((0,1)))/2; l=pc.comps(b); n=np.bincount(l)[l]; b=b*V([-1,1,-1.])
part("GreenHeir_Foot","GreenHeir",[(b[n==44],3),(b[n==216],2),(b[(n!=44)&(n!=216)],5)],flip=True,C=z["C"])
# 2 ---- BlastHothead: dark tank, open orange tactical vest, black bracers with orange vents
blank("BlastHothead",{0:"26262D",1:"F07A2A",2:"17171C",3:"FFA552",4:"2A2A30",5:"43434E",6:"D9602B"})
t=neck(-36,-7,60); vt=lambda o:-10-13*max(0,1-abs(w180(o))/72)
part("BlastHothead_Trim","BlastHothead",suit(t,1.045,lambda la,lo,u:5 if u<2.6 else 2 if la<-73 else 0,U=(2.6,),LA=(-73,))+suit(vt,1.085,lambda la,lo,u:2 if abs(lo)<27.5 or u<3 or la<-58.6 else 0 if 62<abs(lo)<78 or abs(lo)>150 else 1,24,336,100,lambda o:-61.,U=(3,),LA=(-58.6,),LO=(27.5,-27.5,62,-62,78,-78,150,-150))
  +[(np.concatenate([patch([(-.20,.075),(0,-.045),(.20,.075),(.20,.0),(0,-.12),(-.20,.0)][::-1],la,180,1.085,.022) for la in (-24,-37)]),1)]
  +[(band(1.045,.045,.035,(V([0,1.,0]),-.905)),2),(patch(rect(.08,.048),-60,0,1.07,.05),1),(patch(rect(.045,.02),-60,0,1.07,.062),2)]
  +[(np.concatenate([patch([(-.09,.05),(0,-.01),(.09,.05),(.09,.0),(0,-.06),(-.09,.0)][::-1],-47-7*i,0,1.045,.022) for i in (0,)]),1)]
  +[(np.concatenate([patch(rect(.085,.07),-47,s*45,1.08,.045) for s in (1,-1)]),0),(np.concatenate([patch(rect(.09,.02),-43,s*45,1.08,.06) for s in (1,-1)]),5)],flip=True)
# his hair again, without the bits of the hidden bust (nose, ears, chin) that came through the skin
k_=2.6348280906677246/np.ptp(np.load(D+"src_BlastHothead_Hair.npz")["f"][...,0]); h=native("BlastHothead_Hair",k_); m=h.mean(1); r=np.linalg.norm(m,axis=1); lo=np.abs(np.degrees(np.arctan2(m[:,0],-m[:,2]))); rr=np.linalg.norm(h,axis=2).max(1)
cut_=(rr>.96)&(((m[:,1]<.36)&(r<1.12))|((m[:,1]<.75)&(lo<22)&(r<1.09))|((m[:,1]<.42)&(np.abs(m[:,0])<.2)&(m[:,2]>0)&(r<1.2))); print("hothead: hidden bits",cut_.sum(),"of",len(h)); part("BlastHothead_Hair","BlastHothead",[(h[~cut_],6)],flip=True)
def lathe(prof,col,k=32,sq=1.0): # prof = [(y,r)...]; col(i) = palette column of ring i
    it={}
    for i,((y0,r0),(y1,r1)) in enumerate(zip(prof,prof[1:])):
        for j in range(k):
            a,b=j*2*np.pi/k,(j+1)*2*np.pi/k; f=lambda r,y,a:V([r*np.cos(a),y,r*sq*np.sin(a)]); q=[f(r0,y0,a),f(r0,y0,b),f(r1,y1,b),f(r1,y1,a)]; m=np.mean(q,0); it.setdefault(col(i),[]).append(orient(V([[q[0],q[1],q[2]],[q[0],q[2],q[3]]]),m-V([m[0],(y1-y0 and 0)+(np.sign(r1-r0)*(-1 if y1>=y0 else 1)*-.0),m[2]])*.3 if abs(y1-y0)>1e-6 else m-V([0,1 if y0>0 else -1,0])))
    return [(np.concatenate(v),c) for c,v in it.items()]
br=lathe([(-.5,.0),(-.5,.27),(-.47,.31),(-.40,.31),(-.385,.27),(-.33,.285),(.24,.325),(.28,.31),(.30,.35),(.40,.36),(.44,.34),(.46,.29),(.46,.0)],lambda i:1 if i in(1,2,7,8,9) else 2 if i in (0,11) else 4,sq=1.02)
cy=lambda a:(lambda p,h:np.stack([(.287+.07*(p[:,1]+.33)+h)*np.cos(a+p[:,0]/.31),p[:,1],1.02*(.287+.07*(p[:,1]+.33)+h)*np.sin(a+p[:,0]/.31)],1))
br+=[(np.concatenate([solid([(-.026,-.13+y),(.026,-.16+y),(.026,.10+y),(-.026,.13+y)],cy(a+dx),.022) for a in np.arange(4)*np.pi/2+np.pi/4 for dx in (-.26,.0,.26) for y in (-.045,)]),1),(np.concatenate([solid(rect(.065,.20),lambda p,h,a=a:cy(a)(p+V([0,-.045]),h),.05) for a in np.arange(4)*np.pi/2]),5),(np.concatenate([solid(rect(.022,.15),lambda p,h,a=a:cy(a)(p+V([0,-.045]),h),.062) for a in np.arange(4)*np.pi/2]),3)]
part("BlastHothead_Gauntlet","BlastHothead",br,flip=True,C=V([0,0,0]))
# 3 ---- SleepyThunder: tangerine haori with white lightning bolts, silver-steel blade with a sapphire edge
ST={6:"E8872B",7:"E8872B",20:"FFFFFF",21:"E8872B"}
atlas("SleepyThunder","SleepyThunder",ST); atlas("SleepyThunder_steel","SleepyThunder",{**ST,6:"24407F",10:"D5DBE3",11:"F4F8FC",12:"2F6BFF"})
for n in ("SleepyThunder","SleepyThunder_steel"): # the old triangles: one flat tone, the middle of the cloth round them, so they disappear
    a=cv2.imread(D+n+".png",cv2.IMREAD_UNCHANGED); a[512:,7*32:8*32]=a[512+int(.42*511),6*32+16] if n=="SleepyThunder" else a[512+300,7*32+16]; cv2.imwrite(D+n+".png",a)
HA=[(-1.07,1.262),(-1.0,1.235),(-.9,1.205),(-.8,1.183),(-.7,1.167),(-.6,1.15),(-.5,1.13),(-.4,1.105),(-.3,1.075),(-.2,1.035)]
def bolt(lon,y0,y1,a,w0): # a jagged bolt down the cloth, thinning to a point
    n=5; ys=[y0,y0+(y1-y0)*.34,y0+(y1-y0)*.27,y0+(y1-y0)*.68,y0+(y1-y0)*.61,y1]; xs=[-.35,.55,-.55,.45,-.45,.35]; return zig([(x*a,y) for x,y in zip(xs,ys)],[w0,w0*.95,w0*.85,w0*.75,w0*.6,.004],on_cloth(lon,HA),.022,5)
B=[bolt(s*l,-.52 if 66<l<122 else -.30,-1.03,.115*s,.042) for s in (1,-1) for l in (52,78,104,130,156)]+[bolt(180,-.3,-1.03,.115,.042)]
B+=[bolt(s*l,-.78,-1.04,.06*s,.022) for s in (1,-1) for l in (65,91,117,143,169)]
part("SleepyThunder_Trim","SleepyThunder",[(np.concatenate(B),20)])
# 4 ---- AntiMagicBoy: charcoal cloak with crimson trim, our broken-blade shield over both old emblems, black hair with silver tips
AM={3:"2A2A30",4:"3A3D45",5:"B82938",6:"23252B",20:"C9D0DA",21:"7A1424",22:"23252B",23:"F1F4F8"}
atlas("AntiMagicBoy","AntiMagicBoy",AM); atlas("AntiMagicBoy_gear","AntiMagicBoy",{5:"B82938"})
atlas("AntiMagicBoy_hair","AntiMagicBoy",{**AM,4:"B82938"}); a=cv2.imread(D+"AntiMagicBoy_hair.png",cv2.IMREAD_UNCHANGED); k=column("1E1E22"); tip=column("AEB4BF"); m=np.interp(T_,[.62,.82],[0,1])[:,None]; a[512:,2*32:3*32,:3]=np.round(k*(1-m)+tip*m)[:,None,::-1]; cv2.imwrite(D+"AntiMagicBoy_hair.png",a)
part("AntiMagicBoy_Trim","AntiMagicBoy",crest(on_plane((0,-.60,1.09),(0,.20,1.)),1.12,.225,(0,.02)))
part("AntiMagicBoy_Hat","AntiMagicBoy",crest(on_plane((0,.75,-.82),(0,.42,-1.)),.66,.165,(0,.0)))
# 5 ---- WallBreaker: olive-moss field jacket and a short back cloak where the wings were, black hair
WB={1:"4F5A32",2:"1E1E22",3:"C9BE9C",4:"4F5A32",5:"2E2A26",8:"4F5A32",9:"4F5A32",10:"8A6A3A",20:"4F5A32",21:"3B4426",22:"6B7845",23:"B08A4A",24:"2E2A26"}
atlas("WallBreaker","WallBreaker",WB); atlas("WallBreaker_foot","WallBreaker",{**WB,5:"2E2A26",7:"4A3A2A"})
cape=cloth([(-.10,1.07),(-.18,1.16),(-.30,1.205),(-.5,1.225),(-.7,1.25),(-.9,1.285),(-1.02,1.31)],112,248,20,72,.035,.022,14,inner=21,edge=22,hem=22)
hood=tube([(1.17*np.sin(o),-.15-.05*np.cos(np.radians(180)-o),-1.17*np.cos(o)) for o in np.radians(np.linspace(108,252,40))],.075,10,closed=False)
part("WallBreaker_Trim","WallBreaker",cape+[(hood,22),(np.concatenate([solid(disc(.075,16),on_ball(P(-8,s*112,1),1.12),.08) for s in (1,-1)]),23),(solid(disc(.095,18),on_ball(P(-54,0,1),1.03),.10),23),(solid(disc(.055,14),on_ball(P(-54,0,1),1.03),.115),24)])
# 6 ---- SilverAssassin: sky-blue hoodie with white trim, charcoal shorts
SA={4:"86B9E2",6:"2E3138",20:"F7FAFD",21:"9CC7E8",22:"7FAFD6"}
atlas("SilverAssassin","SilverAssassin",SA); atlas("SilverAssassin_blade","SilverAssassin",{7:"7A4FE0"})
q=big("SilverAssassin","Body",4,1100).reshape(-1,3); ii=q[:,1].max(); o=np.degrees(np.arctan2(q[:,0],-q[:,2])); RING=[]
for L in np.arange(-180,180,6):
    s=np.abs((o-L+180)%360-180)<7; e=q[s]; r=np.hypot(e[:,0],e[:,2]); i=np.argmax(r*.75+e[:,1]*.65); RING.append([r[i],e[i,1]])
RING=V(RING); RING=(np.roll(RING,1,0)+RING*2+np.roll(RING,-1,0))/4
collar=tube([(r*np.sin(a),y,-r*np.cos(a)) for (r,y),a in zip(RING,np.radians(np.arange(-180,180,6)))],.030,8)
part("SilverAssassin_Trim","SilverAssassin",[(collar,20),(band(1.0,.028,.055,(V([0,1.,0]),-.80)),20)]+[(tail((s*6,-50),(s*10,-64),.018,.05,1.03),20) for s in (1,-1)])
json.dump(OUT,open(D+"parts.json","w"),indent=1)
H=("GreenHeir","BlastHothead","SleepyThunder","AntiMagicBoy","WallBreaker","SilverAssassin")
TEX=dict(SleepyThunder={k:"SleepyThunder_steel" for k in ("Blade","Stow","Gear")},AntiMagicBoy=dict(Hair="AntiMagicBoy_hair",Blade="AntiMagicBoy_gear",Stow="AntiMagicBoy_gear"),WallBreaker=dict(Foot="WallBreaker_foot"),SilverAssassin=dict(Blade="SilverAssassin_blade"))
json.dump(TEX,open(D+"tex_use.json","w"),indent=1)
for k,v in OUT.items(): print(k,"tris",v["tris"],"size",np.round(v["size"],3),"C",np.round(v["C"],3))
