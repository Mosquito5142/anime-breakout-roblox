from spec_lib import *
start()
print(lua('''local G=require(game.ReplicatedStorage.Shared.GameConfig) local S=require(game.Players.LocalPlayer.PlayerScripts.Client.SkillArt)
local g=Instance.new("ScreenGui") g.Name="IconSheet" g.DisplayOrder=99 g.IgnoreGuiInset=true g.Parent=game.Players.LocalPlayer.PlayerGui
local bg=Instance.new("Frame") bg.Size=UDim2.fromScale(1,1) bg.BackgroundColor3=Color3.fromRGB(60,64,80) bg.Parent=g
local n=0 for _,h in G.Heroes do for _,k in {"Q","E","R"} do local s=h.Skills[k] local id=s.Id or s.Behavior
 local d=62 local b=Instance.new("Frame") b.Size=UDim2.fromOffset(d,d) b.Position=UDim2.fromOffset(6+(n%15)*67,6+(n//15)*72) b.BackgroundColor3=Color3.fromRGB(18,13,28):Lerp(s.Color,0.16) b.Parent=bg
 local c=Instance.new("UICorner") c.CornerRadius=UDim.new(1,0) c.Parent=b local st=Instance.new("UIStroke") st.Color=s.Color st.Thickness=3 st.Parent=b
 local i=Instance.new("Frame") i.BackgroundTransparency=1 i.AnchorPoint=Vector2.new(.5,.5) i.Position=UDim2.fromScale(.5,.48) i.Size=UDim2.fromScale(.76,.76) i.Parent=b S.Draw(i,id,s.Color,true) n+=1 end end return n'''))
time.sleep(1); shot("icons_all")
print(lua('''local G=require(game.ReplicatedStorage.Shared.GameConfig) local S=require(game.Players.LocalPlayer.PlayerScripts.Client.SkillArt)
local bg=game.Players.LocalPlayer.PlayerGui.IconSheet.Frame bg:ClearAllChildren()
local h=G.HeroById.SpottedSurgeon for j,rd in {true,false} do for n,k in {"Q","E","R"} do local s=h.Skills[k] for z,d in {230,68} do
 local b=Instance.new("Frame") b.Size=UDim2.fromOffset(d,d) b.Position=UDim2.fromOffset(20+(n-1)*330+(z==2 and 238 or 0),30+(j-1)*290) b.BackgroundColor3=Color3.fromRGB(18,13,28):Lerp(s.Color,0.16) b.Parent=bg
 local c=Instance.new("UICorner") c.CornerRadius=UDim.new(1,0) c.Parent=b
 local i=Instance.new("Frame") i.BackgroundTransparency=1 i.AnchorPoint=Vector2.new(.5,.5) i.Position=UDim2.fromScale(.5,.48) i.Size=UDim2.fromScale(.76,.76) i.Parent=b S.Draw(i,s.Id,s.Color,rd) end end end return 1'''))
time.sleep(1); shot("icons_surgeon"); print("errors",errors()[:5]); 
if "keep" not in sys.argv: stop()
