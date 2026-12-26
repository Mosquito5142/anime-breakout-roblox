"""cg_patch.py : แก้ไฟล์ src ของงาน CoopGrey (รันครั้งเดียว)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))+'/src/Client/'
def ed(f,*pairs):
    raw=open(R+f,encoding='utf-8',newline='').read(); crlf='\r\n' in raw; s=raw.replace('\r\n','\n')
    for a,b in pairs:
        assert s.count(a)==1,(f,s.count(a),a[:80]); s=s.replace(a,b)
    open(R+f,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if crlf else s)
ed('BallView.client.luau',
('local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))\n','local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))\nlocal MateGrey = require(script.Parent:WaitForChild("MateGrey"))\n'),
('type View = { aura','type View = { coat: MateGrey.Coat, grey: boolean, aura'),
('local v: View = { part = part,','local v: View = { coat = MateGrey.Coat(), grey = false, part = part,'),
('''local function tornado(v: View''','''-- ฮีโร่ของเพื่อนเป็นสีเทาจางๆ (รวมร่างแปลง โคลน หาง และแสงของลูกบอล) คัตซีนและนอกแมตช์ได้สีเดิมคืน
local MATE_TRAIL, MATE_TRAIL_FADE = ColorSequence.new(MateGrey.Grey(150)), NumberSequence.new(0.7, 1)
local function mateLook(v: View)
	v.grey = MateGrey.On() and MateGrey.IsMate(v.part)
	if not v.grey then
		if next(v.coat.looks) then
			MateGrey.Clear(v.coat)
		end
		return
	end
	local coat, paint = v.coat, MateGrey.Paint
	if v.rig then
		MateGrey.Model(coat, v.rig.model)
	end
	if v.blade then
		paint(coat, v.blade, "Material", Enum.Material.SmoothPlastic)
		paint(coat, v.blade, "Color", MateGrey.Grey(150))
		paint(coat, v.blade, "LocalTransparencyModifier", MateGrey.FADE)
		local rim = v.blade:FindFirstChildOfClass("Highlight")
		if rim then
			paint(coat, rim, "OutlineColor", MateGrey.Grey(150))
			paint(coat, rim, "OutlineTransparency", 0.5)
		end
	end
	local trail: Trail = v.trail.Trail
	paint(coat, trail, "Color", MATE_TRAIL)
	paint(coat, trail, "Transparency", MATE_TRAIL_FADE)
	paint(coat, trail, "LightEmission", 0)
	local light = v.part:FindFirstChildOfClass("PointLight")
	if light then
		paint(coat, light, "Enabled", false)
	end
end
-- ก่อนเปิดคัตซีน: คืนสีจริงให้ทุกตัวทันที ฉากจะได้ไม่จำสีเทาไปใช้
local function trueColours()
	for _, v in views do
		MateGrey.Clear(v.coat)
	end
end

local function tornado(v: View'''),
('''	if v.tornado then
		local t = os.clock()
		for i, l in v.tornado do
''','''	if v.tornado then
		local t = os.clock()
		for i, l in v.tornado do
			l.m.LocalTransparencyModifier = v.grey and MateGrey.FX_FADE or 0
'''),
('''		f.m.Size = FLAME_BASE * Vector3.new(w, len, w)
''','''		f.m.LocalTransparencyModifier = v.grey and MateGrey.FX_FADE or 0
		f.m.Size = FLAME_BASE * Vector3.new(w, len, w)
'''),
('''		halo.Transparency = own and 0 or 0.3
	end
''','''		halo.Transparency = own and 0 or 0.3
	end
	if v.grey then
		halo.Color, halo.Transparency = MateGrey.Grey(150), 0.6
	end
'''),
('''		v.aura.Color = boost
''','''		v.aura.Color = v.grey and MateGrey.Tone(boost) or boost
		v.aura.LocalTransparencyModifier = v.grey and 0.5 or 0
'''),
('''		v.trail.CFrame = CFrame.new(v.pos)
		if v.rig then
''','''		v.trail.CFrame = CFrame.new(v.pos)
		v.grey = MateGrey.On() and MateGrey.IsMate(part)
		if v.rig then
'''),
('''			comet(v, striking, AwakeningFX.Tint(part) or part:GetAttribute("StrikeColor") or part.Color)
''','''			local burn: Color3 = AwakeningFX.Tint(part) or part:GetAttribute("StrikeColor") or part.Color
			comet(v, striking, v.grey and MateGrey.Tone(burn) or burn)
'''),
('''				v.tag.Enabled = not SkillShow.Active -- names have no place in a cutscene
''','''				v.tag.Enabled = not SkillShow.Active -- names have no place in a cutscene
				if v.grey then
					(v.tag:FindFirstChildOfClass("TextLabel") :: TextLabel).TextColor3 = MateGrey.Grey(205)
				end
'''),
('AwakeningFX.Follow(part, v.pos, part.Size.X / 2, not v.rig.puppet)','AwakeningFX.Follow(part, v.pos, part.Size.X / 2, not v.rig.puppet and not v.grey)'),
('''AwakeningFX.Mods(part).CycloneRadius or 6, Color3.fromHex("35F08A"))
''','''AwakeningFX.Mods(part).CycloneRadius or 6, v.grey and MateGrey.Tone(Color3.fromHex("35F08A")) or Color3.fromHex("35F08A"))
'''),
('''			v.blade.CFrame = CFrame.new(v.pos) * CFrame.Angles(0, t * 18, 0)
		end
''','''			v.blade.CFrame = CFrame.new(v.pos) * CFrame.Angles(0, t * 18, 0)
		end
		mateLook(v) -- หลังสุด: ร่างที่เพิ่งเปลี่ยนในเฟรมนี้ก็เทาทันที
'''),
('''	data.Elapsed = os.clock() - t0
''','''	data.Elapsed = os.clock() - t0
	trueColours()
'''),
('local rig = rigNear(data.BallId, data.Position)','local rig, ball = rigNear(data.BallId, data.Position)'),
('data.Color or Color3.fromHex("35F08A")\n','data.Color or Color3.fromHex("35F08A")\n			if ball and MateGrey.On() and MateGrey.IsMate(ball) then\n				tint = MateGrey.Tone(tint)\n			end\n'),
)
ed('PowerFX.client.luau',('		kinds[d.Kind](d.Position, d.Color, d)\n','''		require(script.Parent:WaitForChild("MateGrey")).Cast(d, function(q: any) -- ของเพื่อนสีซีดและจางลง
			kinds[q.Kind](q.Position, q.Color, q)
		end)
'''))
ed('VFXController.client.luau',
('		fn(data, typeof(data.Position) == "Vector3" and data.Position or GameConfig.ARENA_ORIGIN)\n','''		local function draw(d: any)
			fn(d, typeof(d.Position) == "Vector3" and d.Position or GameConfig.ARENA_ORIGIN)
		end
		if kind == "TeamCast" or kind == "Dash" or kind == "SkillLaunch" or kind == "SkillStrike" then
			require(script.Parent:WaitForChild("MateGrey")).Cast(data, draw) -- ของเพื่อนสีซีดและจางลง
		else
			draw(data)
		end
'''))
s=open(R+'MatchExitAndFocus.client.luau',encoding='utf-8').read()
i=s.index('type Look = {'); j=s.index('local mateTags:')
s=s[:i]+'local coat = MateGrey.Coat() -- ไม้ของเพื่อน\nlocal avatars: { [Player]: { char: Model, coat: MateGrey.Coat } } = {} -- ตัวผู้เล่นของเพื่อนที่ยืนอยู่หลังไม้\nlocal avatarsAt = 0\n'+s[j:]
i=s.index('-- ถ้าเซิร์ฟเวอร์ตั้งค่าใหม่กลางแมตช์'); j=s.index('local function clearFocusDecor()')
s=s[:i]+'''local function paint(o: Instance, prop: string, value: any)
	MateGrey.Paint(coat, o, prop, value)
end

local function clearAvatars()
	for _, a in avatars do
		MateGrey.Clear(a.coat)
	end
	table.clear(avatars)
end

-- ตัวผู้เล่นของเพื่อนกับอาวุธที่ถือ: เทาเหมือนฮีโร่ มีหลายชิ้นและแทบไม่เปลี่ยน จึงตรวจแค่ 4 ครั้งต่อวินาที
local function greyAvatars(fx: Instance)
	if not MateGrey.On() then -- คัตซีนได้สีจริง
		clearAvatars()
		avatarsAt = 0
		return
	end
	if os.clock() < avatarsAt then
		return
	end
	avatarsAt = os.clock() + 0.25
	for mate, a in avatars do
		if mate.Character ~= a.char or not fx:FindFirstChild(PREFIX .. mate.UserId) then
			MateGrey.Clear(a.coat)
			avatars[mate] = nil
		end
	end
	for _, mate in Players:GetPlayers() do
		local char = mate.Character
		if mate ~= player and char and fx:FindFirstChild(PREFIX .. mate.UserId) then
			local a = avatars[mate] or { char = char, coat = MateGrey.Coat() }
			avatars[mate] = a
			MateGrey.Model(a.coat, char)
		end
	end
end

'''+s[j:]
for a,b in (('''	for o in table.clone(greyed) do
		restore(o)
	end
''','''	MateGrey.Clear(coat)
	clearAvatars()
'''),('''	for o in greyed do
		if not o:IsDescendantOf(fx) then
			greyed[o] = nil
''','''	for o in coat.looks do
		if not o:IsDescendantOf(fx) then
			coat.looks[o] = nil
'''),('''				greyMate(child)
			end
		end
	end
''','''				greyMate(child)
			end
		end
	end
	greyAvatars(fx)
'''),('local Remotes = require(Shared:WaitForChild("Remotes"))\n','local Remotes = require(Shared:WaitForChild("Remotes"))\nlocal MateGrey = require(script.Parent:WaitForChild("MateGrey"))\n'),
("-- 2) Co-op: teammates' paddles turn grey on this screen only;","-- 2) Co-op: teammates' paddles and avatars turn grey on this screen only (their heroes: BallView);")):
    assert s.count(a)==1,a[:60]; s=s.replace(a,b)
open(R+'MatchExitAndFocus.client.luau','w',encoding='utf-8',newline='').write(s)
