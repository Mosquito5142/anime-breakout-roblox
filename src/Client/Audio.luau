--!strict
-- Everything the player hears.
--   effects -> soften highs -> [Effects fader] --\
--   music   -> [Music fader] -> duck -----------> [Master fader] -> limiter -> speakers
-- Clips come from Roblox's own library (Pro Sound Effects) and its licensed music. Each was measured
-- (peak, loudness, where the sound really starts), so every one plays at about the same level.

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Audio = { Levels = { Master = 1, Music = 0.6, Effects = 0.8 } }

------------------------------------------------------------------- the mixer
local rack = Instance.new("Folder")
rack.Name = "Audio"
rack.Parent = SoundService

local function node(class: string, name: string): any
	local n = Instance.new(class)
	n.Name = name
	n.Parent = rack
	return n
end
local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = from, to
	w.Parent = to
end

local output = node("AudioDeviceOutput", "Speakers")
local limiter = node("AudioLimiter", "Limiter")
limiter.MaxLevel, limiter.Release = -5, 0.12 -- however many techniques land at once, it never gets louder than this
local master = node("AudioFader", "Master")
local musicBus = node("AudioFader", "Music")
local duck = node("AudioFader", "Duck")
local effectsBus = node("AudioFader", "Effects")
local soften = node("AudioEqualizer", "Soften")
soften.HighGain = -5 -- the sharp top end is what hurts on headphones
wire(soften, effectsBus)
wire(effectsBus, master)
wire(musicBus, duck)
wire(duck, master)
wire(master, limiter)
wire(limiter, output)

-- Footsteps and other stock character sounds are plain Sounds: they follow the Effects slider too.
local stock = Instance.new("SoundGroup")
stock.Name = "StockEffects"
stock.Parent = SoundService
local function adopt(d: Instance)
	if d:IsA("Sound") then
		d.SoundGroup = stock
	end
end
workspace.DescendantAdded:Connect(adopt)
for _, d in workspace:GetDescendants() do
	adopt(d)
end

local function curve(v: number): number
	return v ^ 1.6 -- ears are not linear: half way along the slider should sound half as loud
end
function Audio.Set(name: string, value: number)
	local v = math.clamp(value, 0, 1)
	;(Audio.Levels :: any)[name] = v
	local l = Audio.Levels
	master.Volume, musicBus.Volume, effectsBus.Volume = curve(l.Master), curve(l.Music), curve(l.Effects)
	stock.Volume = curve(l.Master) * curve(l.Effects)
end
Audio.Set("Master", Audio.Levels.Master)

