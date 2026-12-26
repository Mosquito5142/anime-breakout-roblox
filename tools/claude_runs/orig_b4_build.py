"""orig_b4_build.py - builds batch 4: a fitted outfit (<Hero>_Trim) for each old Union body, and the hat, the war fan and the long hair again
with the SAME triangles but one palette column per region. Heroes look down -Z here; +X is the hero's right."""
import sys; from orig_b4_lib import *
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
KS={h:s/(np.ptp(np.load(D+"src_"+h+"_Hair.npz")["f"][...,:3].reshape(-1,3),axis=0)[0]) for h,s in dict(FlameChef=2.39287,BlazingBrother=2.4799,MaskedNinja=2.655034,CrimsonAvenger=2.497152,PinkBrawler=2.4525235).items()}
def split(t,c): return [(t[c==k],int(k)) for k in np.unique(c)]
def crescent(r,k=.62,off=.52): a=np.radians(np.linspace(40,320,40)); o=[(r*np.cos(x),r*np.sin(x)) for x in a]; return o,r
def moon(r,lay,t): # crescent as a strip of quads: star() style fans cannot do a concave shape
    a=np.radians(np.linspace(50,310,34)); out=np.c_[r*np.cos(a),r*np.sin(a)]; b=np.linspace(np.arctan2(out[0,1],out[0,0]-.42*r),2*np.pi-np.arctan2(out[0,1],out[0,0]-.42*r),34); q=np.hypot(out[0,0]-.42*r,out[0,1]); inn=np.c_[.42*r+q*np.cos(b),q*np.sin(b)]; T=[]
    for i in range(33):
        c=(out[i]+out[i+1]+inn[i]+inn[i+1])/4; top=lay(V([out[i],out[i+1],inn[i+1],inn[i]]),t); low=lay(c[None],-.05)[0]; T.append(orient(V([[top[0],top[1],top[2]],[top[0],top[2],top[3]]]),low))
        for e in (out,inn): w=lay(V([e[i],e[i+1],e[i+1],e[i]]),V([0,0,t,t])); T.append(orient(V([[w[0],w[1],w[2]],[w[0],w[2],w[3]]]),lay(c[None],t*.5)[0]))
    return np.concatenate(T)
# 1 ---- FlameChef: white double-breasted coat, crimson neckerchief, charcoal trousers
blank("FlameChef",{0:"F2EFE8",1:"B8323A",2:"2E3138",3:"C9C4B8",4:"8C2029",5:"D9A93A",6:"8A4B2A"})
t=neck(-38,-6,62); c=lambda la,lo,u: 1 if -71<la<-68 else 2 if la<=-71 else 3 if u<2.6 or abs(lo-17)<1.3 and la>-68 else 0
part("FlameChef_Trim","FlameChef",suit(t,1.065,c,U=(2.6,),LA=(-68,-71),LO=(15.7,18.3))+[(edge(t,1.075,.058),1),(edge(t,1.105,.022,d=-3.4),4),(np.concatenate([patch(disc(.036,14),la,lo,1.063,.035) for la in (-44,-53,-62) for lo in (-13,25)]),5),
  (patch([(-.075,-.06),(.075,-.06),(.06,.06),(-.06,.06)],-41,0,1.08,.085),4),(tail((3,-44),(20,-62),.065,.04,1.09),1),(tail((-3,-44),(-13,-64),.065,.045,1.09),1)],flip=True)
