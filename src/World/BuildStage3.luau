-- Builds ReplicatedStorage.StageSets.Stage3 (the throne hall the forest has taken back). Run in Studio's Edit mode.
-- Parts named "Fire" are the green flames; Client/Stage3 makes them flicker.
local RS=game:GetService("ReplicatedStorage")
local old=RS:FindFirstChild("StageSets") if old and old:FindFirstChild("Stage3") then old.Stage3:Destroy() end
local hex=Color3.fromHex
local V,CF,AN=Vector3.new,CFrame.new,CFrame.Angles
local M=Enum.Material
local set=Instance.new("Folder") set.Name="Stage3"
local rng=Random.new(777)
local cur
local function folder(n) local f=Instance.new("Folder") f.Name=n f.Parent=set cur=f return f end
local function P(name,cf,size,col,mat,class,tr)
	local p=Instance.new(class or "Part") p.Name=name p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false
	p.Size=size p.CFrame=cf p.Color=typeof(col)=="string" and hex(col) or col p.Material=mat or M.SmoothPlastic
	p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth p.Transparency=tr or 0
	if math.max(size.X,size.Y,size.Z)<5 or mat==M.Neon then p.CastShadow=false end
	p.Parent=cur return p
end
local function Cyl(name,cf,h,d,col,mat) local p=P(name,cf*AN(0,0,math.pi/2),V(h,d,d),col,mat) p.Shape=Enum.PartType.Cylinder return p end
local function Ball(name,cf,d,col,mat,tr) local p=P(name,cf,V(d,d,d),col,mat,nil,tr) p.Shape=Enum.PartType.Ball return p end
local function light(p,col,b,r) local l=Instance.new("PointLight") l.Color=hex(col) l.Brightness=b l.Range=r l.Shadows=false l.Parent=p end
local function beam(name,a,b,d,col,mat) local p=P(name,CFrame.lookAt((a+b)/2,b)*AN(0,math.pi/2,0),V((b-a).Magnitude,d,d),col,mat) p.Shape=Enum.PartType.Cylinder return p end
local G=2 -- floor level
local STONE,STONE2,DARK,TRIM="6E7A74","5C6862","3C4744","8C968C"
local LEAF={"3F7A3C","2F6238","5A9444"}
local GOLD="B8923E"

folder("Geometry")
local a=P("Floor",CF(0,1,0),V(430,2,430),"39443F",M.Slate) a.CanCollide=true
P("Hall",CF(0,2.02,-6),V(62,.05,190),"56625D",M.Slate)
-- flagstones, every other one a shade off
for x=-3,3 do for z=-11,9 do if (x+z)%2==0 then P("Flag",CF(x*8.4,2.05,z*8.4),V(8.1,.05,8.1),(x*3+z)%4==0 and "626E68" or "4E5A55",M.Slate) end end end
-- the runner, worn through in places
P("Runner",CF(0,2.09,-4),V(15,.05,86),"1F5A3C",M.Fabric)
for _,s in {-1,1} do P("RunnerEdge",CF(s*6.7,2.12,-4),V(.6,.05,86),GOLD,M.Fabric) end
for i=1,9 do P("Worn",CF(rng:NextNumber(-7,7),2.125,-44+i*9)*AN(0,rng:NextNumber(0,3),0),V(rng:NextNumber(1.5,4),.05,rng:NextNumber(1,2.4)),"4E5A55",M.Slate) end
P("StopLine",CF(0,2.13,39.6),V(58,.1,1.1),GOLD,M.Metal)
for _,s in {-1,1} do
	P("Step",CF(s*32.2,2.4,-6),V(2.4,.8,190),TRIM,M.Slate)
	P("Aisle",CF(s*44,2.5,-6),V(22,1,190),STONE2,M.Slate)
end