------------------------------------------------------------------- the clips
-- { asset, measured loudness, measured peak, where the sound starts }
local BANK: { [string]: { { number } } } = {
	blast = { { 9114363540, 0.16, 0.48, 0 }, { 9114362625, 0.08, 0.23, 0 }, { 9114086455, 0.22, 0.64, 0 } },
	blastBig = { { 9120705982, 0.28, 0.99, 0.02 }, { 9120769331, 0.43, 0.95, 0.24 } },
	sub = { { 9116329927, 0.30, 0.68, 0.09 }, { 9116329674, 0.18, 0.41, 0.12 } },
	fireBlast = { { 9117986652, 0.26, 0.93, 0.2 }, { 9117984812, 0.26, 0.79, 0.38 }, { 9117983605, 0.24, 0.94, 0.33 }, { 9117985933, 0.15, 0.53, 0.25 } },
	fireWhoosh = { { 9114446277, 0.14, 0.50, 0.16 }, { 9114446852, 0.07, 0.37, 0.09 }, { 9117987817, 0.21, 0.58, 0.08 }, { 9117988736, 0.16, 0.44, 0.07 } },
	thunder = { { 9126069469, 0.11, 0.38, 0.26 }, { 9126067628, 0.07, 0.26, 0.13 } },
	zap = { { 9114277402, 0.07, 0.45, 0.1 }, { 9114277338, 0.09, 0.47, 0.09 }, { 9114277757, 0.06, 0.31, 0 } },
	punch = { { 9117969687, 0.37, 1, 0 }, { 9117969717, 0.45, 1, 0.02 }, { 9117969878, 0.45, 1, 0 }, { 9117969892, 0.45, 1, 0.02 } },
	swing = { { 9120742716, 0.23, 0.73, 0.04 }, { 9120742903, 0.14, 0.44, 0.06 }, { 9120742729, 0.11, 0.34, 0.08 }, { 9120709477, 0.08, 0.30, 0.17 } },
	slash = { { 9119749145, 0.16, 0.76, 0 }, { 9119751240, 0.06, 0.20, 0.38 }, { 9119752176, 0.05, 0.21, 0.41 } },
	cleave = { { 9119747138, 0.18, 0.83, 0.02 } },
	steel = { { 9119751819, 0.07, 0.23, 0.52 }, { 9119753208, 0.07, 0.23, 0.52 } },
	energyBlast = { { 9116384485, 0.33, 0.81, 0.08 }, { 9114315023, 0.22, 0.66, 0.2 } },
	charge = { { 9119816710, 0.07, 0.26, 0.3 }, { 9114340693, 0.12, 0.33, 0.5 } },
	void = { { 9126102694, 0.25, 0.58, 0.18 } },
	ice = { { 9114855870, 0.10, 0.48, 0.14 }, { 9114856300, 0.13, 0.51, 0.34 }, { 9114856304, 0.09, 0.55, 0.31 } },
	iceCrack = { { 9114858583, 0.21, 0.99, 0.14 } },
	rock = { { 9125869495, 0.04, 0.20, 0 }, { 9125869504, 0.03, 0.19, 0 }, { 9114086455, 0.22, 0.64, 0 } },
	wind = { { 9120718279, 0.17, 0.57, 0.36 }, { 9126228631, 0.21, 0.68, 0.42 }, { 9120704346, 0.23, 0.80, 0.22 } },
	thump = { { 9120728815, 0.17, 0.67, 0.07 }, { 9120729007, 0.14, 0.41, 0.05 }, { 9120729339, 0.18, 0.59, 0.06 } },
	bounce = { { 9119322058, 0.04, 0.27, 0.02 } },
	pop = { { 9113537815, 0.14, 0.58, 0.04 } },
	tick = { { 9118139405, 0.06, 0.44, 0 }, { 9118138693, 0.05, 0.40, 0 } },
	chime = { { 9116393976, 0.14, 0.51, 0.08 } },
	hurt = { { 9126088284, 0.07, 0.15, 0 } },
	water = { { 9120585252, 0.12, 0.44, 0.1 } },
}
local LOUD = 0.13 -- what every clip is brought to
local PEAK = 0.55
local TRIM: { [string]: number } = { tick = 0.55, bounce = 0.45, pop = 0.6, zap = 0.7, slash = 0.75, cleave = 0.85, steel = 0.6, ice = 0.8, iceCrack = 0.7, swing = 0.8, wind = 0.8, rock = 0.6, blastBig = 1.2, sub = 1.1 }

local REST: { [string]: number } = { void = 0.7, charge = 0.6, wind = 0.35, fireWhoosh = 0.3, thunder = 0.2, cleave = 0.12, hurt = 0.3 } -- long sounds are not started over before this

-- What a scene's plain words ("boom", "wind"…) mean for each kind of technique.
local PLAIN: { [string]: string } = { boom = "blast", slash = "slash", lunge = "swing", draw = "steel", jump = "pop", land = "thump", wind = "wind", tick = "tick", water = "water" }
local VOICES: { [string]: { [string]: string } } = {
	Fire = { boom = "fireBlast", wind = "fireWhoosh", lunge = "fireWhoosh", draw = "charge" },
	Lightning = { boom = "thunder", draw = "zap", tick = "zap" },
	Slash = { boom = "cleave" },
	Punch = { boom = "punch", draw = "charge", land = "punch" },
	Energy = { boom = "energyBlast", draw = "charge", wind = "void" },
	Ice = { boom = "ice", draw = "ice", slash = "ice", tick = "iceCrack" },
	Earth = { boom = "rock", land = "rock", draw = "charge" },
}
local BODY = { fireBlast = true, thunder = true, cleave = true, punch = true, energyBlast = true, ice = true, rock = true, blast = true } -- big hits get a soft low end underneath
Audio.Voice = nil :: string? -- set while a technique is on stage

type Clip = { players: { any }, turn: number, gain: number, from: number }
local clips: { [string]: { Clip } } = {}
for role, list in BANK do
	clips[role] = {}
	for i, c in list do
		local clip: Clip = { players = {}, turn = 0, gain = math.min(LOUD / c[2], PEAK / c[3], 3) * (TRIM[role] or 1), from = c[4] }
		for k = 1, 2 do
			local p = node("AudioPlayer", `{role}{i}_{k}`)
			p.Asset = "rbxassetid://" .. string.format("%d", c[1])
			wire(p, soften)
			clip.players[k] = p
		end
		clips[role][i] = clip
	end
