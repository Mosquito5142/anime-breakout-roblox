"""hf_lib.py - งาน HairFix: เวทีถ่ายฮีโร่ใน Edit ล้วน (ไม่กด Play ไม่แตะเซฟ)
โคลนโมดูลภาพไปไว้ที่ ServerStorage.__HF ชั่วคราว ต้องเรียก clean() ทุกครั้งก่อน save"""
import os,sys,io,json,base64,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from PIL import Image,ImageDraw,ImageFont
T=mcp_helper.text_of
RAW=R+"/tools/claude_runs/hairfix_raw/"; OUT=R+"/tools/claude_runs/hairfix_sheets/"
HEROES="RubberCaptain TriplePirate FlameChef BlazingBrother CrimsonCaptain SpottedSurgeon MaskedNinja CrimsonAvenger FoxRascal CrimsonMoon BlindfoldMage PinkBrawler ShadowSummoner CurseTyrant HauntedSwordsman PolearmFighter GreenHeir BlastHothead FrostfireProdigy GoldenChampion CheckeredBlade SleepyThunder OrangeFighter RoyalPrince AntiMagicBoy WindProdigy StarDelinquent GoldenNightLord OrangeReaper SnowMaiden SpinningCaptain WallBreaker SpikyAngler SilverAssassin ShadowSovereign GoldenDancer".split()
def studio():
    m=mcp_helper.MCP(); m.init(); return m
def lua(m,c,to=25): return T(m.tool("execute_luau",{"datamodel_type":"Edit","code":c},timeout=to))
def esc(s): return "[=======["+"\n"+s+"]=======]"
def setup(m,src=None):
    """src = เนื้อ OrbHero ที่จะใช้ถ่าย (ไม่ใส่ = ตัวที่อยู่ใน Studio)"""
    lua(m,'local o=game.ServerStorage:FindFirstChild("__HF") if o then o:Destroy() end local f=Instance.new("Folder") f.Name="__HF" f.Archivable=false for _,s in game.StarterPlayer.StarterPlayerScripts.Client:GetChildren() do if s:IsA("ModuleScript") then s:Clone().Parent=f end end f.FX.Source=[[local FX={} FX.FLIP=CFrame.Angles(0,math.pi,0) local f=Instance.new("Folder") f.Name="__HFVfx" f.Archivable=false f.Parent=workspace FX.Folder=f FX.Rng=Random.new() return FX]] f.Parent=game.ServerStorage local w=workspace:FindFirstChild("__HFStage") if w then w:Destroy() end return "ok"')
    if src: print(lua(m,f'game.ServerStorage.__HF.OrbHero.Source={esc(src)} return "src"'))
def clean(m): print("clean",lua(m,'for _,n in {"__HFStage","__HFVfx"} do local o=workspace:FindFirstChild(n) if o then o:Destroy() end end local o=game.ServerStorage:FindFirstChild("__HF") if o then o:Destroy() end workspace.CurrentCamera.FieldOfView=70 return "ok"'))
def stand(m,items,gap=6.5,lean=0,scale=2,hide=()):
    """items=[(form,yaw)] เรียงซ้ายไปขวาในสายตากล้องที่อยู่ฝั่ง +Z"""
    l=",".join('{"%s",%f}'%i for i in items); h=",".join('["%s"]=true'%x for x in hide)
    return lua(m,'''local O=require(game.ServerStorage.__HF.OrbHero) local old=workspace:FindFirstChild("__HFStage") if old then old:Destroy() end
local S=Instance.new("Model") S.Name="__HFStage" S.Archivable=false S.Parent=workspace local at=Vector3.new(0,900,0)
local function box(s,c) local p=Instance.new("Part") p.Anchored=true p.Size=s p.CFrame=CFrame.new(at+c) p.Color=Color3.fromHex("8A93A6") p.Material=Enum.Material.SmoothPlastic p.Parent=S end
box(Vector3.new(140,1,140),Vector3.new(0,-.5,0)) local L={%s} local H={%s} local n=0
for i,q in L do local r=O.new(q[1]) local p=r.pose p.scale=%f p.cf=CFrame.new(at+Vector3.new((i-(#L+1)/2)*%f,O.STAND*%f,0))*CFrame.Angles(0,q[2],0)*CFrame.Angles(%f,0,0) r:Render()
 for k in H do if r.parts[k] then r.parts[k].part.Transparency=1 end end r.model.Parent=S n+=1 end return n'''%(l,h,scale,gap,scale,lean))
def shot(m,pos,look,fov=20,wait=.8):
    lua(m,f'workspace.CurrentCamera.FieldOfView={fov} return 1'); time.sleep(wait)
    r=m.tool("screen_capture",{"datamodel_type":"Edit","capture_id":"hf","camera_position":pos,"look_at_position":look},timeout=40)
    g=[c for c in r["result"]["content"] if c.get("type")=="image"]
    if not g: raise RuntimeError(T(r)[:400])
    return Image.open(io.BytesIO(base64.b64decode(g[0]["data"]))).convert("RGB")