# his hair again, without the strands of its flat back sheet that came through the skin round the mouth
h=native("FlameChef_Hair",KS["FlameChef"]); m=h.mean(1); r=np.linalg.norm(m,axis=1); lo=np.degrees(np.arctan2(m[:,0],-m[:,2])); cut_=(np.abs(lo)<33)&(m[:,1]<-.12)&(r<1.09); print("chef: hidden strands",cut_.sum(),"of",len(h)); part("FlameChef_Hair","FlameChef",[(h[~cut_],6)],flip=True,C=V([0,.5,0]))
# 2 ---- BlazingBrother: open leather vest, a leather cord with a small flame, dark shorts; burgundy hat with a braided leather cord
blank("BlazingBrother",{0:"4A3226",1:"8A5A34",2:"23232B",3:"2E1F18",4:"C8923A",5:"FF8A2A",6:"8C2A2A",7:"2A2024",8:"6E1F22",9:"5E3E28"})
hem=lambda o:-64.; vt=lambda o:-7.; vest=lambda la,lo,u: 1 if u<2.6 or la<-61.4 or abs(lo)<36.5 else 0
flame=[(0,-.095),(.06,-.05),(.066,.012),(.038,.05),(.03,.02),(.0,.115),(-.035,.045),(-.062,.0),(-.052,-.055)]
cord=lambda o:-21-15*max(0,np.cos(np.radians(o)))**3
part("BlazingBrother_Trim","BlazingBrother",suit(vt,1.075,vest,33,327,100,hem,U=(2.6,),LA=(-61.4,),LO=(36.5,-36.5))+suit(-58.,1.035,lambda la,lo,u:2)+[(band(1.03,.045,.035,(V([0,1.,0]),-.885)),3),(patch(rect(.075,.05),-58.5,0,1.055,.05),4),(patch(rect(.045,.024),-58.5,0,1.055,.062),3),
  (edge(cord,1.025,.020,n=120),3),(patch(flame,-42,0,1.0,.05),5)]
  +[(np.concatenate([patch(rect(.085,.07),-46,s*56,1.07,.03) for s in (1,-1)]),9),(np.concatenate([patch(rect(.085,.017),-42,s*56,1.07,.045) for s in (1,-1)]),1)],flip=True)
h=native("BlazingBrother_Hat",3.3336408138275146/1.7095593); m=h.mean(1); r=np.hypot(m[:,0],m[:,2]-.1)
small=np.linalg.norm(np.cross(h[:,1]-h[:,0],h[:,2]-h[:,0]),axis=1)<.012; bead=small&(r>.97)&(r<1.2)&(m[:,1]>1.24)&(m[:,1]<1.68); th=np.arctan2(m[:,0],-(m[:,2]-.1))
part("BlazingBrother_Hat","BlazingBrother",split(h,np.where((r<1.03)&(m[:,1]<1.2)&(m[:,1]<.95+.4*np.abs(m[:,0])**2),7,np.where(bead,3,np.where((r>1.5)&(m[:,1]<1.2),8,6)))),flip=True)
def ringfit(o): d=np.abs((th-o+np.pi)%(2*np.pi)-np.pi)<.22; k=bead&d; return V([np.median(r[k]),np.median(m[k,1])])
A=np.arange(96)/96*2*np.pi; F=V([ringfit(o) for o in A]); F=sum(np.roll(F,j,0) for j in range(-5,6))/11
def braid(ph,rad,w,turns=18): # strands wound round the bead ring
    B=np.arange(300)/300*2*np.pi; fr,fy=[np.interp(B,np.r_[A,2*np.pi],np.r_[F[:,i],F[0,i]]) for i in (0,1)]; q=B*turns+ph; R=fr+rad*np.cos(q); return tube(np.c_[R*np.sin(B),fy+rad*np.sin(q),.1-R*np.cos(B)],w,5)
part("BlazingBrother_Gear","BlazingBrother",[(braid(0,.055,.052),3),(braid(np.pi*2/3,.055,.052),0),(braid(np.pi*4/3,.055,.052),9)],flip=True)
# 3 ---- MaskedNinja: a forest scarf pulled up to the nose, charcoal suit, forest vest, a plain black cloth headband
blank("MaskedNinja",{0:"3A3D45",1:"2F4F3E",2:"141418",3:"233C2F",4:"2A2C33",5:"4C7560"})
def scarfcol(la,lo,u): return 5 if u<2 else 3 if 10.5<u<13 or 21.5<u<24 else 1
part("MaskedNinja_Trim","MaskedNinja",suit(-14.,1.045,lambda la,lo,u:0 if la>-72 else 4,LA=(-72,))+suit(neck(-5,1,70),1.075,scarfcol,bot=lambda o:-33-4*np.cos(np.radians(o)),U=(2,10.5,13,21.5,24))
  +suit(-41.,1.07,lambda la,lo,u:5 if u<2 or la<-66 else 3 if abs(lo)<13.5 else 1,11,349,90,lambda o:-68.,U=(2,),LA=(-66,),LO=(13.5,-13.5))
  +[(np.concatenate([patch(rect(.10,.065),-54,s*36,1.065,.045) for s in (1,-1)]),3),(np.concatenate([patch(rect(.10,.016),-50.6,s*36,1.065,.06) for s in (1,-1)]),5),
  (band(1.0,.115,.055,(V([-.10,.985,0]),.545),n=96),2),(tail((172,30),(163,-2),.05,.035,1.03),2),(tail((184,30),(196,2),.05,.03,1.03),2),
  (tail((168,-20),(160,-66),.12,.05,1.10),1),(tail((186,-20),(199,-58),.11,.04,1.10),3)],flip=True)
