"""Playtest driver for HauntedSwordsman. usage: play_haunted.py <tag> <step> ...   step = Q|E|R:<seconds to wait>. Play mode must be running."""
import os,sys,time,json,subprocess
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
tag=sys.argv[1]; steps=[s.split(':') for s in sys.argv[2:]]
out=f"{R}/tools/claude_runs/frames_HauntedSwordsman_{tag}"; os.makedirs(out,exist_ok=True)
m=mcp_helper.MCP(); m.init()
def lua(c,dm="Client"): return mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=60))
print(lua('''local Re=game.ReplicatedStorage.Remotes
if not workspace:GetAttribute("HLog") then workspace:SetAttribute("HLog",true)
Re.VFXEvent.OnClientEvent:Connect(function(k,d) if k~="Power" or type(d)~="table" then return end local n=d.Kind
 if n=="copycast" then print(("[H] %.2f COPY %s %s sword=%s"):format(os.clock(),d.SkillId,d.SkillKey,tostring(d.Sword)))
 elseif n=="sworddomain" then print(("[H] %.2f DOMAIN %s new=%d alive=%s"):format(os.clock(),d.Op,d.Swords and #d.Swords or 0,tostring(d.Alive)))
 elseif n=="swordbreak" then print(("[H] %.2f BREAK full=%s pending=%d alive=%d"):format(os.clock(),tostring(d.Full),d.Pending,d.Alive))
 elseif n=="cursebeam" or n=="guardian" or n=="guardslap" then print(("[H] %.2f %s"):format(os.clock(),n)) end end)
local r=Re.EquipHero:InvokeServer("HauntedSwordsman") task.wait(.4) Re.QuickStartSolo:FireServer(1) task.wait(1.5) Re.TestEnergy:FireServer(true) task.wait(5) return "equip "..tostring(r.Success) end
Re.TestEnergy:FireServer(true) return "running"'''))
t0=time.time(); print(mcp_helper.text_of(m.tool("video_capture",{"datamodel_type":"Client","is_start":True}))[:200]); marks=[]
base=time.time()
for k,w in steps:
    marks.append((k,time.time()-base))
    if k=="ALL": # needs the test hook: every sword breaks on the ball at once
        lua('workspace:SetAttribute("AllSwords",true)',"Server"); time.sleep(float(w)); continue
    if k=="Z": # another hero's zone over the domain, picture only
        lua('game.ReplicatedStorage.Remotes.VFXEvent:FireAllClients("Power",{Kind="piercezone",Position=Vector3.new(6,2,2),Color=Color3.fromHex("8FD3FF"),Radius=16,Duration=3})',"Server"); time.sleep(float(w)); continue
    lua(f'game.ReplicatedStorage.Remotes.TriggerUltimate:FireServer("{k}")' if k!="E" and k!="Q" and k!="R" else f'local R=game.ReplicatedStorage.Remotes local ok=false local c c=R.CutsceneEvent.OnClientEvent:Connect(function() ok=true end) for i=1,14 do R.TriggerUltimate:FireServer("{k}") task.wait(.25) if ok then break end end c:Disconnect() return tostring(ok)'); time.sleep(float(w))
v=mcp_helper.text_of(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=90)); print(v[:400])
vid=json.loads(v)["artifacts"]["video"]
json.dump({"video":vid,"marks":marks},open(out+"/info.json","w")); print(marks)
con=mcp_helper.text_of(m.tool("get_console_output"))
print("\n".join(l for l in con.splitlines() if "[H]" in l or "[Mimic]" in l or "[SkillShow]" in l or "rror" in l or "attempt" in l)[-6000:])
m.close()