folder("Props")
local flame=RS.Kit.FX_Flame
local function fire(x,y,z,s)
	for i,c in {{"2FD45A",1,.25},{"C8FFB8",.55,.05}} do
		local f=flame:Clone() f.Name="Fire" f.Size=flame.Size*(V(1,1.25,1)*s*c[2]) f.Color=hex(c[1]) f.Transparency=c[3]
		f.Anchored,f.CanCollide,f.CanTouch,f.CanQuery,f.CastShadow=true,false,false,false,false
		f.CFrame=CF(x,y+f.Size.Y*.45,z) f.Parent=cur
		if i==1 then light(f,"6CFF90",.85,26*math.min(1.4,s/1.6)) end
	end
end
local function brazier(x,z)
	Cyl("Foot",CF(x,3.2,z),.8,2.2,DARK,M.Metal) Cyl("Post",CF(x,5.4,z),4.4,.6,DARK,M.Metal)
	Cyl("Bowl",CF(x,7.7,z),1.1,2.9,"2C3331",M.Metal) Cyl("BowlRim",CF(x,8.3,z),.3,3.3,GOLD,M.Metal)
	Cyl("Coals",CF(x,8.45,z),.2,2.6,"6CFF80",M.Neon) fire(x,8.4,z,1.5)
end
for _,x in {-33.6,33.6} do for _,z in {-46,-18,10,38} do brazier(x,z) end end
-- ivy: leaf clumps along a line
local function ivy(p0,p1,n,d)
	for i=0,n do local at=p0:Lerp(p1,i/n)+V(rng:NextNumber(-.6,.6),rng:NextNumber(-.5,.5),rng:NextNumber(-.6,.6))
		Ball("Leaf",CF(at),d*rng:NextNumber(.7,1.25),LEAF[i%3+1],M.Grass) end
end
-- roots breaking through the floor of the aisles
local function root(points,d)
	for i=1,#points-1 do beam("Root",points[i],points[i+1],d*(1-(i-1)/#points*.6),"4A3A28",M.Wood) Ball("Root",CF(points[i+1]),d*(1-(i-1)/#points*.6),"4A3A28",M.Wood) end
end
for _,s in {-1,1} do
	root({V(s*56,2,-8),V(s*50,6.5,-6),V(s*44,3.6,-3),V(s*39,2.6,1)},2.6)
	root({V(s*56,2,28),V(s*49,7,25),V(s*43,4,22),V(s*38,2.4,18)},2.2)
	root({V(s*58,2,-40),V(s*48,8,-42),V(s*40,3.4,-40)},2.8)
end
-- rubble, fallen books, mushrooms that glow
for i=1,34 do local s=i%2==0 and 1 or -1 local z=-52+i*3 local x=s*rng:NextNumber(35.5,50)
	if i%4<2 then P("Rubble",CF(x,3+rng:NextNumber(.3,.8),z)*AN(rng:NextNumber(-.6,.6),rng:NextNumber(0,3),rng:NextNumber(-.6,.6)),V(rng:NextNumber(1.2,3),rng:NextNumber(1,2.2),rng:NextNumber(1.2,3)),i%3==0 and STONE or TRIM,M.Slate)
	elseif i%4==2 then for k=0,2 do local q=CF(x+k*.8,3,z+rng:NextNumber(-1,1)) local h=rng:NextNumber(.8,1.8) Cyl("Stem",q*CF(0,h/2,0),h,.35,"DDE8D8") local c=Ball("Cap_Glow",q*CF(0,h,0),1,"6BFFB0",M.Neon) c.Size=V(1.3,.7,1.3) c.Shape=Enum.PartType.Block local m=Instance.new("SpecialMesh") m.MeshType=Enum.MeshType.Sphere m.Parent=c end
	else for k=0,2 do P("Book",CF(x,3.2+k*.45,z)*AN(0,k*.5,0),V(1.5,.42,2),({"6A2F34","2F4C6A","7A5A2C"})[k+1]) end end
end