# 4 ---- CrimsonAvenger: ivory mantle with royal-violet trim, midnight sash, a short split cape
blank("CrimsonAvenger",{0:"E8E6EF",1:"6A4BB5",2:"1C2B5A",3:"C4C0D4",4:"4A3388",5:"C9A84A"})
t=neck(-37,-6,58); part("CrimsonAvenger_Trim","CrimsonAvenger",suit(t,1.06,lambda la,lo,u: 1 if u<4.2 else 2 if la<-72 else 1 if la<-69 or abs(lo)<2.6 else 3 if 9<abs(lo)<10.4 else 0,U=(4.2,),LA=(-69,-72),LO=(2.6,-2.6,9,-9,10.4,-10.4))
  +cloth([(-.12,1.10),(-.20,1.13),(-.38,1.16),(-.62,1.20),(-.86,1.25),(-1.02,1.29),(-1.08,1.305)],66,294,0,110,.035,.03,10,inner=1,edge=1,hem=1)
  +[(tube([(1.10*np.sin(a),-.12,-1.10*np.cos(a)) for a in np.radians(np.linspace(66,294,60))],.04,8,closed=False),1),(patch(disc(.085,20),-45,0,1.06,.05),5),(patch(disc(.058,18),-45,0,1.06,.066),4)]
  +[(patch(disc(.06,16),-9,s*66,1.08,.06),5) for s in (1,-1)],flip=True)
# 5 ---- CrimsonMoon: obsidian lamellar armour with crimson lacing, gold crescent clasp, a crimson fan with a gold rim, silver hair over a dark robe
blank("CrimsonMoon",{0:"23232A",1:"B82938",2:"34343E",3:"D9A93A",4:"8E2430",5:"D9DCE3",6:"17171C",7:"6B1A24"})
t=neck(-37,-7,58); lam=lambda la,lo,u: 1 if u<3.4 else 1 if min(abs(la+x) for x in (28,43,58))<.9 else 6 if (lo%15)<1.1 else 0 if int(-la/15+.13)%2 else 2
def plateR(s): return np.concatenate([patch([(-.20,-.10),(.20,-.10),(.17,.10),(-.17,.10)],la,s*88,R,.05) for la,R in ((-20,1.095),(-32,1.085),(-44,1.075))])
def plateT(s): return np.concatenate([patch(rect(.20,.02),la,s*88,R,.06) for la,R in ((-25,1.09),(-37,1.08),(-49,1.07))])
part("CrimsonMoon_Trim","CrimsonMoon",suit(t,1.065,lam,U=(3.4,),LA=[-x+e for x in (28,43,58) for e in (.9,-.9)]+[-13.05,-73.05],LO=[k*15+e for k in range(24) for e in (0,1.1)])+[(plateR(1),0),(plateR(-1),0),(plateT(1),1),(plateT(-1),1),(moon(.12,on_ball(P(-49,0,1),1.065),.05),3),(edge(t,1.07,.03),1)],flip=True)
h=native("CrimsonMoon_Hair",1.1); m=h.mean(1); r=np.hypot(m[:,0],m[:,2]); robe=(m[:,1]<-.80)|(m[:,1]<-.35)&(r<.5); part("CrimsonMoon_Hair","CrimsonMoon",[(h[~robe],5),(clip(h[robe],lambda t:t[...,1],-9,-1.19),1),(clip(h[robe],lambda t:t[...,1],-1.19,9),0)],flip=True)
g=native("CrimsonMoon_Gunbai",2.5); m=g.mean(1); N=V([0,.743,.669]); W=V([0,-.669,.743]); x,v=m[:,0],m@W; d=m@N; body=np.abs(x)>.09; print("fan v",v.min(),v.max(),"d",d.min(),d.max())
np.savez(D+"_fan.npz",x=x,v=v,d=d)
lo_,hi_=np.percentile(v[body],[0,100]); vc,hv=(lo_+hi_)/2,(hi_-lo_)/2; hx=np.abs(x).max(); s4=((np.abs(x)/hx)**4+(np.abs(v-vc)/hv)**4)**.25; f4=lambda t:((np.abs(t[...,0])/hx)**4+(np.abs(t@W-vc)/hv)**4)**.25
part("CrimsonMoon_Gunbai","CrimsonMoon",[(clip(g,f4,.87,99),3),(clip(g,f4,-1,.87),4)],flip=True)
back=d[(s4<.5)].min(); fl=lambda sg,dd:on_plane(W*vc+N*dd,N*sg)
part("CrimsonMoon_GunbaiMoon","CrimsonMoon",[(moon(.20,fl(-1,back-.012),.03),3)],flip=True)
# 6 ---- PinkBrawler: open crimson jacket over a slate hoodie, hood roll, pale strings
blank("PinkBrawler",{0:"8E2B3A",1:"6F7584",2:"5E1A26",3:"565B68",4:"F0E3A8",5:"D5DBE3",6:"2E323C"})
t=neck(-36,-9,64); jk=lambda o:-12-14*max(0,1-abs(w180(o))/70)
part("PinkBrawler_Trim","PinkBrawler",suit(t,1.045,lambda la,lo,u: 3 if u<2.6 else 6 if la<-73 else 3 if abs(lo)<1 else 1,U=(2.6,),LA=(-73,),LO=(1,-1))+suit(jk,1.085,lambda la,lo,u: 5 if abs(lo)<24.6 else 2 if u<3 or la<-63 else 0,23,337,100,lambda o:-68.,U=(3,),LA=(-63,),LO=(24.6,-24.6))
  +[(edge(t,1.07,.055),1),(edge(neck(-22,-8,95),1.13,.085,95,265,50),1),(edge(neck(-22,-14,95),1.155,.05,104,256,50),3)]
  +[(tail((s*7,-39),(s*9,-58),.016,.03,1.05),4) for s in (1,-1)]+[(np.concatenate([patch(rect(.075,.013),-48,s*48,1.08,.03,roll=s*18) for s in (1,-1)]),2)],flip=True)
