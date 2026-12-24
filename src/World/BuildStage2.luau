-- Builds ReplicatedStorage.StageSets.Stage2 (the lantern street). Run in Studio's Edit mode.
local RS=game:GetService("ReplicatedStorage")
local old=RS:FindFirstChild("StageSets") if old and old:FindFirstChild("Stage2") then old.Stage2:Destroy() end
local w=workspace:FindFirstChild("Stage2Build") if w then w:Destroy() end
local hex=Color3.fromHex
local V,CF,AN=Vector3.new,CFrame.new,CFrame.Angles
local M=Enum.Material
local set=Instance.new("Folder") set.Name="Stage2"
local rng=Random.new(1912)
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
local G=2 -- street level

folder("Geometry")
local a=P("Asphalt",CF(0,1,0),V(430,2,430),"2E3042",M.Cobblestone) a.CanCollide=true
P("Road",CF(0,2.02,0),V(60,.05,230),"3B3D52",M.Slate)
for _,s in {-1,1} do
	P("Sidewalk",CF(s*39.3,2.45,0),V(15,.9,230),"6A4B4E",M.Brick)
	P("Kerb",CF(s*31.4,2.5,0),V(.9,1.1,230),"8C8A9C",M.Concrete)
	for _,x in {s*3.2,s*6.6} do end
	P("Rail",CF(s*3.6,2.07,0),V(.28,.06,230),"8E93A8",M.Metal)
	P("RailBed",CF(s*3.6,2.055,0),V(1.1,.05,230),"2B2C3C",M.Slate)
end
for z=-100,100,8 do P("Joint",CF(0,2.05,z),V(60,.03,.14),"2F3144",M.Slate) end
P("StopLine",CF(0,2.05,39.6),V(58,.1,1.1),"C79A4A",M.Metal)

folder("Props")
local function gasLamp(x,z)
	local s=x>0 and -1 or 1
	Cyl("Post",CF(x,8.4,z),11,.45,"1D2030",M.Metal) Cyl("Foot",CF(x,3.4,z),1.4,1.1,"1D2030",M.Metal)
	Cyl("Ring",CF(x,12.4,z),.3,.95,"B98A3C",M.Metal)
	P("Arm",CF(x+s*.9,13.6,z),V(2.2,.22,.22),"1D2030",M.Metal)
	local g=P("Lamp_Glow",CF(x+s*1.8,12.7,z),V(1.05,1.5,1.05),"FFC777",M.Neon)
	P("Cap",CF(x+s*1.8,13.65,z),V(1.5,.35,1.5),"1D2030",M.Metal) P("Cap",CF(x+s*1.8,11.85,z),V(1.25,.2,1.25),"1D2030",M.Metal)
	for _,i in {-1,1} do for _,j in {-1,1} do P("Bar",CF(x+s*1.8+i*.55,12.7,z+j*.55),V(.12,1.6,.12),"1D2030",M.Metal) end end
	light(g,"FFC07A",.75,30)
end
for _,x in {-32.4,32.4} do for _,z in {-40,-14,12,36} do gasLamp(x,z) end end
local function lantern(x,y,z,col,d)
	d=d or 1.7
	local b=Ball("Lantern",CF(x,y,z),d,col,M.Neon) b.Shape=Enum.PartType.Block local m=Instance.new("SpecialMesh") m.MeshType=Enum.MeshType.Sphere m.Scale=V(1,1.25,1) m.Parent=b
	P("LCap",CF(x,y+d*.6,z),V(d*.55,.18,d*.55),"1B1622") P("LCap",CF(x,y-d*.6,z),V(d*.55,.18,d*.55),"1B1622")
	return b
