-- Builds World.Lobby.TopBoards: the frames of the two Top 10 boards on the station wall. Run in Studio's Edit mode.
-- Client/TopBoard writes on the parts Solo and Team.
local lobby=workspace.World.Lobby
local old=lobby:FindFirstChild("TopBoards") if old then old:Destroy() end
local f=Instance.new("Folder") f.Name="TopBoards"
local hex=Color3.fromHex
local function P(name,pos,size,col,mat) local p=Instance.new("Part") p.Name=name p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
	p.Size=size p.Position=pos p.Color=hex(col) p.Material=mat or Enum.Material.SmoothPlastic p.Parent=f return p end
for kind,d in {Solo={-920.8,"38D6FF"},Team={-879.2,"2BE58E"}} do
	local x,y,z=d[1],6.6,-33.4
	P(kind,Vector3.new(x,y,z),Vector3.new(14,11,.3),"120D1C")
	for _,s in {-1,1} do P("Side",Vector3.new(x+s*7.2,y,z+.1),Vector3.new(.4,11.8,.6),"2C2442",Enum.Material.Metal) P("Rail",Vector3.new(x,y+s*5.7,z+.1),Vector3.new(14.8,.4,.6),"2C2442",Enum.Material.Metal) end
	P("Glow",Vector3.new(x,y+6.05,z+.3),Vector3.new(14.8,.18,.3),d[2],Enum.Material.SmoothPlastic)
end
f.Parent=lobby