folder("City")
-- pillars; some of them have not made it
local function pillar(s,z,h,broken)
	local x=s*39
	P("Base",CF(x,3.8,z),V(6,1.8,6),TRIM,M.Slate) Cyl("Base",CF(x,5,z),.9,5.4,STONE,M.Slate)
	Cyl("Shaft",CF(x,5+h/2,z),h,4,STONE,M.Slate)
	for k=0,7 do local q=k/8*math.pi*2 P("Flute",CF(x+math.cos(q)*1.98,5+h/2,z+math.sin(q)*1.98)*AN(0,-q,0),V(.35,h,.7),TRIM,M.Slate) end
	if broken then
		P("Break",CF(x+.4,5+h+.4,z)*AN(.3,.4,.25),V(3,1.8,2.8),STONE2,M.Slate)
		local lie=CF(s*46,4.6,z+5)*AN(0,.5*s,0) local p=P("Fallen",lie,V(11,3.8,3.8),STONE,M.Slate) p.Shape=Enum.PartType.Cylinder
		ivy(V(x-1.6,5+h,z+1.6),V(x+1.8,6,z+2),7,1.7)
	else
		Cyl("Cap",CF(x,5+h,z),1.2,5.2,TRIM,M.Slate) P("Cap",CF(x,6.3+h,z),V(6.4,1.4,6.4),TRIM,M.Slate)
		Cyl("Band",CF(x,8+h*.3,z),.5,4.5,GOLD,M.Metal)
		ivy(V(x-s*2,5+h,z+1.8),V(x-s*2.1,9,z+.6),6,1.5)
	end
end
local PIL={{-62,28},{-46,28},{-30,28},{-14,13,true},{2,28},{18,9,true},{34,28}}
for i,p in PIL do pillar(-1,p[1],p[2],p[3]) end
local PIR={{-62,28},{-46,28},{-30,11,true},{-14,28},{2,28},{18,28},{34,7,true}}
for i,p in PIR do pillar(1,p[1],p[2],p[3]) end
-- the arches that still stand between them
local function arch(s,z0,z1)
	local x=s*39 local r=(z1-z0)/2 local prev
	for k=0,8 do local q=math.pi*k/8 local at=V(x,34.6+math.sin(q)*r*.9,(z0+z1)/2-math.cos(q)*r)
		if prev then P("Arch",CFrame.lookAt((at+prev)/2,at),V(3,2,(at-prev).Magnitude+.7),TRIM,M.Slate) end prev=at end
end
arch(-1,-62,-46) arch(-1,-46,-30) arch(1,-62,-46) arch(1,-14,2) arch(1,2,18)
-- side walls with tall windows, their tops eaten away
for _,s in {-1,1} do local x=s*57
	for i=0,8 do local z=-66+i*14 local h=({40,34,42,26,37,22,33,28,38})[(i*(s<0 and 2 or 1)+(s<0 and 3 or 0))%9+1]
		P("Wall",CF(x,G+h/2,z),V(5,h,14.1),i%2==0 and STONE2 or "545F5A",M.Brick)
		P("Jag",CF(x,G+h,z-3)*AN(.35,0,0),V(4.8,6,5),STONE2,M.Brick) P("Jag",CF(x,G+h-.5,z+4)*AN(-.3,0,0),V(4.8,5,5),"545F5A",M.Brick)
		P("Window_Glow",CF(x-s*2.45,15,z),V(.3,16,5.2),"5FC79A",M.Neon)
		local top=P("Window_Glow",CF(x-s*2.45,23,z),V(.3,5.2,5.2),"5FC79A",M.Neon) top.Shape=Enum.PartType.Cylinder
		P("Mull",CF(x-s*2.7,16,z),V(.35,18.5,.45),DARK) for k=0,3 do P("Mull",CF(x-s*2.7,9.5+k*4.4,z),V(.35,.35,5.2),DARK) end
		P("Sill",CF(x-s*3,6.6,z),V(1.6,.7,6.6),TRIM,M.Slate)
		for _,q in {-3.1,3.1} do P("Jamb",CF(x-s*2.8,15,z+q),V(.9,17,.8),TRIM,M.Slate) end
		if i%2==1 then ivy(V(x-s*3,G+h,z-6),V(x-s*3.2,8,z-6.6),8,2.2) end
		-- a torn banner between the windows
		if i%2==0 and i<8 then local bz=z+7 P("Banner",CF(x-s*3.1,20,bz),V(.2,16,4.2),"1F5A3C",M.Fabric) P("BannerMark",CF(x-s*3.25,22,bz)*AN(math.pi/4,0,0),V(.15,2,2),GOLD) P("BannerRod",CF(x-s*3.2,28.2,bz),V(.4,.4,5.4),GOLD,M.Metal)
			for k=-1,1 do P("BannerTail",CF(x-s*3.1,11.4+k%2,bz+k*1.4),V(.2,3,1.1),"1F5A3C",M.Fabric) end end
	end
