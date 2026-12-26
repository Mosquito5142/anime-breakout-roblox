R='C:/Users/PC/Desktop/CODE/MCPROBLOX/'
p=R+'src/Client/AwakeningFX.luau'; b=open(p,'rb').read().decode('utf8'); c='\r\n' in b; t=b.replace('\r\n','\n')
def r(x,y,n=1):
    global t
    assert t.count(x)==n,(t.count(x),x[:80]); t=t.replace(x,y)
r('''-- upright and leaning to the camera above the shields, whichever way he goes
local function screen(at: CFrame, up: number, back: number): CFrame
	return CFrame.new(at.Position + V(0, up, -back)) * CFrame.Angles(math.rad(58), 0, 0)
end
''','''-- Where the lens is, seen from him: in play it hangs above the shields, a scene takes it anywhere.
local PLAY_LENS = V(0, 0, 1)
local lens, staged = PLAY_LENS, false
-- upright, its Y axis to the lens, `back` behind him
local function screen(at: CFrame, up: number, back: number): CFrame
	return CFrame.lookAt(at.Position, at.Position + lens) * CFrame.new(0, up, back) * CFrame.Angles(math.rad(staged and -84 or -58), 0, 0)
end
''')
r('''			local w = r * (1.5 + 2 * (1 - (1 - k) ^ 2))
''','''			local w = r * (1.5 + (staged and 1 or 2) * (1 - (1 - k) ^ 2)) -- a low lens would see nothing but the edge of a wide one
''')
r('''		signs[a.s.sign].draw(a.sign, CFrame.lookAt(floor, floor + a.way), radius, t)
''','''		signs[a.s.sign].draw(a.sign, CFrame.lookAt(floor, floor + (staged and lens or a.way)), radius, t)
		if staged then -- nothing of it passes between the lens and his face
			for _, p in a.sign do
				if p.Position.Y > floor.Y + radius * 0.4 and (p.Position - floor):Dot(lens) > radius * -0.1 then
					p.CFrame = AWAY
				end
			end
		end
''')
r('''				aura.shown = true
				draw(aura, feet, size, t)
''','''				aura.shown = true
				local eye = (workspace.CurrentCamera :: Camera).CFrame.Position - feet
				local flat = V(eye.X, 0, eye.Z)
				lens, staged = flat.Magnitude > 0.1 and flat.Unit or PLAY_LENS, true
				draw(aura, feet, size, t)
				lens, staged = PLAY_LENS, false
''')
# farther behind him, so that a big head does not swallow it
r('* CFrame.new(0, r * (1.7 + 0.35 * tail + 0.12 * math.sin(t * 7 + i * 1.9)), r * (0.95 + tail * 0.5))','* CFrame.new(0, r * (1.5 + 0.5 * tail + 0.12 * math.sin(t * 7 + i * 1.9)), r * (1.25 + tail * 0.5))')
open(p,'wb').write((t.replace('\n','\r\n') if c else t).encode('utf8'))
