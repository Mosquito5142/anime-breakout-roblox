"""rq_live.py [level] : the real key, E right after Q, the copied Q, the practice street; nothing may be left"""
from rq_lib import *
LEFT='''local n,skins,neon,neonIn=0,0,0,"" for _,d in workspace.ClientVFX:GetDescendants() do if d.Name=="SteamPaint" or d.Name:match("^Joint") then n+=1 end if d:IsA("SurfaceAppearance") and d.Parent.Name~="SteamWarm" then skins+=1 end end
local hat,body="none","" for _,m in workspace.ClientVFX:GetChildren() do if m.Name=="OrbHero" and m:FindFirstChild("Hat") and m.Hat.Size.X>1 then hat="hat "..m.Hat.Transparency.." arm "..m.ArmR.Color:ToHex() end end
return n.." paint parts, "..skins.." pink skins, "..hat..", ClientVFX children "..#workspace.ClientVFX:GetChildren()'''
WATCH='''local bad,seen,peak=0,{},0 _G.rq=workspace.ClientVFX.DescendantAdded:Connect(function(d) if d:FindFirstAncestor("SteamPaint") then peak+=1 task.defer(function() if d:IsA("BasePart") and d.Material==Enum.Material.Neon then bad+=1 end end) end end) _G.rqs=function() return peak.." steam parts made, "..bad.." neon" end return 1'''
r=Run(); r.play({'full':'''while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) b.x,b.z,b.vx,b.vz=4,18,4,-20 st.energy=100 st.awakenLevel=x b.part:SetAttribute("Awaken",x) return b.transformBehavior''',
 'mode':'local b=e:GetPrimaryBall(p) return b and tostring(b.transformBehavior).." energy "..math.floor(st.energy).." hearts "..e.hearts',
 'copy':'''while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local G=require(game.ReplicatedStorage.Shared.GameConfig) local b=e:GetPrimaryBall(p) st.heroId,st.hero="HauntedSwordsman",G.HeroById.HauntedSwordsman b.part:SetAttribute("Hero","HauntedSwordsman") b.x,b.z=4,18 task.wait(.3)
 local sk=table.clone(G.HeroById.RubberCaptain.Skills.Q) sk.Mimic=true e:PlayScene(p,sk,b,1,G.HeroById.RubberCaptain) task.wait(3.3) local mid=b.transformBehavior task.wait(4.5) return tostring(mid).." -> "..tostring(b.transformBehavior)'''}); print("match",r.start())
key=lambda k: r.m.tool("user_keyboard_input",{"datamodel_type":"Client","actions":[{"action":"keyPress","key_code":k}]},timeout=20)
try:
    lv=int(sys.argv[1]) if len(sys.argv)>1 else 6
    r.lua(WATCH); print("before",r.lua(LEFT))
    r.srv('full',lv); key("Q"); time.sleep(3.1); print("after key Q",r.srv('mode')); print("during",r.lua(LEFT)); time.sleep(5.2); print("ended",r.srv('mode'),"|",r.lua(LEFT))
    r.srv('full',lv); key("Q"); time.sleep(3.1); r.srv('full',lv); key("E"); time.sleep(4); print("Q then E",r.srv('mode'),"|",r.lua(LEFT)); time.sleep(4.5)
    print("copied",r.srv('copy'),"|",r.lua(LEFT)); print(r.lua('return _G.rqs()'))
    r.lua('game.ReplicatedStorage.Remotes.LeaveMatch:FireServer() task.wait(3) return 1')
    c=lambda *a: r.lua('return tostring(game.ReplicatedStorage.RqClient:Invoke('+",".join(json.dumps(x) for x in a)+'))')
    print("practice",c("open","RubberCaptain",lv),c("cast","Q")); time.sleep(3.3); print(c("info")); r.shot("_practice"); time.sleep(3.6); print(c("info"),"|",r.lua(LEFT)); print("close",c("close"))
    r.errors()
finally: r.close()
