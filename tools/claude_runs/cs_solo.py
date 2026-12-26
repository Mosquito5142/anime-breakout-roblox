"""cs_solo.py : เล่นคนเดียวต้องเหมือนเดิม แล้วเซิร์ฟเวอร์เพิ่มไม้จำลองของเพื่อนเพื่อดูสีเทาที่กราฟิกปกติ"""
import sys,time; sys.argv=["x","none"]
import base64,cs_push
from cs_push import R,mcp_helper
from review_hero_v2_wake import wake_studio
O=R+'/tools/claude_runs/coop_starter/'; m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
lua=lambda c,dm="Client": T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=60)).strip()
def shot(n):
    for c in m.tool("screen_capture",{"datamodel_type":"Client","capture_id":n},timeout=40)["result"]["content"]:
        if c.get("type")=="image": open(O+n+".jpg","wb").write(base64.b64decode(c["data"]))
S='local P=game.Players.LocalPlayer local b=workspace.ClientVFX.LocalPaddle.Bar local o={"bar tex="..b.TextureID.." glow=#"..b.Glow.Color:ToHex().." tr="..b.Transparency.." outline="..tostring(b:FindFirstChild("SelfPaddleHighlight")~=nil)} for _,c in workspace.World.Arena.Effects:GetChildren() do if c.Name:find("EnergyPaddle_") then o[#o+1]=c.Name.." tex="..c.TextureID.." #"..c.Color:ToHex().." glow #"..c.Glow.Color:ToHex().." tr="..string.format("%.2f",c.Transparency) end end for _,d in workspace:GetDescendants() do if d.Name=="SelfPaddleMarker" then o[#o+1]="MARKER!" end end return table.concat(o,"\\n   ")'
try:
    cs_push.mock(m,'{Coins=500,UnlockedHeroes={"FlameChef","TriplePirate"},EquippedHero="TriplePirate"}'); m.tool("start_stop_play",{"is_start":True},timeout=60); time.sleep(8); wake_studio()
    lua('game.Players.LocalPlayer.PlayerGui.StarterGift.Enabled=false game.ReplicatedStorage.Remotes.QuickStartSolo:FireServer(1) task.wait(9) return 1')
    print("solo:",lua(S)); shot("solo_unchanged")
    lua('local fx=workspace.World.Arena.Effects for _,c in fx:GetChildren() do if c.Name:find("EnergyPaddle_") then local d=c:Clone() d.Name="EnergyPaddle_-9" d.CFrame+=Vector3.new(14,0,0) d.Glow.CFrame+=Vector3.new(0,0,0) d.Parent=fx break end end return 1',"Server"); time.sleep(1)
    print("with a mate paddle:",lua(S)); shot("grey_paddle_normal_quality")
    lua('workspace.World.Arena.Effects["EnergyPaddle_-9"]:Destroy()',"Server"); lua('game.ReplicatedStorage.Remotes.LeaveMatch:FireServer() task.wait(3) return 1'); print("after leaving: popup",lua('local g=game.Players.LocalPlayer.PlayerGui return tostring(g.StarterGift.Enabled).." leave button "..tostring(g.MatchExitAndFocus.LeaveMatchBtn.Visible).." paddle "..tostring(workspace.ClientVFX:FindFirstChild("LocalPaddle"))'))
    con=T(m.tool("get_console_output",timeout=20)); bad=[l[:200] for l in con.splitlines() if any(b in l.lower() for b in ("error","attempt to","stack begin","infinite yield")) and "datetimelocale" not in l.lower()]; print("script errors",len(bad),bad[:5])
finally: m.tool("start_stop_play",{"is_start":False},timeout=60); time.sleep(3); cs_push.push(m,["PlayerDataManager"]); m.close()
