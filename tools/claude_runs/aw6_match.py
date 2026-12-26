"""aw6_match.py <hero> [keys] [seconds to wait before the last count] : a real solo raid with this Wave 5 hero at A6. Films it (awakening_wave5/film), counts the awakening's
parts before and after (left over = more than his aura) and any Neon among them. About a minute."""
import os,sys,time,json,subprocess
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
H=sys.argv[1]; keys=sys.argv[2] if len(sys.argv)>2 else "QER"; rest=float(sys.argv[3]) if len(sys.argv)>3 else 0
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(60):
        if ("Client" in state())==on: return
        time.sleep(.3)
def lua(c,dm="Client",to=100): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to)).strip()
if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False)
m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio()
SRV='''local V=game.ServerScriptService.Server local BE=require(V.BreakoutEngine) local D=require(V.PlayerDataManager) local G=require(game.ReplicatedStorage.Shared.GameConfig) local new=BE.new local e
BE.new=function(...) e=new(...) return e end
local p=game.Players:GetPlayers()[1] or game.Players.PlayerAdded:Wait() local H="%s" local b=G.BannerById.Standard b.Odds={{Hero=G.HeroById[H],Chance=100}} b.PityRank=0
D.RollHero(p,"Standard",1) D.RollHero(p,"Standard",10) D.RollHero(p,"Standard",10) D.RollHero(p,"Standard",10) for i=1,6 do task.wait(.45) D.AwakenHero(p,H) end D.EquipHero(p,H)
print("AWM level",D.GetAwakenLevel(p,H)) workspace:SetAttribute("AwReady",true)
game:GetService("RunService").Heartbeat:Connect(function() if not e or not e.running then return end e.hearts=e.maxHearts or e.hearts local st=e.playerStates[p] if st then st.energy=100 end if e.bossAI then e.bossAI.nextAttackTimer=99 end
 local x=e:GetPrimaryBall(p) if x and not x.strike and x.z>27 then x.z=27 x.vz=-math.abs(x.vz) end end)
workspace:GetAttributeChangedSignal("AwHeal"):Connect(function() e.maxHearts=e.maxHearts or 5 e.hearts=e.maxHearts-1 require(game.ReplicatedStorage.Shared.HeroPowers).AddHealCharge(e,1e4,false) print("AWM healed",e.hearts,e.maxHearts) end)
local seen={} task.spawn(function() while true do task.wait(.1) if e then for _,k in e.balls do local a=k.part:GetAttribute("Awaken") if a and not seen[k.id] then seen[k.id]=true print("AWM ball",k.part:GetAttribute("Hero"),a,k.isClone) end end end end end)
'''.replace("%s",H)
print(lua('local s=Instance.new("Script") s.Name="AwMatch" s.Source=[=['+SRV+']=] s.Parent=game.ServerScriptService for i=1,80 do if workspace:GetAttribute("AwReady") then break end task.wait(.1) end return tostring(workspace:GetAttribute("AwReady"))',"Server"))
lua('game.ReplicatedStorage:WaitForChild("Remotes").QuickStartSolo:FireServer(1) task.wait(7.5)')
lua('''_G.AW={n=0,neon=0,frames=0,most=0} game:GetService("RunService").Heartbeat:Connect(function() local a=_G.AW a.frames+=1 local n=0 for _,q in workspace.ClientVFX:GetDescendants() do if q:IsA("BasePart") and q:GetAttribute("AwakenFX") then n+=1 if q.Material==Enum.Material.Neon then a.neon+=1 end end end a.most=math.max(a.most,n) a.n=n a.low=math.min(a.low or 1e9,n) end)
_G.Kinds={} game.ReplicatedStorage.Remotes.VFXEvent.OnClientEvent:Connect(function(k,d) if k=="Power" and (tostring(d.Kind):sub(1,2)=="aw" or d.Awake) then _G.Kinds[d.Kind]=(_G.Kinds[d.Kind] or 0)+1 end end)''')
wake_studio(); m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30)
low=lambda: lua("_G.AW.low=nil task.wait(1.2) return _G.AW.low")
before=low()
for k in keys:
    lua(f'game.ReplicatedStorage.Remotes.TriggerUltimate:FireServer("{k}")'); time.sleep({"Q":5.5,"E":5,"R":12 if H in("PolearmFighter","CurseTyrant") else 9}[k])
    if H=="SpottedSurgeon" and k=="E": lua('workspace:SetAttribute("AwHeal",true)',"Server"); time.sleep(1.5)
time.sleep(rest)
print("aura parts before / after",before,low())
v=json.loads(T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=60)))["artifacts"]["video"]
out=R+"/tools/claude_runs/awakening_wave5/film/"; os.makedirs(out,exist_ok=True)
subprocess.run(["ffmpeg","-y","-v","error","-i",v,"-vf","fps=3,scale='min(1280,iw)':-2","-q:v","3",f"{out}m_{H}_%03d.jpg"])
subprocess.run(["ffmpeg","-y","-v","error","-i",f"{out}m_{H}_%03d.jpg","-vf","scale=240:-2,tile=8x14","-frames:v","1",f"{out}m_{H}-sheet.jpg"])
print("parts/neon",lua('return game.HttpService:JSONEncode(_G.AW).." "..game.HttpService:JSONEncode(_G.Kinds)'))
con=T(m.tool("get_console_output")); print([l[:120] for l in con.splitlines() if "AWM" in l][:5])
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[mimic]","[skillshow]")
E=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and "PlayerModule" not in l and not any(x in l.lower() for x in("asset content","403","contentid","meshcontentprovider"))]
print("script errors",len(E)); [print("  ",l[:260]) for l in E[:8]]
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
