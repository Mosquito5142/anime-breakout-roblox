"""spectate + surgeon fix: PowerFX hands the dome over to SurgeonDome"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); p=R+'/src/Client/PowerFX.client.luau'
s=open(p,encoding='utf-8').read()
a=s.index("	local rooms = 0\n"); b=s.index("	-- R: three great cuts across the street, the last one paler and level")
s=s[:a]+'''	local SurgeonDome = require(script.Parent:WaitForChild("SurgeonDome"))
	function kinds.piercezone(at, _, d) -- E and R: only the moment it opens. The dome itself follows the server's time, see SurgeonDome
		local r, c = d.Radius or 16, up(at, 0)
		if CameraRig.Preview then
			SurgeonDome.Practice(c, r, d.Duration or 6)
		end
		if not SkillShow.Active then
			hoop(c + V(0, 0.4, 0), 1, r, GRID, 0.4)
			hoop(c + V(0, 0.55, 0), 1, r * 0.8, MINT, 0.45)
			FX.Sound("void", 1.35, 0.9, 0.45)
		end
	end

'''+s[b:]
a=s.index("	-- a line along f(u), as far as `to`\n	local function draw(list: { Part }, f: (number) -> Vector3, w: number, to: number)\n		if w < 0.02 or to < 0.01 then\n			for _, p in list do p.CFrame = AWAY end"); b=s.index("	local function his(tint: string, fn: any, shared: any): any",a)
s=s[:a]+s[b:]
a=s.index("	-- other heroes' areas that stay on the road take their place in the order\n"); b=s.index("	-- a copied technique wears a breath of the curse",a)
s=s[:a]+s[b:]
open(p,'w',encoding='utf-8',newline='\n').write(s); print(len(s.encode()))
