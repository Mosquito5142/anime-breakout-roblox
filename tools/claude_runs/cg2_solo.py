"""cg2_solo.py : เล่นคนเดียวต้องเหมือนเดิม: ฮีโร่ ไม้ ตัวผู้เล่น สีจริง ไม่จาง (สโตร์ในหน่วยความจำ)"""
import time,base64,cs_push
from cs_push import R,mcp_helper
from review_hero_v2_wake import wake_studio
O=R+'/tools/claude_runs/coop_grey2/'; m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
lua=lambda c,dm="Client": T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=60)).strip()
def shot(n):
    for c in m.tool("screen_capture",{"datamodel_type":"Client","capture_id":n},timeout=40)["result"]["content"]:
        if c.get("type")=="image": open(O+n+".jpg","wb").write(base64.b64decode(c["data"]))
S='''local P=game.Players.LocalPlayer local o={} local function look(n,m) local parts,tex,fade=0,0,0 for _,d in m:GetDescendants() do if d:IsA("BasePart") then parts+=1 fade=math.max(fade,d.LocalTransparencyModifier) if d:IsA("MeshPart") and d.TextureID~="" then tex+=1 end end end o[#o+1]=n..": "..parts.." parts, "..tex.." textures, fade "..fade end
for _,r in workspace.ClientVFX:GetChildren() do if r.Name=="OrbHero" and r.Body.Size.X>1 then look("hero",r) end end look("avatar",P.Character)
local b=workspace.ClientVFX.LocalPaddle.Bar o[#o+1]="paddle tex="..tostring(b.TextureID~="").." glow #"..b.Glow.Color:ToHex().." tr "..b.Transparency.." outline "..tostring(b:FindFirstChild("SelfPaddleHighlight")~=nil)
for _,b in workspace.World.Arena.Balls:GetChildren() do o[#o+1]=b.Name.." light "..tostring(b.PointLight.Enabled) end return table.concat(o,"\\n   ")'''
try:
    cs_push.mock(m,'{Coins=500,StarterGiftV1=true,UnlockedHeroes={"FlameChef","TriplePirate"},EquippedHero="TriplePirate"}'); m.tool("start_stop_play",{"is_start":True},timeout=60); time.sleep(7); wake_studio()
    lua('game.ReplicatedStorage.Remotes.QuickStartSolo:FireServer(1) task.wait(8) return 1')
    print("solo:",lua(S)); shot("solo_unchanged")
    lua('game.ReplicatedStorage.Remotes.LeaveMatch:FireServer() task.wait(2) return 1')
    con=T(m.tool("get_console_output",timeout=20)); bad=[l[:200] for l in con.splitlines() if any(b in l.lower() for b in ("error","attempt to","stack begin","infinite yield")) and "datetimelocale" not in l.lower()]; print("script errors",len(bad),bad[:5])
finally: m.tool("start_stop_play",{"is_start":False},timeout=60); time.sleep(3); cs_push.push(m,["PlayerDataManager"]); m.close()
