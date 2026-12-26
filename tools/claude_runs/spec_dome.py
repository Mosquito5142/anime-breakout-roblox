"""spec_dome.py : Surgeon in a real solo raid. The dome on screen against the server's own clock, alone and across
cutscenes; the heal gauge's numbers; pictures of the HUD. Nothing is saved: hero is equipped as sg_play.py does."""
from spec_lib import *
H=R+'/tools/claude_runs/'; q=lambda s:"[=====["+s+"]=====]"
srv=lambda w,v="nil": json.loads(lua(f'return game.HttpService:JSONEncode(game.ServerScriptService.Server.SpecLive:Invoke("{w}",{v}))',"Server"))
P='local Re=game.ReplicatedStorage.Remotes '
def cast(k): return lua(P+f'local n=_G.N Re.TestEnergy:FireServer(true) for i=1,60 do Re.TriggerUltimate:FireServer("{k}") for _=1,5 do task.wait(.05) if _G.N>n then return "cast {k}" end end end return "NO {k}"')
def sync(name):
    for _ in range(60):
        if srv("log")[-1][1]==0: break
        time.sleep(.3)
    time.sleep(.6); s=srv("log"); c=json.loads(lua('return game.HttpService:JSONEncode(game.ReplicatedStorage.SpecSeen:Invoke())'))
    t0,end=s[0][0],s[-1][0]; vis=[f for f in c if f[1]]
    froz=sum(b[0]-a[0] for a,b in zip(s,s[1:]) if a[2])
    # frames in which it should have been seen: dome on the server, no scene on screen (0.25 s allowed for the first state to arrive)
    miss=[f for f in c if t0+.25<f[0]<end-.12 and not f[1] and not f[2]]
    late=[f for f in vis if f[0]>end+.2]; last=max(f[0] for f in vis)
    scenes=sum(1 for f in c if f[2] and t0<f[0]<end); inscene=sum(1 for f in vis if f[2])
    ck(f"{name}: stands {end-t0:.2f} s of real time ({froz:.2f} s of it held by scenes), first seen +{vis[0][0]-t0:.2f} s, gone {last-end:+.2f} s from the server's end",not late and abs(last-end)<.25,late[:2])
    flips=[f[0]-end for f,b in zip(c,c[1:]) if f[1] and b[1] and f[3] and b[3] and f[3]!=b[3]]
    ck(f"{name}: warning pulse {len(flips)} changes, first {min(flips,default=0):+.2f} s before the end",len(flips)>=6 and -1.75<min(flips),[round(f,2) for f in flips]); ck(f"{name}: never missing outside a cutscene ({len(vis)} frames seen, {scenes} scene frames)",not miss,[round(f[0]-t0,2) for f in miss][:20]); ck(f"{name}: not in a cutscene's picture",inscene<=2,inscene)
def fresh(): srv("clear"); lua('game.ReplicatedStorage.SpecSeen:Invoke("clear") return 1')
back=lambda: lua('for i=1,300 do local l=game.ReplicatedStorage.SpecSeen:Invoke() if #l>0 and not l[#l][3] and l[#l][2] then break end task.wait(.03) end task.wait(.25)')
def left(target): # returns once the server's dome has that much left
    lua(f'local d=game.ServerScriptService.Server.SpecLive for i=1,400 do local l=d:Invoke("log") if #l>0 and l[#l][2]<={target} then break end task.wait(.03) end',"Server")
ed=lambda c: lua(c,"Edit"); CLEAN='local s=game.StarterPlayer.StarterPlayerScripts:FindFirstChild("SpecProbeTemp") if s then s:Destroy() end '
if "Client" in state(): stop()
ed(CLEAN+f'local s=Instance.new("LocalScript") s.Name="SpecProbeTemp" s.Source={q(open(H+"spec_probe.luau",encoding="utf-8").read())} s.Parent=game.StarterPlayer.StarterPlayerScripts')
part=sys.argv[1:] or ["dome","heal"]
start()
try:
    lua(f'local s=Instance.new("Script") s.Name="SpecHook" s.Source={q(open(H+"spec_live.luau",encoding="utf-8").read())} s.Parent=game.ServerScriptService game.ServerScriptService.Server:WaitForChild("SpecLive",8)',"Server")
    print(lua(P+'''_G.N=0 Re.CutsceneEvent.OnClientEvent:Connect(function() _G.N+=1 end)
local r=Re.EquipHero:InvokeServer("SpottedSurgeon") task.wait(.4) Re.QuickStartSolo:FireServer(1) task.wait(6.5) return "equip "..tostring(r and r.Success).." "''')[:300])
    print(srv("state")); shot("hud_before")
    if 'dome' in part or 'warn' in part:
        fresh(); print(cast("E")); left(4.6); shot("dome_1_mid"); left(1.1); shot("dome_2_near_end"); left(0); time.sleep(.45); shot("dome_3_gone"); sync("E alone")
        if "dome" in part:
            time.sleep(1); fresh(); print(cast("E")); left(7); print(cast("Q")); back(); shot("dome_after_Q"); print(cast("R")); back(); shot("dome_after_R"); sync("E, then Q and R")
            time.sleep(1); fresh(); print(cast("R")); print(cast("E")); sync("R's own dome, then E")
    if 'heal' in part:
        r=srv("stack"); print(r)
        ck("one dome and four domes charge the same (x1.6)",r["one"]==r["four"]==16 and r["none"]==10,r); ck("a heart costs 240 alone, 510 for four; +35% each",(r["solo"],r["team4"],r["solo1"],r["solo2"])==(240,510,324,408),r)
        ck("18 s in which nothing charges, then it does",abs(r["lock"]-18)<.05 and r["inLock"]==0 and r["afterLock"]==100,r); ck("the next heart waits for its cooldown, gauge stays full",r["heartsAfter"]==2 and r["heartsSecond"]==2 and r["ready"],r)
        srv("hearts",2); srv("charge",.64); srv("combo",12); time.sleep(.35); shot("hud_1_combo12")
        srv("combo",27); time.sleep(.35); shot("hud_2_combo27"); srv("combo",56); srv("charge",.93); time.sleep(.35); shot("hud_3_combo56")
        srv("hearts",1); srv("heal"); time.sleep(.25); shot("hud_4_healed"); time.sleep(1.5); shot("hud_5_resting"); print(srv("state"))
    e=errors(); ck("0 console errors",not e,e[:5])
finally: stop(); print('probe left:',ed(CLEAN+'return tostring(game.StarterPlayer.StarterPlayerScripts:FindFirstChild("SpecProbeTemp"))')); m.close()
import spec_lib; print("FAILS",spec_lib.fails)
