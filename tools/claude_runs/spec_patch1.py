"""spectate + surgeon fix, server side (src only)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
def edit(f,pairs):
    p=os.path.join(R,'src',f); s=open(p,encoding='utf-8').read()
    for a,b in pairs:
        assert s.count(a)==1,(f,s.count(a),a[:90]); s=s.replace(a,b)
    open(p,'w',encoding='utf-8',newline='\n').write(s); print(f,len(s.encode()))
edit('Shared/Remotes.luau',[('\t"FusionVote",\n','\t"FusionVote",\n\t"ToggleSpectate",\n')])

H=open(os.path.join(R,'src/Shared/HeroPowers.luau'),encoding='utf-8').read()
a=H.index('local function surgeonTargetCharge(e: any): number'); b=H.index('function cast.PositionSwap(c)')
H=H[:a]+'''-- One gauge for the whole team, however many surgeons are on it. Each heart it gives makes the next one dearer.
local HEAL_CHARGE, HEAL_CHARGE_EACH = 240, 90 -- alone, and for every teammate (their balls charge it too)
local HEAL_DEARER = 0.35 -- per heart already given in this match
local HEAL_LOCK = 18 -- seconds after a heart in which nothing charges
local function surgeonTargetCharge(e: any): number
	local count = 0
	if e.playerStates then
		for _ in pairs(e.playerStates) do
			count += 1
		end
	end
	local heal = e.powers._surgeonHeal
	return (HEAL_CHARGE + HEAL_CHARGE_EACH * max(0, count - 1)) * (1 + HEAL_DEARER * (heal and heal.given or 0))
end

-- What the screens show of the gauge, nil until a surgeon has opened it. Goes out with the match state.
function HeroPowers.HealGauge(e: any): { Pct: number, Ready: boolean, Rest: number, RestMax: number }?
	local heal = e.powers._surgeonHeal
	if not heal or not heal.active then
		return nil
	end
	return {
		Pct = math.clamp(floor(heal.charge / max(1, heal.target) * 100), 0, 100),
		Ready = heal.charge >= heal.target,
		Rest = max(0, (heal.lockedUntil or 0) - e.clock:Now()),
		RestMax = HEAL_LOCK,
	}
end

function HeroPowers.TryAutoHeal(e: any)
	if not e or not e.running or not e.powers then
		return
	end
	local heal = e.powers._surgeonHeal
	if not heal or not heal.active then
		return
	end
	local now = e.clock:Now()
	if heal.charge >= heal.target and now >= (heal.nextHealAt or 0) and e.hearts and e.maxHearts and e.hearts < e.maxHearts and e.HealHeart then
		heal.charge = 0
		heal.given = (heal.given or 0) + 1
		heal.target = surgeonTargetCharge(e)
		heal.nextHealAt = now + (heal.cooldown or 35)
		heal.lockedUntil = now + HEAL_LOCK
		e:HealHeart(1)
		local c = heal.blessing -- an awakened surgeon's heart comes with more, for everybody
		if c and e.playerStates then
			for _, pState in e.playerStates do
				pState.energy = min(GameConfig.ENERGY_MAX, pState.energy + aw(c).HealEnergy)
				pState.cleanseImmuneUntil = max(pState.cleanseImmuneUntil or 0, now + aw(c).HealImmune)
				fx(c, "awheal", pState.x or 0, GameConfig.PADDLE_Z, { Radius = 5, Time = aw(c).HealImmune })
			end
		end
	end
end

function HeroPowers.AddHealCharge(e: any, amount: number, inDome: boolean?)
	if not e or not e.running or not e.powers or amount <= 0 then
		return
	end
	local heal = e.powers._surgeonHeal
	if not heal or not heal.active then
		return
	end
	if e.clock:Now() >= (heal.lockedUntil or 0) then
		heal.target = surgeonTargetCharge(e)
		local gain = (inDome and floor(amount * 1.6 + 0.5) or amount) * (heal.gain or 1)
		heal.charge = min(heal.target, heal.charge + gain)
	end
	HeroPowers.TryAutoHeal(e)
end

'''+H[b:]
def r(a,b):
    global H
    assert H.count(a)==1,(H.count(a),a[:80]); H=H.replace(a,b)
r('''	local time = aw(c).DomeTime or 8.5
	lasting(''','''	local time = aw(c).DomeTime or 8.5
	local fresh = HeroPowers.SurgeonDome(c.e) == nil -- a second dome on top of a standing one charges nothing
	lasting(''')
r('''	HeroPowers.AddHealCharge(c.e, 12, false)
''','''	if fresh then
		HeroPowers.AddHealCharge(c.e, 12, false)
	end
''')
a=H.index('function HeroPowers.GetSurgeonDome(e: any, ball: any): any?'); b=H.index('-- ตรวจว่าบอลอยู่ในโดมผ่าตัดของ SpottedSurgeon (E/R) หรือไม่')
H=H[:a]+'''-- Never more than one: domes standing in each other do not add up, the widest around the ball counts.
local function domes(e: any): { any }
	local list = {}
	local now = e.clock:Now()
	for k, s in pairs(e.powers) do
		if type(k) == "string" and string.sub(k, 1, 10) == "piercezone" and type(s) == "table" and now < (s.untilT or 0) then
			table.insert(list, s)
		end
	end
	return list
end
function HeroPowers.GetSurgeonDome(e: any, ball: any): any?
	if not e or not e.powers or not e.clock then
		return nil
	end
	local best: any = nil
	for _, s in domes(e) do
		if (ball.x - s.x) ^ 2 + (ball.z - s.z) ^ 2 <= s.r * s.r then
			if not best or s.r > best.r or (s.r == best.r and (s.bounces or 4) > (best.bounces or 4)) then
				best = s
			end
		end
	end
	return best
end

-- The dome as the screens draw it: as wide as the widest that stands, until the last one ends. `Left` is match time,
-- which waits through cutscenes, so it goes out with every match state. nil the moment none works any more.
function HeroPowers.SurgeonDome(e: any): { X: number, Z: number, R: number, Left: number }?
	local now, out = e.clock:Now(), nil :: any
	for _, s in domes(e) do
		out = out or { X = e.arenaOrigin.X + s.x, Z = e.arenaOrigin.Z + s.z, R = 0, Left = 0 }
		out.R, out.Left = max(out.R, s.r), max(out.Left, s.untilT - now)
	end
	return out
end

'''+H[b:]
open(os.path.join(R,'src/Shared/HeroPowers.luau'),'w',encoding='utf-8',newline='\n').write(H); print('HeroPowers',len(H.encode()))

edit('Server/BreakoutEngine.luau',[('''	self.fusionState = nil :: any -- what''','''	self.watchers = {} :: { [Player]: boolean } -- people in the lobby who asked to look on, see MatchManager
	self.fusionState = nil :: any -- what'''),
('''-- are standing in the lobby.
function BreakoutEngine:FireMatch(remote: RemoteEvent, ...: any)
	for player in pairs(self.playerStates) do
		if player.Parent == Players then
			remote:FireClient(player, ...)
		end
	end
''','''-- are standing in the lobby. Those who chose to watch get the effects and warnings, never a cutscene.
function BreakoutEngine:FireMatch(remote: RemoteEvent, ...: any)
	for player in pairs(self.playerStates) do
		if player.Parent == Players then
			remote:FireClient(player, ...)
		end
	end
	if remote == Remotes.CutsceneEvent then
		self.scene = (...) -- its name is all a watcher is told
		return
	end
	for player in self.watchers do
		if player.Parent == Players and not self.playerStates[player] then
			remote:FireClient(player, ...)
		end
	end
'''),
])
edit('Server/MatchManager.luau',[
('''local currentEngine: any = nil
''','''local spectators: { [Player]: boolean } = {} -- in the lobby, looking on at the running match because they asked to
local currentEngine: any = nil
'''),
('''local function cleanupMatchObjects()
''','''-- What a spectator's client keeps loaded: the arena, 900 studs from where they stand.
local function spectateFocus(): BasePart
	local arena = getEffectsFolder().Parent :: Instance
	local p = arena:FindFirstChild("SpectateFocus")
	if p and p:IsA("BasePart") then
		return p
	end
	local n = Instance.new("Part")
	n.Name, n.Anchored, n.CanCollide, n.CanTouch, n.CanQuery, n.Transparency = "SpectateFocus", true, false, false, false, 1
	n.Size, n.Position = Vector3.one, GameConfig.ARENA_ORIGIN
	n.Parent = arena
	return n
end
local function setSpectating(player: Player, on: boolean)
	if on == (spectators[player] == true) then
		return
	end
	spectators[player] = on or nil
	if player.Parent == Players then
		player.ReplicationFocus = on and spectateFocus() or nil
	end
end

local function cleanupMatchObjects()
	for player in table.clone(spectators) do -- nothing left to look at
		setSpectating(player, false)
	end
'''),
('''	currentBossAI = BOSSES[rules.Stage.Boss].new(''','''	currentEngine.watchers = spectators
	currentBossAI = BOSSES[rules.Stage.Boss].new('''),
('''local function addPlayerToMatch(player: Player, slotIndex: number, totalSlots: number, circleAt: Vector3?)
	if activePlayers[player] then
		return
	end
''','''local function addPlayerToMatch(player: Player, slotIndex: number, totalSlots: number, circleAt: Vector3?)
	if activePlayers[player] then
		return
	end
	setSpectating(player, false)
'''),
('''	for _, p in team do
		travelling[p] = "Raid"
	end
''','''	for _, p in team do
		travelling[p] = "Raid"
		setSpectating(p, false)
	end
'''),
('''	local ready = circles:Step(dt, whereabouts())
''','''	local ready = circles:Step(dt, whereabouts())
	for player in table.clone(spectators) do
		if circles:Of(player) then -- they walked into a circle: their own match comes first
			setSpectating(player, false)
		end
	end
'''),
('''	local gathering: any = nil
	if raid''','''	local frozen = currentEngine ~= nil and currentEngine:IsFrozen()
	local dome = currentEngine and HeroPowers.SurgeonDome(currentEngine)
	local watching: any = nil -- the same for every spectator, and nothing of anybody's own
	if next(spectators) and matchState == "Playing" then
		local scene = frozen and currentEngine.scene or nil
		watching = {
			State = matchState,
			Spectating = true,
			Team = rules.Team,
			Stage = rules.Stage.Id,
			Ice = currentBossAI and currentBossAI.ice,
			BossHP = bossHP,
			BossMaxHP = bossMaxHP,
			Phase = phase,
			Hearts = hearts,
			MaxHearts = maxHearts,
			Combo = combo,
			Endless = noEnd,
			Frozen = frozen,
			Dome = dome,
			Scene = scene and scene.Name and { Name = scene.Name, Color = scene.Color } or nil,
			Players = perPlayerSummary,
		}
	end
	local gathering: any = nil
	if raid'''),
('''				Combo = combo,
				TeamGauge = math''','''				Combo = combo,
				Frozen = frozen,
				Dome = dome,
				Heal = currentEngine and HeroPowers.HealGauge(currentEngine),
				TeamGauge = math'''),
('''				NotCounted = outcome ~= nil and helped,
			})
		else
''','''				NotCounted = outcome ~= nil and helped,
			})
		elseif watching and spectators[player] then
			stateRemote:FireClient(player, watching)
		else
'''),
('''				Travelling = travelling[player],
''','''				Travelling = travelling[player],
				MatchRunning = matchState == "Playing",
'''),
('''	local leaveQueueRemote = Remotes.LeaveQueue''',''';(Remotes.ToggleSpectate :: RemoteEvent).OnServerEvent:Connect(function(player: Player, on: any)
		if type(on) ~= "boolean" or not allowRemote(player, "ToggleSpectate", 0.3) then
			return
		end
		if not on then
			setSpectating(player, false)
		elseif matchState == "Playing" and currentEngine and not activePlayers[player] and not travelling[player] and not circles:Of(player) then
			setSpectating(player, true)
		end
	end)

	local leaveQueueRemote = Remotes.LeaveQueue'''),
('''		toldAt[player] = nil
		circles:Remove(player)''','''		toldAt[player] = nil
		spectators[player] = nil
		circles:Remove(player)'''),
])
p=os.path.join(R,'src/Server/MatchManager.luau'); s=open(p,encoding='utf-8').read().replace('\n;(Remotes.ToggleSpectate','\n\t;(Remotes.ToggleSpectate').replace('\t\t;(Remotes.ToggleSpectate','\t;(Remotes.ToggleSpectate'); open(p,'w',encoding='utf-8',newline='\n').write(s)