end
-- the dais and the throne the roots have grown around
for k=0,3 do P("Dais",CF(0,G+.5+k,-56-k*2),V(48-k*6,1,28-k*4),k%2==0 and TRIM or STONE,M.Slate) end
P("DaisRunner",CF(0,G+4.05,-58),V(11,.1,15),"1F5A3C",M.Fabric)
local T=-68
P("Seat",CF(0,9,T),V(11,5,8),STONE2,M.Slate) P("SeatPad",CF(0,11.8,T+.4),V(8.6,.8,6.8),"2C7A50",M.Fabric)
P("Back",CF(0,20,T-4),V(12,24,2.4),STONE,M.Slate) P("BackPad",CF(0,19,T-2.7),V(7.6,15,.5),"2C7A50",M.Fabric)
for _,s in {-1,1} do P("Rest",CF(s*5.4,13,T),V(2,3.4,8),TRIM,M.Slate) Ball("RestKnob",CF(s*5.4,15,T+3.8),2,GOLD,M.Metal)
	P("Post",CF(s*6.4,22,T-4),V(1.8,29,2.8),TRIM,M.Slate) P("PostTip",CF(s*6.4,38,T-4)*AN(0,0,math.pi/4),V(2,2,2),GOLD,M.Metal)
	-- antlers of root over the throne
	root({V(s*3,31,T-4),V(s*8,37,T-3),V(s*14,40,T-2),V(s*18,46,T-2)},1.6) root({V(s*8,37,T-3),V(s*10,45,T-3)},1.1) root({V(s*14,40,T-2),V(s*21,41,T-1)},1)
	root({V(s*24,G,T+4),V(s*18,12,T-1),V(s*10,17,T-2),V(s*7,28,T-3)},2.4)
	fire(s*17,8.5,-55,2.6) Cyl("Bowl",CF(s*17,8,-55),1.4,5,"2C3331",M.Metal) Cyl("BowlRim",CF(s*17,8.8,-55),.4,5.5,GOLD,M.Metal) Cyl("Post",CF(s*17,5.8,-55),4,1.4,DARK,M.Metal)
end
ivy(V(-6,32,T-3),V(6,32,T-3),7,2.2)
-- the end wall with its rose window
P("EndWall",CF(0,G+27,-88),V(74,54,5),STONE2,M.Brick)
for _,s in {-1,1} do P("EndWall",CF(s*46,G+18,-88),V(22,36,5),"545F5A",M.Brick) P("Jag",CF(s*36,G+50,-88)*AN(0,0,s*.4),V(12,10,4.8),STONE2,M.Brick) P("Buttress",CF(s*30,G+24,-84),V(5,48,5),STONE,M.Slate) P("Buttress",CF(s*30,G+49,-84)*AN(0,0,math.pi/4),V(4,4,4),TRIM,M.Slate) end
local rose=Cyl("Rose_Glow",CF(0,41,-85.3)*AN(math.pi/2,0,0),.4,24,"4FB98A",M.Neon) light(rose,"7FFFC0",1.2,55)
Cyl("RoseRim",CF(0,41,-85.6)*AN(math.pi/2,0,0),.8,27,TRIM,M.Slate) Cyl("RoseHeart",CF(0,41,-85)*AN(math.pi/2,0,0),.4,6,"C8FFE2",M.Neon)
for k=0,5 do P("Spoke",CF(0,41,-84.9)*AN(0,0,k*math.pi/6),V(24,.7,.5),DARK,M.Metal) end
for k=0,11 do local q=k*math.pi/6 Cyl("Petal",CF(math.cos(q+.26)*8.6,41+math.sin(q+.26)*8.6,-84.95)*AN(math.pi/2,0,0),.35,3.4,k%2==0 and "8CFFC4" or "2F8F68",M.Neon) end
ivy(V(-34,50,-84),V(-24,18,-84),12,3) ivy(V(33,46,-84),V(27,14,-84),12,3) ivy(V(-18,55,-86),V(20,56,-86),12,2.6)
-- trees that have come in, and the wood outside
local function tree(x,z,h,d)
	root({V(x,G,z),V(x+rng:NextNumber(-1.5,1.5),G+h*.5,z),V(x+rng:NextNumber(-3,3),G+h,z+rng:NextNumber(-2,2))},d)
	for i=1,7 do local q=i/7*math.pi*2 Ball("Crown",CF(x+math.cos(q)*h*.22,G+h+rng:NextNumber(-1,4),z+math.sin(q)*h*.22),rng:NextNumber(.36,.5)*h,LEAF[i%3+1],M.Grass) end
