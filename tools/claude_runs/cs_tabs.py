"""cs_tabs.py : แท็บพลังบอลกับของขวัญค้างอยู่ (กดค้างสั้นๆ แล้วอ่านผล)"""
import sys; sys.argv=["x","none"]
import time,cs_push
from cs_push import mcp_helper
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
lua=lambda c,dm="Client": T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=60)).strip()
def go(p): m.tool("user_mouse_input",{"datamodel_type":"Client","actions":[{"action":"moveTo","instance_path":"LocalPlayer.PlayerGui.AnimeBreakoutHUD."+p},{"action":"wait","wait_time_ms":150},{"action":"mouseButtonDown","mouse_button":"left"},{"action":"wait","wait_time_ms":60},{"action":"mouseButtonUp","mouse_button":"left"}]},timeout=30)
S='local r=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.GachaModal local on="" for _,n in {"EventTab","StandardTab","OrbTab"} do if r[n].BackgroundColor3.G>.8 then on=n end end return on.." list="..tostring(r.OddsList.Visible).." roll="..r.RollBtn.Text.." | "..r.ResultBanner.Text:gsub("\\n"," / ").." ups="..tostring(_G.Ups)'
try:
    cs_push.mock(m); m.tool("start_stop_play",{"is_start":True},timeout=60); time.sleep(9)
    lua('game.Players.LocalPlayer.PlayerGui.StarterGift.Enabled=false _G.Ups=0 game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.GachaModal.OrbTab.MouseButton1Click:Connect(function() _G.Ups+=1 end)')
    go("LobbyHUD.BottomBar.OpenGachaBtnHolder.OpenGachaBtn"); time.sleep(1.5); print(lua(S))
    for i in range(4): go("GachaModal.OrbTab"); time.sleep(1); print("Orb",lua(S))
    go("GachaModal.EventTab"); time.sleep(1); print("Event",lua(S))
    go("GachaModal.StandardTab"); time.sleep(1); print("Standard",lua(S))
finally: m.tool("start_stop_play",{"is_start":False},timeout=60); time.sleep(3); cs_push.push(m,["PlayerDataManager"]); m.close()