_P="ClockTime GeographicLatitude Ambient OutdoorAmbient Brightness ExposureCompensation ColorShift_Top ColorShift_Bottom FogEnd FogStart GlobalShadows EnvironmentDiffuseScale EnvironmentSpecularScale".split()
def light(m):
    """แสงกลางๆ ชั่วคราว เก็บค่าเดิมลง hairfix_raw/lighting.json ก่อน (ครั้งแรกครั้งเดียว)"""
    f=RAW+"lighting.json"
    if not os.path.exists(f):
        s=lua(m,'local L=game.Lighting local o={p={},e={}} for _,k in {%s} do local v=(L::any)[k] o.p[k]=typeof(v)=="Color3" and {v.R,v.G,v.B} or v end for _,e in L:GetChildren() do if e:IsA("PostEffect") then o.e[e.Name]=e.Enabled elseif e:IsA("Atmosphere") then o.e["ATM"]=e.Density o.haze=e.Haze end end return game.HttpService:JSONEncode(o)'%",".join('"%s"'%k for k in _P)); json.loads(s); open(f,"w").write(s); print("lighting saved",s)
    return lua(m,'''local L=game.Lighting L.ClockTime=11 L.GeographicLatitude=20 L.Ambient=Color3.fromRGB(150,150,155) L.OutdoorAmbient=Color3.fromRGB(150,150,155) L.Brightness=1.6 L.ExposureCompensation=0 L.ColorShift_Top=Color3.new() L.ColorShift_Bottom=Color3.new() L.FogEnd=1e5 for _,e in L:GetChildren() do if e:IsA("PostEffect") then e.Enabled=false elseif e:IsA("Atmosphere") then e.Density=0 e.Haze=0 end end return "lit"''')
def unlight(m):
    f=RAW+"lighting.json"
    if not os.path.exists(f): return
    s=open(f).read()
    print(lua(m,'local o=game.HttpService:JSONDecode(%s) local L=game.Lighting for k,v in o.p do (L::any)[k]=type(v)=="table" and Color3.new(v[1],v[2],v[3]) or v end for _,e in L:GetChildren() do if e:IsA("PostEffect") then e.Enabled=o.e[e.Name] elseif e:IsA("Atmosphere") then e.Density=o.e.ATM e.Haze=o.haze end end return "lighting restored"'%esc(s)))
import math
D=110
TOP=([0,903.3+D*.788,D*.616],[0,903.3,0])      # มุมกล้องแมตช์จริง (0,64,55)->(0,0,5)
LOBBY=([0,903.3+D*.10,D],[0,903.1,0])
VIEWS={"away":(0,TOP),"toward":(math.pi,TOP),"front":(math.pi,LOBBY),"q":(math.pi+.75,LOBBY)}
def tiles(im,n,gap=6.5,fov=6.2):
    k=im.height/(2*D*math.tan(math.radians(fov/2))); w=int(gap*k); c=im.width/2
    return [im.crop((int(c+(i-n/2)*gap*k),0,int(c+(i-n/2)*gap*k)+w,im.height)) for i in range(n)]
def capture(m,forms,tag,views=("away","toward","front","q"),per=6,warm=1.1):
    """ถ่ายทุกมุม เก็บไฟล์ละฮีโร่ hairfix_raw/<form>_<view>_<tag>.png"""
    for a in range(0,len(forms),per):
        g=forms[a:a+per]
        for v in views:
            yaw,(p,l)=VIEWS[v]; stand(m,[(h,yaw) for h in g]); im=shot(m,p,l,6.2,warm if v==views[0] else .5)
            for h,t in zip(g,tiles(im,len(g))): t.save(f"{RAW}{h}_{v}_{tag}.png")
        print(a,flush=True)
F=ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf",22)
def sheet(rows,path,heads=None,labw=250,size=300):
    """rows=[(ชื่อ,[ไฟล์รูป...])]"""
    n=len(rows[0][1]); top=40 if heads else 0; o=Image.new("RGB",(labw+n*size,top+len(rows)*size),"white"); d=ImageDraw.Draw(o)
    for i,h in enumerate(heads or []): d.text((labw+i*size+8,8),h,fill="black",font=F)
    for r,(t,fs) in enumerate(rows):
        d.multiline_text((8,top+r*size+size//2-30),t,fill="black",font=F)
        for i,f in enumerate(fs):
            im=Image.open(f); s=min(size/im.width,size/im.height); im=im.resize((int(im.width*s),int(im.height*s)),3); o.paste(im,(labw+i*size+(size-im.width)//2,top+r*size+(size-im.height)//2))
        d.line((0,top+r*size,o.width,top+r*size),fill="black")
    o.save(path); print(path)
def match_scale(m,forms,yaw=0):
    """ขนาดจริงในแมตช์: กล้อง (0,64,55) FOV 60 ตัวละ scale 2 คืนรูปครอปแถวละ 12 ตัว"""
    lua(m,'return 1'); o=[]
    for a in range(0,len(forms),12):
        stand(m,[(h,yaw) for h in forms[a:a+12]],gap=6); im=shot(m,[0,964,50],[0,900,0],60,1.0); w,h=im.size; k=h/(2*81.2*math.tan(math.radians(30))); o.append(im.crop((int(w/2-36.5*k),int(h/2-7*k),int(w/2+36.5*k),int(h/2+4*k))))
    r=Image.new("RGB",(o[0].width,sum(x.height for x in o))); y=0
    for x in o: r.paste(x,(0,y)); y+=x.height
    return r
