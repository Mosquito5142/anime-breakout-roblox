"""orig_b6_left.py - per hero: equip, fresh round, R until its cutscene really starts, wait for the end, list what is left in the effect folder and workspace"""
import os,sys,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp'); import mcp_helper
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
lua=lambda c,d="Client":T(m.tool("execute_luau",{"datamodel_type":d,"code":c},timeout=60))
m.tool("start_stop_play",{"is_start":True},60)
for _ in range(40):
    if "Client" in T(m.tool("get_studio_state")): break
    time.sleep(.4)
time.sleep(4)
C='''local FX=require(game.Players.LocalPlayer.PlayerScripts.Client.FX) local Re=game.ReplicatedStorage.Remotes
local function watch(sec,fn) local born={} local cs={} for _,w in {FX.Folder,workspace,workspace.CurrentCamera} do cs[#cs+1]=w.ChildAdded:Connect(function(q) born[#born+1]=q end) end if fn then fn() end task.wait(sec) for _,x in cs do x:Disconnect() end return born end
local function left(born) local n,o={},{} for _,q in born do if q.Parent then n[q.Name]=(n[q.Name] or 0)+1 end end for k,v in n do o[#o+1]=k.." "..v end return #born.." made, still there: "..(#o>0 and table.concat(o,", ") or "none") end
'''
# parts made while R runs (6.5 s) that still exist 9 s later; the control is the same window with no skill
for h in sys.argv[1:]:
    for go in range(3):
        out=lua(C+'''local n=0 local k=Re.CutsceneEvent.OnClientEvent:Connect(function() n+=1 end)
Re.EquipHero:InvokeServer("%s") task.wait(.5) Re.QuickStartSolo:FireServer(1) task.wait(4) local idle=watch(3) Re.TestEnergy:FireServer(true) task.wait(.3)
local t=0 local r=watch(6.5,function() for i=1,24 do t=i Re.TriggerUltimate:FireServer("R") task.wait(.25) if n>0 then break end end end) k:Disconnect() task.wait(9) local log={} local t0=os.clock()
for _,q in r do if q.Parent then log[#log+1]=q:GetFullName().." "..q.ClassName.." T="..(q:IsA("BasePart") and math.round(q.Transparency*100)/100 or -1) end end
local first=left(r) task.wait(6) local later=left(r)
return "R played "..n.." | 9s: "..first.." | 15s: "..later.." | "..table.concat(log,"; ")'''%h)
        print(h,out,flush=True)
        if 'R played 1' in out: break
e=[l for l in T(m.tool("get_console_output")).splitlines() if any(b in l.lower() for b in("error","exception","stack begin","attempt to","invalid argument","infinite yield")) and not any(x in l.lower() for x in("datastore","asset content","403"))]
print("errors",len(e),e[:5]); m.tool("start_stop_play",{"is_start":False},40); m.close()
