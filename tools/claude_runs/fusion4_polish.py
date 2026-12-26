p='src/Client/FusionShowW4.luau'; s=open(p,encoding='utf-8',newline='').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
# explosion: a cluster of lobes, ink behind (seen from the lens), the outer shells go first
i=s.index("	-- a ball of fire in flat colours"); j=s.index("		FX.Star(CFrame.new(at + V(0, 0, r * 0.9)), r * 1.5, color, 0.3)")
s=s[:i]+'''	-- a cluster of fire in flat colours: ink behind, the hot heart nearest to the lens, wherever that is
	local function burst(at: Vector3, r: number, color: Color3, t: number?)
		local life = t or 0.45
		local eye = CFrame.lookAt(at, (Workspace.CurrentCamera :: Camera).CFrame.Position)
		for lobe = 0, 7 do
			local a = lobe * 2 * pi / 7 + rng:NextNumber(-0.25, 0.25)
			local far = lobe == 0 and 0 or r * rng:NextNumber(0.55, 0.75)
			local size = (lobe == 0 and 0.72 or rng:NextNumber(0.38, 0.52)) * r
			for i, l: any in { { 1, INK, 0.36 }, { 0.9, color, 0.62 }, { 0.66, EMBER, 0.56 }, { 0.42, HOT, 0.5 } } do
				local depth = -(i - 1) * size * 0.34
				local q = FX.Ball(at, size * 0.4, l[2], 0)
				FX.Tween(q, life * 0.35, { Size = V(2, 2, 2) * size * l[1], CFrame = eye * CFrame.new(cos(a) * far, sin(a) * far * 0.85, depth) }, "Quart")
				task.delay(life * l[3], FX.Fade, q, life * 0.38, { Size = V(0.1, 0.1, 0.1), Transparency = 0 }, "Quad", "In")
			end
		end
'''+s[j:]
# ribbon: thinner rim, so its underside is not a black band
r("thick * (j == 1 and 1.45 or j == 2 and 1 or 0.34), thick * (j == 1 and 0.8 or j == 2 and 0.7 or 0.5))","thick * (j == 1 and 1.3 or j == 2 and 1 or 0.34), thick * (j == 1 and 0.3 or j == 2 and 0.7 or 0.8))")
r("local lift = V(0, 0.1, 0.16) * (j - 1) * w","local lift = V(0, 0.06, 0.1) * (j - 1) * w")
# GaleBlast
r('neck = P.Solid(m, "tube", BONE)','neck = P.Solid(m, "tube", hex("5B5560"))')
r("b.neck.Size, b.neck.CFrame = V(0.9 * s, 0.9 * s, 0.9 * s)","b.neck.Size, b.neck.CFrame = V(0.6 * s, 1.1 * s, 1.1 * s)")
r("local e = (0.8 + 0.3 * sin(t * 24 + i) + heat) * s","local e = (0.6 + 0.2 * sin(t * 24 + i) + heat) * s")
r("CFrame.new(at + V(0, d * 0.55 + 0.9 * s, 0))","CFrame.new(at + V(0, d * 0.55 + 0.6 * s, 0))")
r("gp.rh, gp.lh = reach(1.4, -0.05, 0.4 + pull), reach(-0.55, 0.1, -1.4)","gp.rh, gp.lh = REST_R:Lerp(reach(1.7, 1.2, 0.35, 60), pull), reach(-0.95, -0.6, -1.15)")
r("gp.rh = reach(1.4, -0.05, 1.4):Lerp(","gp.rh = reach(1.7, 1.2, 0.35, 60):Lerp(")
r("FX.Puffs(st + V(cos(a) * 9, 0.4, sin(a) * 7), 1, 2, 1.4,","FX.Puffs(st + V(cos(a) * 9, 0.4, 3 + sin(a) * 4), 1, 2, 1.1,")
r("FX.Puffs(V(rng:NextNumber(-22, 22), FLOOR + 0.6, z), 2, 5, 1.7,","FX.Puffs(V(rng:NextNumber(-22, 22), FLOOR + 0.6, math.min(z, st.Z - 8)), 2, 5, 1.4,")
# FlashFreeze
r("bp.rh, bp.lh = reach(0.35, -0.1, -1.25), reach(-0.35, -0.05, -1.3)","bp.rh, bp.lh = reach(0.35, -0.75, -1.15), reach(-0.35, -0.68, -1.2)")
# ZeroFlameWaltz
r("cam(spotS + V(4 - k * 4.4, 3.2, 13 - k * 1.5), spotS + V(1.2 - k * 0.6, 3.8, 0), 52, 4 - k * 5)","cam(spotS + V(3 - k * 3.4, 3.2, 14 - k * 1.5), spotS + V(2 - k * 0.6, 3.8, 0), 56, 4 - k * 5)")
r("fp.cf = body(spotF, pi + 0.5, fp.scale)\n			local mid","fp.cf = body(spotF, pi - 0.35, fp.scale)\n			local mid")
# ThunderWaterWyrm
r("awake and 0.05 or 0.5 + 2 * smooth(k / 0.62) + 0.12 * sin(t * 9)","awake and 0.05 or 0.4 + 1.3 * smooth(k / 0.62) + 0.08 * sin(t * 9)")
r("CFrame.new(nose + V(-d * 0.3, -d * 0.1, d * 0.42))","CFrame.new(nose + V(-d * 0.42, -d * 0.3, d * 0.42))")
r("CFrame.new(nose + V(-d * 0.45, d * 0.18, d * 0.86))","CFrame.new(nose + V(-d * 0.6, -d * 0.02, d * 0.82))")
r("cp.rh = hold(V(0.95, 0.1, -1.15), V(-0.95, 0.12, -0.25))","cp.rh = hold(V(1.05, -0.65, -1.05), V(-0.95, 0.12, -0.25))")
r("cp.lh = reach(-0.35, 0.05, -1.3, 0, 40)","cp.lh = reach(-0.5, -0.75, -1.15, 0, 40)")
r("return spotC + V(cos(a) * (4.6 - u * 1.6), 0.4 + u * 7, sin(a) * (4.6 - u * 1.6))","return spotC + V(cos(a) * (5 - u * 1.2), 0.4 + u * 2, sin(a) * (5 - u * 1.2)) -- below his face")
r("			cam(V(-13 + sin(k * 5) * 5, FLOOR + 14 - k * 2, foot0 + 13 - go * 0.62), V(0, FLOOR + 5 + k * 2, lerp(z - 5, BOSS.Z, 0.35)), 66, 6 - k * 11)",
'''			local nose = strand(1)(go + 1.5)
			if k < 0.5 then -- ahead of them, eye to eye; then from behind, into him
				cam(V(-15 + k * 6, FLOOR + 6.5, nose.Z - 15 + k * 6), nose + V(1, 0.5, 4), 60, 7 - k * 8)
			else
				cam(V(-15 + k * 6, FLOOR + 15 - k * 2, z + 19 - k * 5), V(0, FLOOR + 5 + k * 2, lerp(z - 5, BOSS.Z, 0.35)), 66, 6 - k * 11)
			end''')
open(p,'w',encoding='utf-8',newline='').write(s)
