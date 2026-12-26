"""hf_scene.py <tag> start|stop|<Hero>... - เล่นคัตซีน R ของฮีโร่แต่ละตัวในแมตช์ทดสอบ (สโตร์จำลอง) แล้ววัดว่าผม/Cap หลุดจากหัวไหม
start = ใส่ mock แล้วกด Play, stop = หยุด Play แล้วคืน PlayerDataManager"""
import cs_push; from hf_lib import *; from review_hero_v2_wake import wake_studio
tag,what=sys.argv[1],sys.argv[2:]; m=studio(); O=RAW+"scene_"+tag+"/"; os.makedirs(O,exist_ok=True)
state=lambda:T(m.tool("get_studio_state",timeout=20))
def wait(on):
    for _ in range(80):
        if ("Client" in state())==on: return
        time.sleep(.3)
def run(c,dm="Client",to=40): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to)).strip()
SAVE='{Coins=1,UnlockedHeroes={"SilverAssassin","FlameChef"},EquippedHero="SilverAssassin",StarterGiftV1=true}'
WATCH='''if _G.HF then _G.HF:Disconnect() end _G.LOG={} _G.NOW="" _G.T0=0
_G.HF=game:GetService("RunService").Heartbeat:Connect(function() _G.K=(_G.K or 0)+1 if _G.NOW=="" or _G.K%2==0 then return end local t=os.clock()-_G.T0
 for _,mo in workspace.ClientVFX:GetChildren() do local b=(mo.Name=="OrbHero" or mo:FindFirstChild("EyesOpen")) and mo:FindFirstChild("Body")
  if b and b.Position.Y>-40 then for _,n in {"Hair","HairL","Cap","CapL","Hat","Trim"} do local h=mo:FindFirstChild(n) if h then
   local l=b.CFrame:ToObjectSpace(h.CFrame) local B=b.Size local o,s=l.Position/B,h.Size/B local _,a=l.Rotation:ToAxisAngle()
   local L=_G.LOG[_G.NOW] if not L then L={} _G.LOG[_G.NOW]=L end local key=(mo.Name=="OrbHero" and "" or mo.Name..":")..n local q=L[key] if not q then q={} L[key]=q end
   local f=function(x) return math.round(x*1000)/1000 end
   table.insert(q,{f(t),f(o.X),f(o.Y),f(o.Z),f(s.X),f(s.Y),f(s.Z),f(a),h.Transparency<.5 and 1 or 0,b.Transparency<.5 and 1 or 0}) end end end end end) return "watching"'''
FIRE='''local id="%s" local G=require(game.ReplicatedStorage.Shared.GameConfig) local h=G.HeroById[id] local pl=game.Players:GetPlayers()[1] local b for _,p in workspace.World.Arena.Balls:GetChildren() do if p.Name:match("^Primary") then b=p end end if not b then return "NOBALL" end
local s for _,x in h.Skills or {} do if type(x)=="table" and x.Key=="R" then s=x end end if not s then return "NOSKILL" end workspace:SetAttribute("HFFreeze",(s.CastTime or 3)+.3) local A=G.ARENA_ORIGIN
game.ReplicatedStorage.Remotes.CutsceneEvent:FireClient(pl,{HeroId=id,HeroName=h.Name,SkillKey="R",SkillId=s.Id,Behavior=s.Behavior,Name=s.Name,Kanji=s.Kanji,Duration=s.CastTime,HitAt=s.HitAt or s.CastTime,RadiusMult=s.RadiusMult,BallId=b:GetAttribute("BallId"),BallPosition=Vector3.new(A.X,A.Y+2.85,A.Z+6),AimPosition=A+Vector3.new(0,0,-15),BossPosition=G.Boss.ShadowShogun.Position,Color=s.Color or h.Color,SecondaryColor=h.SecondaryColor,PlayerName=pl.Name,UserId=pl.UserId,Chain=0}) return tostring(s.CastTime)'''
HOLD="""local E=require(game.ServerScriptService:FindFirstChild("BreakoutEngine",true)) local old=E.IsFrozen local last=0
E.IsFrozen=function(self) local n=workspace:GetAttribute("HFFreeze") or 0 if n>0 then workspace:SetAttribute("HFFreeze",0) self:FreezeForCutscene(n) end return old(self) end workspace:SetAttribute("HFHold",true)"""
def hold(): return run('local s=Instance.new("Script") s.Name="HFHold" s.Source=[==['+HOLD+']==] s.Parent=game.ServerScriptService task.wait(1) return tostring(workspace:GetAttribute("HFHold"))',"Server")
PRE='local t={} for _,x in game.ReplicatedStorage.Kit:GetDescendants() do if x:IsA("MeshPart") then table.insert(t,x) end end local d=false task.spawn(function() game:GetService("ContentProvider"):PreloadAsync(t) d=true end) local a=os.clock() while not d and os.clock()-a<25 do task.wait(.2) end return #t.." preload "..tostring(d)'
def arena():
    for _ in range(12):
        if run('for _,p in workspace.World.Arena.Balls:GetChildren() do if p.Name:match("^Primary") then return "ball" end end return "no"')=="ball": return True
        run('game.ReplicatedStorage.Remotes.QuickStartSolo:FireServer(1) return 1'); time.sleep(1.6)
    return False