end

local last: { [string]: number } = {}
local busy: { [string]: number } = {} -- how much a role was heard just now: repeats step back instead of piling up
local pick: { [string]: number } = {}
local stamp: { [any]: number } = {}

local function play(role: string, pitch: number, volume: number, length: number?)
	local list = clips[role]
	local now = os.clock()
	local gap = now - (last[role] or -10)
	if not list or gap < (REST[role] or 0.05) then
		return
	end
	local heard = (busy[role] or 0) * math.exp(-gap / 0.45)
	busy[role], last[role] = heard + 1, now
	pick[role] = (pick[role] or 0) % #list + 1
	local clip = list[pick[role]]
	clip.turn = clip.turn % #clip.players + 1
	local p = clip.players[clip.turn]
	if not p.IsReady then
		return
	end
	local mine = (stamp[p] or 0) + 1
	stamp[p] = mine
	p:Stop()
	p.Volume = math.min(3, clip.gain * volume / (1 + heard * 0.6))
	p.PlaybackSpeed = pitch
	p.TimePosition = clip.from
	p:Play()
	if length then
		task.delay(length * 0.6, function()
			if stamp[p] == mine then
				TweenService:Create(p, TweenInfo.new(length * 0.4), { Volume = 0 }):Play()
			end
		end)
	end
end

-- `name` is a plain word (its meaning follows Audio.Voice) or the exact name of a clip above.
function Audio.Play(name: string, pitch: number?, volume: number?, length: number?)
	local voice = Audio.Voice and VOICES[Audio.Voice :: string]
	local role = voice and voice[name] or PLAIN[name] or name
	local loud = math.clamp(volume or 1, 0.1, 2) ^ 0.6 -- scenes were written for quiet clips; keep their light and shade, not their shouting
	local speed = math.clamp((pitch or 1) ^ 0.5, 0.75, 1.35)
	play(role, speed, loud, length)
	if BODY[role] and (volume or 1) >= 1 then
		play("sub", speed, loud * 0.6, length)
	end
end

------------------------------------------------------------------- music
-- { asset, measured loudness, where the music ends and the silence begins }
local MUSIC: { [string]: { { number } } } = {
	Lobby = { { 9048510043, 0.142, 172 }, { 9048510771, 0.131, 157 }, { 9048509131, 0.094, 168 } }, -- Lundi Tsotso: Neon Sky, Sail Out, Green Peace
	Match = { { 9038214603, 0.194, 129 }, { 9044545570, 0.258, 177 }, { 1842597087, 0.272, 156 } }, -- Gekido, Night Run, Overcharged
}
local MUSIC_LOUD = 0.1
local current: { set: string, player: any, conn: RBXScriptConnection }? = nil
local nextTrack: { [string]: number } = {}

local function dropTrack(fade: number)
	local c = current
	if c then
		current = nil
		c.conn:Disconnect()
		TweenService:Create(c.player, TweenInfo.new(fade), { Volume = 0 }):Play()
		task.delay(fade + 0.1, c.player.Destroy, c.player)
	end
end

local function startTrack(set: string)
	dropTrack(1.2)
	local list = MUSIC[set]
	nextTrack[set] = (nextTrack[set] or 0) % #list + 1
	local track = list[nextTrack[set]]
	local p = node("AudioPlayer", "Track_" .. set)
	p.Asset = "rbxassetid://" .. string.format("%d", track[1])
	p.Volume = 0
	wire(p, musicBus)
	local conn = RunService.Heartbeat:Connect(function()
		if p.TimePosition >= track[3] then
			startTrack(set)
		end
	end)
	current = { set = set, player = p, conn = conn }
	p:Play()
	TweenService:Create(p, TweenInfo.new(1.5), { Volume = MUSIC_LOUD / track[2] }):Play()
end

function Audio.Music(set: string)
	if MUSIC[set] and (not current or current.set ~= set) then
		startTrack(set)
	end
end

-- Music steps back while a technique has the stage.
function Audio.Duck(on: boolean)
	TweenService:Create(duck, TweenInfo.new(on and 0.25 or 0.9), { Volume = on and 0.45 or 1 }):Play()
end

return Audio
