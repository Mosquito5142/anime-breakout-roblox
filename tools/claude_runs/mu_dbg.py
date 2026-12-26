from mu_lib import *
r=Run(); m=r.m
def mouse(*a): m.tool("user_mouse_input",{"datamodel_type":"Client","actions":list(a)},timeout=30)
mv=lambda x,y:{"action":"moveTo","x":x,"y":y}
dn={"action":"mouseButtonDown","mouse_button":"left"}; up={"action":"mouseButtonUp","mouse_button":"left"}; w=lambda t:{"action":"wait","wait_time_ms":t}
try:
    r.play("iphone_14"); r.tap(400,150); r.start(1)
    r.lua('''_G.L={} local ids={} local n=0 local U=game:GetService("UserInputService") local z=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.MatchHUD.MoveButtons
local function log(k,i,g) if i.UserInputType==Enum.UserInputType.MouseMovement then return end if not ids[i] then n+=1 ids[i]=n end _G.L[#_G.L+1]=string.format("%s #%d %s %s x%.0f y%.0f gp=%s pad=%.1f",k,ids[i],i.UserInputType.Name,i.UserInputState.Name,i.Position.X,i.Position.Y,tostring(g),workspace.ClientVFX.LocalPaddle.PrimaryPart.Position.X) end
U.InputBegan:Connect(function(i,g) log("began",i,g) end) U.InputEnded:Connect(function(i,g) log("ended",i,g) end) U.InputChanged:Connect(function(i,g) log("changed",i,g) end) z.InputBegan:Connect(function(i) log("ZONE began",i) end) _G.L[1]=tostring(z.AbsolutePosition).." "..tostring(z.AbsoluteSize) return 1''')
    N=47
    for x,y in ((53,337),(145,337),(99,337),(6,380),(595,345)): mouse(mv(x+N,y-58),dn,w(150),up,w(150))
    print(r.lua('local o={} for _,d in game.Players.LocalPlayer.PlayerGui:GetGuiObjectsAtPosition(145,337-58) do o[#o+1]=d:GetFullName():sub(20) end return table.concat(o," | ")'))
    print(r.lua('return table.concat(_G.L,"\\n").."\\nend "..workspace.ClientVFX.LocalPaddle.PrimaryPart.Position.X'))
finally: r.close()