json.dump(OUT,open(D+"parts.json","w"),indent=1)
HAIR={"FlameChef":"8A4B2A","BlazingBrother":"2A2024","MaskedNinja":"9C95B5","CrimsonAvenger":"1C2B5A","PinkBrawler":"F07F92"}; HS={"FlameChef":1.1,"BlazingBrother":1.12,"MaskedNinja":1.06,"CrimsonAvenger":1.1,"PinkBrawler":1.16}
SKIN={"BlazingBrother":"F2BE92","CrimsonAvenger":"FBE3D2","CrimsonMoon":"FBE3D2"}
def rows(h):
    T=[orient(ball()/.985*.9925,V([0,0,0.]))]; C=[np.tile(rgb(SKIN.get(h,"FFD9B8"))[::-1],(len(T[0]),1))]; a=cv2.imread(D+h+".png")
    for n in OUT:
        if not n.startswith(h+"_") or "Gunbai" in n: continue
        z=np.load(D+n+".npz"); q=z["f"]; uv=q[...,3:].mean(1); T.append(q[...,:3]); C.append(a[np.clip((uv[:,1]*1024).astype(int),0,1023),(uv[:,0]*1024).astype(int)].astype(float))
    if h in HS and h!="FlameChef": q=native(h+"_Hair",float(HS[h])*0+KS[h]); T.append(q); C.append(np.tile(rgb(HAIR[h])[::-1],(len(q),1)))
    T,C=np.concatenate(T),np.concatenate(C); return np.hstack([paint(T,C,y) for y in (0,40,90,180)])
if __name__=="__main__":
    for k,v in OUT.items(): print(k,"tris",v["tris"],"size",np.round(v["size"],3),"C",np.round(v["C"],3))
    H=("FlameChef","BlazingBrother","MaskedNinja","CrimsonAvenger","CrimsonMoon","PinkBrawler")
    for n,k in (("_n1",H[:3]),("_n2",H[3:])): cv2.imwrite(D+n+".jpg",np.vstack([rows(x) for x in k]))
    im=[]
    a=cv2.imread(D+"CrimsonMoon.png")
    q=np.concatenate([np.load(D+n+".npz")["f"] for n in ("CrimsonMoon_Gunbai","CrimsonMoon_GunbaiMoon")]); uv=q[...,3:].mean(1); c=a[(uv[:,1]*1024).astype(int),(uv[:,0]*1024).astype(int)].astype(float)
    B=np.stack([V([-1.,0,0]),W,N]); t=q[...,:3]@B.T*2.6; cv2.imwrite(D+"_fan.jpg",np.hstack([paint(t,c,y) for y in (0,180,60)]))