if what==["start"]:
    cs_push.mock(m,SAVE); m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio(); time.sleep(5); print("hold",hold()); print(run(PRE)); print(run(WATCH)); print("arena",arena())
elif what==["stop"]:
    m.tool("start_stop_play",{"is_start":False},timeout=60); wait(False); cs_push.push(m,["PlayerDataManager"])
else:
    m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30); v0=time.time(); marks={}
    for h in what:
        if not arena(): print("no arena",h); continue
        run(f'_G.NOW="{h}" _G.T0=os.clock() _G.LOG["{h}"]=nil return 1'); marks[h]=time.time()-v0; r=run(FIRE%h,"Server")
        try: time.sleep(float(r)+.35)
        except ValueError: print(h,r[:200])
    run('_G.NOW="" return 1'); v=T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=90))
    n=int(run('_G.S=game.HttpService:JSONEncode(_G.LOG) _G.LOG={} return #_G.S')); log=json.loads("".join(run(f'return _G.S:sub({i+1},{i+90000})') for i in range(0,n,90000))); vid=json.loads(v)["artifacts"]["video"] if "artifacts" in v else v[:200]
    json.dump({"marks":marks,"video":vid,"log":{h:log.get(h) for h in what}},open(O+what[0]+".json","w"),indent=1)
    import statistics as S
    for h in what:
        for k,q in sorted((log.get(h) or {}).items()):
            q=[r for r in q if r[0]>.25]
            if len(q)<5: continue
            md=[S.median(r[i] for r in q) for i in range(8)]; off=max(q,key=lambda r:sum((r[i]-md[i])**2 for i in (1,2,3))); gr=max(q,key=lambda r:max(abs(r[i]/md[i]-1) for i in (4,5,6))); O_=sum((off[i]-md[i])**2 for i in (1,2,3))**.5; G_=max(abs(gr[i]/md[i]-1) for i in (4,5,6)); A_=max(q,key=lambda r:abs(r[7]-md[7])); al=[r[0] for r in q if r[8] and not r[9]]; bd=[r[0] for r in q if r[9] and not r[8]]
            if O_>.06 or G_>.08 or abs(A_[7]-md[7])>.35 or len(al)>1 or len(bd)>1: print(f"{h} {k} off {O_:.2f}@{off[0]:.1f} grow {G_:.2f}@{gr[0]:.1f} rot {A_[7]-md[7]:.2f}@{A_[0]:.1f} alone {len(al)}{al[:1]} bald {len(bd)}{bd[:1]}")
    print("done",vid,len(what)); con=T(m.tool("get_console_output",timeout=20)); print([l[:200] for l in con.splitlines() if "SkillShow]" in l or "attempt to" in l][:6])
m.close()