end
-- strings of paper lanterns behind the boss and over the pavements
local function string_(p0,p1,n,sag,cols)
	local prev
	for i=0,n do local t=i/n local p=p0:Lerp(p1,t)-V(0,math.sin(t*math.pi)*sag,0)
		if prev then local d=p-prev P("Wire",CFrame.lookAt((p+prev)/2,p),V(.09,.09,d.Magnitude),"15121C") end prev=p
		if i>0 and i<n then lantern(p.X,p.Y-1.3,p.Z,cols[i%#cols+1]) end
	end
end
string_(V(-42,26,-56),V(42,26,-56),13,6,{"FF6B4A","FFD27A"})
for _,s in {-1,1} do string_(V(s*42,15,-50),V(s*42,15,44),12,1.5,{"FF7A55","FFD9A0","FF7A55"}) end
-- telegraph poles
for _,s in {-1,1} do local prev
	for _,z in {-62,-26,10,46} do
		Cyl("Pole",CF(s*45.4,14,z),24,.8,"3A2A2A",M.Wood)
		for k=0,1 do P("Cross",CF(s*45.4,24.4-k*2,z),V(5,.35,.35),"3A2A2A",M.Wood) for _,q in {-2.1,2.1} do Cyl("Knob",CF(s*45.4+q,24.9-k*2,z),.6,.4,"DCE3EE") end end
		if prev then for _,q in {-2.1,2.1} do P("Wire",CF(s*45.4+q,24.8,(z+prev)/2),V(.08,.08,36),"15121C") end end prev=z
	end
end
-- goods along the kerb
for i=1,16 do local s=i%2==0 and 1 or -1 local z=-46+i*5.6 local x=s*(40+rng:NextNumber()*3)
	if i%3==0 then for k=0,1 do local c=Cyl("Barrel",CF(x,4.2+k*2.5,z),2.4,2.3,"8A5A34",M.WoodPlanks) end Cyl("Hoop",CF(x,4.2,z),.3,2.4,"C9A45A") 
	elseif i%3==1 then for k=0,2 do P("Crate",CF(x+(k==1 and 2.2 or 0),k==2 and 5.6 or 3.9,z)*AN(0,k*.2,0),V(1.9,1.8,1.9),"9A6C40",M.WoodPlanks) end
	else P("Bench",CF(x,4,z),V(1.8,.3,5),"B3433E",M.Fabric) for _,q in {-2,2} do P("Leg",CF(x,3.4,z+q),V(1.5,1,.3),"4A3226",M.Wood) end end
end
-- cherry trees
local function tree(x,z,h)
	Cyl("Trunk",CF(x,2.6+h/2,z)*AN(0,0,.06),h,1.3,"3B2A30",M.Wood)
	P("Branch",CF(x+1.4,2+h*.85,z+.6)*AN(.3,0,-.8),V(.5,4,.5),"3B2A30",M.Wood) P("Branch",CF(x-1.4,2+h*.8,z-.6)*AN(-.3,0,.8),V(.5,4,.5),"3B2A30",M.Wood)
	for i=1,8 do local q=i/8*math.pi*2 local r=i%2==0 and 2.6 or 1.4
		Ball("Blossom",CF(x+math.cos(q)*r,2.5+h+rng:NextNumber(-.6,1.8),z+math.sin(q)*r),rng:NextNumber(3.4,4.8),i%3==0 and "F6C9DA" or (i%3==1 and "E7A6C2" or "D88FB2"),M.Grass) end
end
for _,t in {{-41,-31,8},{41,-22,8.5},{-41.5,22,7.5},{41.5,30,8},{-38,-66,10},{38,-66,10}} do tree(t[1],t[2],t[3]) end

folder("City")
-- a two storey wooden shop, front along +x or -x
local function gable(cx,y,cz,wx,h,dz,col,rot) -- ridge along local z
	local c=CF(cx,y,cz)*(rot or CF())
	for _,s in {-1,1} do local p=P("Roof",c*CF(s*wx/4,h/2,0)*AN(0,s==1 and -math.pi/2 or math.pi/2,0),V(dz,h,wx/2),col,M.Slate,"WedgePart") p.CFrame=c*CF(s*wx/4,h/2,0)*AN(0,s*-math.pi/2,0) end
	P("Ridge",c*CF(0,h,0),V(.9,.7,dz+.6),"1C2433",M.Slate)
end
local woods={"5A3A2C","4A3230","6B4632","3F3036"}
local roofs={"2A3A4C","33304A","25404A"}
local cloth={"8E2F3C","2C4A7C","2F6B5E","B06A2E"}
local function shop(s,z,w,h,i)
	local x=s*55 local f=s*-1 local wood=woods[i%4+1] local roof=roofs[i%3+1]
	P("Wall",CF(x,G+h/2,z),V(16,h,w),wood,M.WoodPlanks)
	P("Plinth",CF(x,G+.6,z),V(16.6,1.2,w+.3),"585566",M.Slate)
	gable(x,G+h,z,20,5.5,w+2,roof)
	local fx=x+f*8.05
	-- eaves over the ground floor
	P("Eave",CF(fx+f*1.4,G+h*.47,z)*AN(0,0,f*-.32),V(4,.45,w+1),roof,M.Slate)
	-- upper lattice window
	local uy=G+h*.75
	P("Bldg_Glow",CF(fx,uy,z),V(.15,h*.26,w*.7),"FFCB85",M.Neon)
	for k=0,8 do P("Slat",CF(fx+f*.2,uy,z-w*.35+w*.7*k/8),V(.22,h*.27,.22),"2A1C1E",M.Wood) end
	P("Slat",CF(fx+f*.2,uy,z),V(.24,.24,w*.72),"2A1C1E",M.Wood) P("Sill",CF(fx+f*.4,uy-h*.14,z),V(.9,.3,w*.76),"2A1C1E",M.Wood)
	-- shop front
	local gy=G+h*.2
	P("Bldg_Glow",CF(fx,gy,z),V(.15,h*.3,w*.8),"F2A85E",M.Neon)
	for k=0,4 do P("Post",CF(fx+f*.25,gy,z-w*.4+w*.8*k/4),V(.4,h*.32,.4),"2A1C1E",M.Wood) end
	for k=0,3 do P("Noren",CF(fx+f*.55,G+h*.31,z-w*.3+w*.2*k),V(.12,h*.12,w*.18),cloth[i%4+1],M.Fabric) end
	-- hanging sign
	P("Sign",CF(fx+f*1.6,uy-.4,z+w*.42),V(1.9,h*.3,.35),"F1E3C2",M.Wood) P("SignBar",CF(fx+f*1.2,uy+h*.16,z+w*.42),V(3,.25,.25),"1D2030",M.Metal)
	for k=0,1 do P("SignMark",CF(fx+f*1.6,uy+.7-k*2,z+w*.42),V(1,1.1,.5),"8E2F3C") end
	lantern(fx+f*2.6,G+h*.36,z-w*.36,"FF7A55",1.9)
end
local i=0
for _,s in {-1,1} do local z=-58 while z<58 do i+=1 local w=({15,18,13,20})[i%4+1] shop(s,z+w/2,w,({17,20,15,22})[(i*3)%4+1],i) z+=w+1.2 end end
-- the brick station with its moon clock, right behind the boss
local brick,stone="7E3A38","D7CBB8"
P("Hall",CF(0,17,-92),V(96,30,20),brick,M.Brick)
for _,y in {3,17.5,31.5} do P("Band",CF(0,y,-81.8),V(97,1.1,.8),stone,M.Limestone) end
local function arch(x,y,z,w,h) P("Station_Glow",CF(x,y,z),V(w,h,.3),"FFD08A",M.Neon) local c=P("Station_Glow",CF(x,y+h/2,z)*AN(0,math.pi/2,0),V(.3,w,w),"FFD08A",M.Neon) c.Shape=Enum.PartType.Cylinder
	P("Mull",CF(x,y+w*.2,z+.2),V(.3,h+w*.4,.25),"3A2024") P("Mull",CF(x,y,z+.2),V(w,.3,.25),"3A2024") P("Mull",CF(x,y+h/2,z+.2),V(w,.3,.25),"3A2024") P("Sill",CF(x,y-h/2-.3,z+.3),V(w+1,.5,.9),stone) end
for k=-5,5 do if math.abs(k)>1 then arch(k*8.4,9,-81.8,4.2,7.5) arch(k*8.4,23.5,-81.8,3.6,6) end if k~=0 then P("Pilaster",CF(k*8.4-4.2*math.sign(k),17,-81.7),V(1.2,30,.9),stone,M.Limestone) end end
gable(0,32,-92,22,8,98,"2B3F4B",AN(0,math.pi/2,0))
P("Tower",CF(0,27,-88),V(20,50,20),brick,M.Brick)
for _,y in {3,33,52} do P("Band",CF(0,y,-88),V(21.4,1.3,21.4),stone,M.Limestone) end
for _,q in {-1,1} do P("Quoin",CF(q*9.6,27,-78.2),V(1.8,50,1.4),stone,M.Limestone) end
arch(0,9,-77.8,8,10) for _,q in {-4.6,0,4.6} do arch(q,24,-77.8,2.6,7) end
local cl=Cyl("ClockRim",CF(0,43,-77.7)*AN(math.pi/2,0,0),.9,14,"B98A3C",M.Metal)
local face=Cyl("Clock_Glow",CF(0,43,-77.3)*AN(math.pi/2,0,0),.5,12.4,"EAF0FF",M.Neon)
Cyl("ClockShade",CF(2.4,44,-77.1)*AN(math.pi/2,0,0),.4,9.8,"28304F")
P("Hand",CF(0,44.6,-76.8)*AN(0,0,.35),V(.4,4.6,.2),"C8403E") P("Hand",CF(1,42.6,-76.8)*AN(0,0,1.2),V(.4,3,.2),"C8403E")
light(face,"C9D6FF",1.2,48)
for k=0,5 do local d=22-k*3.4 Cyl("Dome",CF(0,53+k*1.9,-88),2,d,k%2==0 and "2B3F4B" or "33505C",M.Metal) end
Cyl("Spire",CF(0,69,-88),9,.6,"B98A3C",M.Metal) Ball("SpireBall",CF(0,73.5,-88),1.8,"FFD27A",M.Neon)
for _,q in {-44,44} do P("Turret",CF(q,21,-88),V(12,38,14),brick,M.Brick) P("Band",CF(q,40,-88),V(13.4,1.2,15.4),stone,M.Limestone) arch(q,28,-80.8,3.6,8) for k=0,3 do Cyl("Dome",CF(q,41.5+k*1.8,-88),1.9,13-k*3.4,k%2==0 and "2B3F4B" or "33505C",M.Metal) end end
-- a tram at rest beside the station, far houses, the moon
for _,s in {-1,1} do local x=s*21 P("Tram",CF(x,6.6,-70),V(18,6,6),s<0 and "2F6B5E" or "8E2F3C",M.Metal) P("TramRoof",CF(x,10,-70),V(19,.8,6.8),"D9CDB0") P("Tram_Glow",CF(x,7.8,-66.9),V(16,2,.15),"FFE0A0",M.Neon) for k=-3,3 do P("TramBar",CF(x+k*2.5,7.8,-66.8),V(.4,2.2,.2),"F1E3C2") end P("TramBand",CF(x,5.6,-66.9),V(18.2,.5,.2),"C79A4A",M.Metal) end
for k=1,46 do local q=k/46*math.pi*2 local r=rng:NextNumber(135,175) local h=rng:NextNumber(16,46) local x,z=math.sin(q)*r,math.cos(q)*r local ww=rng:NextNumber(16,30)
	P("Far",CF(x,G+h/2,z)*AN(0,q,0),V(ww,h,14),k%2==0 and "1E2238" or "262842") 
	gable(x,G+h,z,ww+3,7,16,"171A2C",AN(0,q,0))
	if k%2==0 then P("Far_Glow",CF(x,G+h*.6,z)*AN(0,q,0)*CF(0,0,-7.2),V(ww*.5,2.2,.2),"FFB765",M.Neon) end end
Ball("Moon",CF(-62,104,-205),46,"E8EDFF",M.Neon)
-- final colours, chosen in the game view
local FINAL={Asphalt="54505E",Road="69646F",RailBed="4C4854",Joint="534F5B",Rail="A6ABC0",Kerb="B4AEB6",Sidewalk="8E6258",Roof="43597A",Eave="43597A",Bldg_Glow="F0A04E",Station_Glow="F2AE58",Lamp_Glow="FFB45A",Far_Glow="E89A48",Tram_Glow="F5C578",Moon="D8DEF2",Clock_Glow="D3DCF5"}
for _,d in set:GetDescendants() do if d:IsA("BasePart") and FINAL[d.Name] then d.Color=hex(FINAL[d.Name]) end end
local sets=RS:FindFirstChild("StageSets") or Instance.new("Folder") sets.Name="StageSets" sets.Parent=RS
set.Parent=sets