end
tree(-49,-52,20,2.6) tree(50,-20,18,2.4) tree(-50,44,17,2.4) tree(49,50,19,2.4)
for k=1,54 do local q=k/54*math.pi*2 local r=rng:NextNumber(105,170) local h=rng:NextNumber(34,64) local x,z=math.sin(q)*r,math.cos(q)*r
	Cyl("Far",CF(x,G+h*.3,z),h*.6,h*.07,"141C1A",M.Wood)
	for j=0,2 do local c=Ball("FarCrown",CF(x,G+h*(.5+j*.22),z),h*(.52-j*.13),k%2==0 and "17302A" or "1C3A30",M.Grass) c.CastShadow=false end end
-- broken towers of the castle against the sky
for _,t in {{-70,-120,64,18},{74,-112,52,16},{-20,-140,82,20},{36,-150,96,22}} do Cyl("Tower",CF(t[1],G+t[3]/2,t[2]),t[3],t[4],"26332F",M.Brick)
	for k=0,5 do local q=k/6*math.pi*2 if k~=t[1]%6 then P("Merlon",CF(t[1]+math.cos(q)*t[4]*.45,G+t[3]+1.6,t[2]+math.sin(q)*t[4]*.45)*AN(0,-q,0),V(3,4,4),"26332F",M.Brick) end end
	P("Slit_Glow",CF(t[1],G+t[3]*.7,t[2]+t[4]/2),V(1.6,6,.4),"5CFF9E",M.Neon) end
Ball("Moon",CF(58,112,-215),44,"DDF5E6",M.Neon)
-- final colours, chosen in the game view; the ivy grows denser here
local FINAL={Runner="6A4A78",DaisRunner="6A4A78",SeatPad="7A5288",BackPad="7A5288",Hall="7E8480",Banner="6A4A78",BannerTail="6A4A78",Root="6E5640",RunnerEdge="D0A850",StopLine="D0A850",Rose_Glow="4C9A62",Window_Glow="5AA468"}
local WARM={Flag={"A09C98",.35},Aisle={"9A948E",.3},Wall={"8A8580",.25},Jag={"8A8580",.25},EndWall={"7A7672",.2}}
for _,d in set:GetDescendants() do
	if d:IsA("PointLight") then d.Range*=.72 d.Brightness*=.75 end
	if d:IsA("BasePart") then
		if FINAL[d.Name] then d.Color=hex(FINAL[d.Name]) end
		local w=WARM[d.Name] if w then d.Color=d.Color:Lerp(hex(w[1]),w[2]) end
		if d.Name=="Leaf" then local n=d.Size.X for _=1,3 do local c=d:Clone() c.Size=V(1,1,1)*n*rng:NextNumber(.45,.8) c.Position=d.Position+V(rng:NextNumber(-1,1),rng:NextNumber(-1.3,1.3),rng:NextNumber(-.7,.7)) c.Color=c.Color:Lerp(hex("8CC45E"),rng:NextNumber(0,.35)) c.Parent=d.Parent end d.Size*=.8 end
	end
end
local sets=RS:FindFirstChild("StageSets") or Instance.new("Folder") sets.Name="StageSets" sets.Parent=RS
set.Parent=sets
return #set:GetDescendants()
