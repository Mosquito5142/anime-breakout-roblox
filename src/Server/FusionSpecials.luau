--!strict
-- What a designed pair's fusion does on top of its damage (Shared/Fusion.Pairs), and what stays behind after the
-- scene: burning lanes, fields, a stronger team, a weakened boss. Everything runs on match time, so it waits through
-- cutscenes. It lives in engine.fusionState, made when the first special lands and gone with the match.
-- Two specials of one kind never add up: the higher value counts and the time is extended.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fusion = require(Shared:WaitForChild("Fusion"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local HeroPowers = require(Shared:WaitForChild("HeroPowers"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local FusionSpecials = {}

local MIDDLE_Z = -10 -- the middle of the block field
local MAX_TEAM_DMG = 1.6 -- a team buff never lifts a ball's boosts together above this
local AGAIN = 0.5 -- the same pair once more in the same boss phase
local PULSE = 0.5 -- seconds between two signs of life to the clients; they let the picture go out on their own
local EVERYTHING = 999
local BOSS = GameConfig.Boss.ShadowShogun.Position
local SAME_SIZE = 0.5 -- blocks trade places only when they are this close in size, or they would overlap their neighbours
local PRESSED, CRACKED, FLAME = Color3.fromHex("C4202A"), Color3.fromHex("E0A02C"), Color3.fromHex("2ED1A0")
local ICED = Color3.fromHex("A6E6FF") -- a block FlashFreeze holds
local STOPPED = Color3.fromHex("8FE0D8") -- a block whose blows are still to come (StoppedBarrage)
local WALTZ_STEPS, WALTZ_STEP = 36, 0.025 -- the figure eight goes over the field in this many steps, seconds apart
local ECHO_DELAY = 0.22 -- the echo punch lands this long after the ball
local SHADOW_BEHIND = 0.18 -- the shadow is where its ball was this long ago
local SHADOW_REACH, SHADOW_REST = 0.35, 0.3 -- how much closer it comes to a block than its ball, and seconds before the same block again
local MOTE_FALL, MOTE_REACH, MOTE_GRACE = 9, 1.3, 0.25 -- the reel's little orbs: studs a second towards the shields, radius, seconds until one can be taken
local SLAM_DELAY = 0.35 -- the colossus gets up, then his fist comes down
local SAVE_REST = 1 -- seconds before the wheel catches the same ball again: one save for one drop
-- where swords and slashes stand; with fewer of them the first ones are used
local SWORD_SPOTS = { { -8, 8 }, { 8, 8 }, { -18, 16 }, { 18, 16 }, { -27, -8 }, { 27, -8 } } -- the open street and the lanes beside the blocks
local MARK_SPOTS = { { -13, -2 }, { 13, -12 }, { 13, -2 }, { -13, -12 } } -- among the blocks
-- how a weakened boss is marked: colour and width of the ring at his feet
local MARKS: { [string]: { color: Color3, radius: number } } = {
	Vuln = { color = Color3.fromHex("5CF0A0"), radius = 10 },
	Slow = { color = Color3.fromHex("E0489A"), radius = 12 },
	SkillVuln = { color = Color3.fromHex("D93B4E"), radius = 11 },
	Stagger = { color = Color3.fromHex("FFB833"), radius = 13 },
	Summon = { color = Color3.fromHex("78D0FF"), radius = 14 },
}

type Slot = { value: number, untilT: number }
type Hurt = (block: any, damage: number) -> ()
type Zone = {
	kind: string, -- "Lane", "Field" or "River" (the winding water, Fusion.River)
	id: string,
	x: number,
	z: number,
	size: number, -- width of a lane, radius of a field
	untilT: number,
	color: Color3,
	bonus: number, -- extra damage of every ball that hits a block in it
	tick: number, -- damage to every block in it, once a second
	tickAt: number,
	breaks: boolean?, -- its ticks break armour outright
	ignite: number?, -- seconds a ball burns after it was in here
	look: string?, -- the picture, when it is not the plain one of its kind
	surge: number?, -- how much faster a ball flies that was in here, for `surgeFor` seconds
	surgeFor: number?,
	curve: number?, -- how sharply a rising ball bends towards the boss in here, radians a second
	yield: number?, -- blocks that break while it is there give this many times the energy
	zap: { bolts: number, dmg: number, rest: number }?, -- a ball in here sends lightning into the nearest blocks, every `rest` seconds
	key: string?, -- stands in one place only: once more gives it more time instead of a second one
	hurt: Hurt?,
}
type Ice = { id: string, side: number, blocks: { any }, untilT: number, color: Color3, hurt: Hurt }
type Spot = { id: string, x: number, z: number, readyAt: number }
-- something that stands on several spots until its time is up; `use` returns true when a spot is used up
type Stand = { spots: { [number]: Spot }, untilT: number, reach: number, kind: string, color: Color3, use: (spot: Spot, ball: any, now: number) -> boolean }
type Guard = { untilT: number, left: number, color: Color3 }
-- WishBeam: what the team may ask for. Nobody has to answer: then it is the energy
type Vote = { untilT: number, energy: number, hearts: number, votes: { [Player]: string }, color: Color3 }
-- StoppedBarrage: what the balls have done to the blocks while time stood still
type Stop = { untilT: number, bonus: number, marks: { [any]: { dmg: number, hits: number, by: Player? } }, color: Color3 }
type Snow = { untilT: number, slow: number, bonus: number, color: Color3 } -- EclipseSnow
type Dance = { untilT: number, nextAt: number, gap: number, dmg: number, energy: number, members: { Player }, hurt: Hurt, color: Color3 } -- GoldenEclipse
type Wall = { untilT: number, slam: number, members: { Player }, color: Color3 } -- ColossusSpin
type Mote = { id: string, x: number, z: number, readyAt: number, dueAt: number, energy: number, members: { Player }, color: Color3 }
type Reel = { untilT: number, left: number, chance: number, energy: number, reel: number, members: { Player }, color: Color3 } -- LightningReel
type State = {
	snow: Snow?,
	dance: Dance?,
	wall: Wall?,
	reel: Reel?,
	motes: { Mote }, -- what the reel has got out of the blocks and nobody has taken yet
	phaseUsed: { [string]: boolean }, -- pairs that had their full special in this boss phase
	zones: { Zone },
	teamBuffs: { [string]: Slot }, -- Size, Dmg
	bossDebuffs: { [string]: Slot }, -- Vuln, Slow, SkillVuln, Stagger, Summon
	ices: { Ice }, -- FlashFreeze: halves of the field that will burst
	echo: { untilT: number, left: number, dmg: number, color: Color3 }?, -- PerfectLesson
	guard: Guard?, -- SpiritParade
	gale: Guard?, -- BlackBladeGale
	vote: Vote?,
	stop: Stop?,
	stands: { [string]: Stand }, -- RingCovenant, RicochetCross, ShadowLegion
	pulseAt: number,
	nextId: number,
}

local function stateOf(e: any): State
	if not e.fusionState then
		e.fusionState = { phaseUsed = {}, zones = {}, teamBuffs = {}, bossDebuffs = {}, stands = {}, ices = {}, motes = {}, pulseAt = 0, nextId = 0 }
	end
	return e.fusionState
end

local function raise(slots: { [string]: Slot }, key: string, value: number, now: number, seconds: number)
	local old = slots[key]
	if old and now < old.untilT then
		old.value, old.untilT = math.max(old.value, value), math.max(old.untilT, now + seconds)
	else
		slots[key] = { value = value, untilT = now + seconds }
	end
end
local function read(e: any, group: string, key: string): number?
	local slot = e and e.fusionState and e.fusionState[group][key]
	return slot and e.clock:Now() < slot.untilT and slot.value or nil
end

------------------------------------------------------------------ shared with TeamFusion
function FusionSpecials.Fx(e: any, kind: string, x: number, z: number, color: Color3, more: { [string]: any }?)
	local d: { [string]: any } = more or {}
	d.Kind, d.Color = kind, color
	d.Position = Vector3.new(e.arenaOrigin.X + x, e.arenaOrigin.Y, e.arenaOrigin.Z + z)
	;(Remotes.VFXEvent :: RemoteEvent):FireAllClients("Power", d)
end
local fx = FusionSpecials.Fx

-- Everybody who joined and is still here gets their share of the energy the blocks give back.
function FusionSpecials.Breaker(e: any, members: { Player }): Hurt
	local turn = 0
	return function(block, damage)
		if not e.running or block.destroyed then
			return
		end
		local here = {}
		for _, p in members do
			if e.playerStates[p] then
				table.insert(here, p)
			end
		end
		turn += 1
		e:DamageBlock(block, damage, here[(turn - 1) % math.max(1, #here) + 1], true)
	end
end

function FusionSpecials.Standing(e: any): { any }
	local list = {}
	for _, b in e.blocks do
		if not b.destroyed then
			table.insert(list, b)
		end
	end
	return list
end
local standing = FusionSpecials.Standing

------------------------------------------------------------------ helpers
local function armored(block: any): boolean
	local cfg = GameConfig.BlockTypes[block.typeId]
	return (cfg and cfg.Kind or block.typeId) == "Armored"
end
local function covers(zone: Zone, x: number, z: number, half: number): boolean
	if zone.kind == "Lane" then
		return math.abs(x - zone.x) < zone.size / 2 + half
	elseif zone.kind == "River" then
		local mid, slope = Fusion.River(z)
		return math.abs(z) <= Fusion.RIVER_REACH and math.abs(x - mid) <= zone.size / 2 * math.sqrt(1 + slope * slope) + half
	end
	return (x - zone.x) ^ 2 + (z - zone.z) ^ 2 <= zone.size ^ 2
end
local function inside(zone: Zone, block: any): boolean
	return covers(zone, block.x, block.z, block.halfW)
end

-- Energy for everybody in the match.
local function refuel(e: any, energy: number, color: Color3)
	for _, pState in e.playerStates do
		pState.energy = math.min(GameConfig.ENERGY_MAX, pState.energy + energy)
		fx(e, "fusionCheer", pState.x, pState.z, color, { Radius = 5 })
	end
end

-- Where the technique left from: the ball of the first one in it, or of the next one who still has theirs.
local function castX(e: any, members: { Player }): number
	for _, player in members do
		local ball = e:GetPrimaryBall(player)
		if ball then
			return ball.x
		end
	end
	return (HeroPowers.Aim(e))
end

local function show(e: any, zone: Zone)
	local more: { [string]: any } = { Id = zone.id }
	if zone.kind == "Lane" then
		more.Width = zone.size
		more.To = Vector3.new(e.arenaOrigin.X + zone.x, e.arenaOrigin.Y, e.arenaOrigin.Z - e.halfDepth)
		fx(e, zone.look or "fusionLane", zone.x, zone.z, zone.color, more)
	elseif zone.kind == "River" then
		more.Width = zone.size
		fx(e, zone.look or "fusionRiver", 0, 0, zone.color, more)
	else
		more.Radius = zone.size
		fx(e, zone.look or "fusionField", zone.x, zone.z, zone.color, more)
	end
end
local function addZone(e: any, st: State, zone: Zone)
	for _, old in st.zones do
		if zone.key and old.key == zone.key and e.clock:Now() < old.untilT then
			old.untilT = math.max(old.untilT, zone.untilT)
			show(e, old)
			return
		end
	end
	st.nextId += 1
	zone.id = `{zone.kind}{st.nextId}`
	table.insert(st.zones, zone)
	show(e, zone)
end

-- The team buff changes a ball's own size, so that a skill's form grows out of it and falls back to it.
local function fitBalls(e: any, mult: number)
	for _, ball in e.balls do
		if (ball.fusionSize or 1) == mult then
			continue
		end
		local plain = ball.plainRadius or ball.baseRadius
		local form = ball.radius / ball.baseRadius -- 1 without a form
		ball.plainRadius, ball.fusionSize = plain, mult
		ball.baseRadius = plain * mult
		ball.radius = ball.baseRadius * form
		ball.part.Size = Vector3.one * ball.radius * 2
	end
end

------------------------------------------------------------------ the specials
type Act = (e: any, st: State, pair: Fusion.FusionPair, members: { Player }, scale: number, hurt: Hurt) -> ()
local acts: { [string]: Act } = {}

function acts.NineSwordFist(e, st, pair, members, scale, hurt)
	local p = pair.Special.Params
	local x = castX(e, members)
	fx(e, "fusionDrill", x, e.halfDepth - 8, pair.Color, { Width = p.Width, To = Vector3.new(e.arenaOrigin.X + x, e.arenaOrigin.Y, e.arenaOrigin.Z - e.halfDepth) })
	for _, b in standing(e) do
		if math.abs(b.x - x) < p.Width / 2 + b.halfW then
			if b.ward then
				e:SetWard(b, false) -- a ward would swallow the whole blow
			end
			hurt(b, EVERYTHING)
		end
	end
	raise(st.bossDebuffs, "Vuln", p.BossVuln * scale, e.clock:Now(), p.Seconds * scale)
end

function acts.FoxSpiritArrow(e, st, pair, members, scale)
	local p = pair.Special.Params
	addZone(e, st, {
		kind = "Lane", id = "", x = castX(e, members), z = e.halfDepth - 8, size = p.Width, color = pair.Color,
		untilT = e.clock:Now() + p.Seconds * scale, bonus = p.BonusBlockDmg, tick = 0, tickAt = math.huge,
	})
	refuel(e, math.floor(p.Energy * scale + 0.5), pair.Color)
end

function acts.DomainClash(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	local now = e.clock:Now()
	local zone: Zone = {
		kind = "Field", id = "", x = 0, z = MIDDLE_Z, size = p.Radius, color = pair.Color,
		untilT = now + p.Seconds * scale, bonus = 0, tick = p.TickDmg, tickAt = now + 1, breaks = true, hurt = hurt,
	}
	addZone(e, st, zone)
	for _, b in standing(e) do
		if armored(b) and inside(zone, b) then
			hurt(b, EVERYTHING)
		end
	end
	raise(st.bossDebuffs, "Slow", p.BossSlow * scale, now, p.Seconds * scale)
end

function acts.DoubleSmash(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	local x, z = HeroPowers.Aim(e)
	fx(e, "fusionBlast", x, z, pair.Color, { Radius = p.Radius })
	for _, b in standing(e) do
		if (b.x - x) ^ 2 + (b.z - z) ^ 2 <= p.Radius ^ 2 then
			hurt(b, p.BlastDmg)
		end
	end
	local now = e.clock:Now()
	raise(st.teamBuffs, "Size", 1 + (p.SizeMult - 1) * scale, now, p.Seconds * scale)
	raise(st.teamBuffs, "Dmg", 1 + (p.DmgMult - 1) * scale, now, p.Seconds * scale)
	for _, ball in e.balls do
		fx(e, "fusionCheer", ball.x, ball.z, pair.Color, { Radius = 6 })
	end
end

local function tint(block: any, color: Color3)
	if block.part and block.part.Parent and not (block.pinned or block.bigBang or block.frozen) then
		block.part:SetAttribute("PowerTint", color)
	end
end
local function countOf(n: number, scale: number): number
	return math.max(1, math.floor(n * scale + 0.5))
end

function acts.GoldenPressure(e, st, pair, _, scale)
	local p = pair.Special.Params
	local now = e.clock:Now()
	fx(e, "fusionCracks", 0, MIDDLE_Z, pair.Color, { Radius = 30 })
	for _, b in standing(e) do
		b.crackedUntil = math.max(b.crackedUntil or 0, now + p.Seconds * scale)
		tint(b, CRACKED)
	end
	raise(st.bossDebuffs, "Stagger", 1, now, p.Stagger * scale)
end

-- The Crimson Hair Captain's own pressure (HeroPowers, KingsPressure), longer and at once for everybody.
function acts.TwinCaptains(e, _, pair, _, scale)
	local p = pair.Special.Params
	e.powers._conquerorUntil = math.max(e.powers._conquerorUntil or 0, e.clock:Now() + p.Seconds * scale)
	e.powers._conquerorTinted = true -- HeroPowers.Step takes the colour off again
	fx(e, "fusionBlast", 0, MIDDLE_Z, pair.Color, { Radius = 34 })
	for _, b in standing(e) do
		tint(b, PRESSED)
	end
end

-- Energy first, then whatever breaks soonest.
local function worth(block: any): number
	local cfg = GameConfig.BlockTypes[block.typeId]
	return (cfg and cfg.Kind or block.typeId) == "Energy" and 0 or block.hp
end
local function home(block: any): (number, number) -- where it belongs, also while a skill has shoved it away
	return block.homeX or block.x, block.homeZ or block.z
end
local function settle(e: any, block: any, x: number, z: number)
	block.x, block.z = x, z
	block.homeX, block.homeZ, block.shovedAt = nil, nil, nil
	e:UpdateBlockCFrame(block)
end

function acts.OpRoomBlades(e, _, pair, members, scale)
	local p = pair.Special.Params
	local movable = {}
	for _, b in standing(e) do
		if not (b.pinned or b.bigBang or b.frozen) then
			local x, z = home(b)
			table.insert(movable, { b = b, x = x, z = z, worth = worth(b), used = false })
		end
	end
	local low = table.clone(movable) -- the nearest rows first
	table.sort(low, function(a, b)
		return a.z ~= b.z and a.z > b.z or a.z == b.z and a.b.id < b.b.id
	end)
	table.sort(movable, function(a, b) -- the best block, the furthest away first
		if a.worth ~= b.worth then
			return a.worth < b.worth
		end
		return a.z ~= b.z and a.z < b.z or a.z == b.z and a.b.id < b.b.id
	end)
	local left = countOf(p.Blocks, scale)
	for _, up in movable do
		if left == 0 then
			break
		end
		if up.used then
			continue
		end
		for _, down in low do
			if not down.used and down.worth > up.worth and down.z > up.z + 1
				and math.abs(down.b.halfW - up.b.halfW) <= SAME_SIZE and math.abs(down.b.halfD - up.b.halfD) <= SAME_SIZE then
				up.used, down.used = true, true
				settle(e, up.b, down.x, down.z)
				settle(e, down.b, up.x, up.z)
				fx(e, "fusionGlint", down.x, down.z, pair.Color, { Radius = 4 })
				fx(e, "fusionGlint", up.x, up.z, pair.Color, { Radius = 3 })
				left -= 1
				break
			end
		end
	end
	local now = e.clock:Now()
	for _, player in members do
		local ball = e:GetPrimaryBall(player)
		if ball then
			ball.fusionPierceUntil = math.max(ball.fusionPierceUntil or 0, now + p.Seconds * scale)
			fx(e, "fusionCheer", ball.x, ball.z, pair.Color, { Radius = 6 })
		end
	end
end

function acts.BlueFlameFeast(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	local now = e.clock:Now()
	addZone(e, st, {
		kind = "Field", id = "", x = 0, z = MIDDLE_Z, size = p.Radius, color = pair.Color, look = "fusionHearth",
		untilT = now + p.Seconds * scale, bonus = 0, tick = p.TickDmg, tickAt = now + 1, ignite = p.BallSeconds * scale, hurt = hurt,
	})
end

function acts.RedDiagnosis(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	local list = standing(e)
	table.sort(list, function(a, b) -- armour first, then the toughest, then the ones nearest to the boss
		local aa, ab = armored(a), armored(b)
		if aa ~= ab then
			return aa
		elseif a.hp ~= b.hp then
			return a.hp > b.hp
		end
		return a.z ~= b.z and a.z < b.z or a.z == b.z and a.id < b.id
	end)
	for i = 1, math.min(#list, countOf(p.Blocks, scale)) do
		local b = list[i]
		if b.destroyed then
			continue
		end
		fx(e, "cut", b.x - 4, b.z + 3, pair.Color, { To = Vector3.new(e.arenaOrigin.X + b.x + 4, e.arenaOrigin.Y, e.arenaOrigin.Z + b.z - 3), Width = 1.2 })
		if b.ward then
			e:SetWard(b, false)
		end
		hurt(b, EVERYTHING)
	end
	raise(st.bossDebuffs, "SkillVuln", p.SkillVuln * scale, e.clock:Now(), p.Seconds * scale)
end

------------------------------------------------------------------ wave 3
-- Two copies thrown in from the balls of those who made them. Losing one costs nothing.
function acts.TwinSpiral(e, _, pair, members, scale)
	local p = pair.Special.Params
	local n = countOf(p.Clones, scale)
	for i = 1, n do
		local owner = members[(i - 1) % #members + 1]
		local from = e:GetPrimaryBall(owner)
		local side = i % 2 == 1 and -1 or 1
		local x = math.clamp((from and from.x or 0) + side * 4, -e.halfWidth + 3, e.halfWidth - 3)
		local z = math.clamp(from and from.z or 16, -e.halfDepth + 3, GameConfig.PADDLE_Z - 6)
		local clone = e:CreateBall(x, z, side * 0.45, -1, true, owner, e.clock:Now() + p.Seconds * scale, pair.Color)
		if clone then
			clone.fusionBlockDmg = p.BlockDmg
			clone.part:SetAttribute("Painted", true) -- BallView: no glow
			fx(e, "fusionClone", x, z, pair.Color, { Radius = 6 })
		end
	end
end

function acts.CrimsonMoonfall(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	local now = e.clock:Now()
	addZone(e, st, {
		kind = "Field", id = "", x = 0, z = MIDDLE_Z, size = p.Radius, color = pair.Color, look = "fusionCrater",
		untilT = now + p.Seconds * scale, bonus = 0, tick = p.TickDmg, tickAt = now + 1, surge = p.SpeedMult, surgeFor = p.SurgeSeconds, hurt = hurt,
	})
end

function acts.PerfectLesson(e, st, pair, _, scale)
	local p = pair.Special.Params
	local now = e.clock:Now()
	local old = st.echo
	local live = old and now < old.untilT and old or { untilT = 0, left = 0, dmg = 0, color = pair.Color }
	st.echo = {
		untilT = math.max(live.untilT, now + p.Seconds * scale), left = math.max(live.left, countOf(p.Hits, scale)),
		dmg = math.max(live.dmg, math.floor(p.Dmg * scale + 0.5)), color = pair.Color,
	}
	for _, ball in e.balls do
		fx(e, "fusionCheer", ball.x, ball.z, pair.Color, { Radius = 6 })
	end
end

-- Puts something on the first `n` places, or keeps what still stands there and gives it more time.
local function setStand(e: any, st: State, key: string, places: { { number } }, n: number, stand: Stand)
	local old = st.stands[key]
	if old and e.clock:Now() < old.untilT then
		stand.spots, stand.untilT = old.spots, math.max(old.untilT, stand.untilT)
	end
	st.stands[key] = stand
	for i = 1, math.min(n, #places) do
		if not stand.spots[i] then
			st.nextId += 1
			stand.spots[i] = { id = key .. st.nextId, x = places[i][1], z = places[i][2], readyAt = 0 }
		end
	end
	for _, spot in stand.spots do
		fx(e, stand.kind, spot.x, spot.z, stand.color, { Id = spot.id })
	end
end

-- Whatever waits here for a ball leaves for the boss when one comes: `dmg` to him, `energy` to whose ball it was.
local function strikers(e: any, seconds: number, reach: number, kind: string, leaves: string, color: Color3, dmg: number, energy: number): Stand
	return {
		spots = {}, untilT = e.clock:Now() + seconds, reach = reach, kind = kind, color = color,
		use = function(spot, ball)
			local pState = ball.owner and e.playerStates[ball.owner]
			if pState then
				pState.energy = math.min(GameConfig.ENERGY_MAX, pState.energy + energy)
			end
			fx(e, leaves, spot.x, spot.z, color, { Id = spot.id, To = BOSS })
			e.callbacks.onBossDamaged(dmg, ball.owner, BOSS + Vector3.new(0, 8, 0))
			return true
		end,
	}
end

function acts.RingCovenant(e, st, pair, _, scale)
	local p = pair.Special.Params
	local dmg, energy = math.floor(p.Dmg * scale + 0.5), math.floor(p.Energy * scale + 0.5)
	setStand(e, st, "Sword", SWORD_SPOTS, countOf(p.Swords, scale), strikers(e, p.Seconds * scale, p.Reach, "fusionSword", "fusionSwordCut", pair.Color, dmg, energy))
end

local function guarded(e: any, old: Guard?, pair: Fusion.FusionPair, scale: number): Guard
	local p = pair.Special.Params
	local now = e.clock:Now()
	local live = old and now < old.untilT and old or { untilT = 0, left = 0 }
	return { untilT = math.max(live.untilT, now + p.Seconds * scale), left = math.max(live.left, countOf(p.Saves, scale)), color = pair.Color }
end
function acts.SpiritParade(e, st, pair, _, scale)
	st.guard = guarded(e, st.guard, pair, scale)
end

function acts.RicochetCross(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	setStand(e, st, "Mark", MARK_SPOTS, countOf(p.Marks, scale), {
		spots = {}, untilT = e.clock:Now() + p.Seconds * scale, reach = p.Reach, kind = "fusionSlashMark", color = pair.Color,
		use = function(spot, ball, now)
			spot.readyAt = now + p.Cooldown
			local x, z = ball.x, ball.z
			fx(e, "fusionCross", x, z, pair.Color, { Radius = p.Radius })
			for _, b in standing(e) do
				if (b.x - x) ^ 2 + (b.z - z) ^ 2 <= p.Radius ^ 2 then
					hurt(b, p.Dmg)
				end
			end
			return false
		end,
	})
end

------------------------------------------------------------------ wave 4
-- Breaks a block whatever it is made of. A ward would swallow the whole blow, so it goes first.
local function shatter(e: any, block: any, hurt: Hurt)
	if block.destroyed then
		return
	end
	if block.ward then
		e:SetWard(block, false)
	end
	hurt(block, EVERYTHING)
end

-- The block whose blast is worth most: armour counts three times, for itself as well as round about it.
local function ripest(e: any, radius: number): any?
	local list = standing(e)
	local best: any, most = nil, 0
	for _, b in list do
		local worthIt = armored(b) and 3 or 0
		for _, o in list do
			if (o.x - b.x) ^ 2 + (o.z - b.z) ^ 2 <= radius * radius then
				worthIt += armored(o) and 3 or 1
			end
		end
		if worthIt > most then
			best, most = b, worthIt
		end
	end
	return best
end

-- One after another, each where the most is left standing by then. No cast: they go off once the scene is over.
function acts.GaleBlast(e, _, pair, _, scale, hurt)
	local p = pair.Special.Params
	for i = 1, countOf(p.Blasts, scale) do
		e.clock:After((i - 1) * p.Gap, function()
			local at = e.running and ripest(e, p.Radius)
			if not at then
				return
			end
			local x, z = at.x, at.z
			fx(e, "fusionBoom", x, z, pair.Color, { Radius = p.Radius })
			for _, b in standing(e) do
				if (b.x - x) ^ 2 + (b.z - z) ^ 2 <= p.Radius ^ 2 then
					if armored(b) then
						shatter(e, b, hurt)
					else
						hurt(b, p.Dmg)
					end
				end
			end
		end)
	end
end

function acts.FlashFreeze(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	local now = e.clock:Now()
	local halves: { [number]: { any } } = { [-1] = {}, [1] = {} }
	for _, b in standing(e) do
		if not b.fusionIced then
			table.insert(halves[b.x > 0 and 1 or -1], b)
		end
	end
	local side = #halves[1] > #halves[-1] and 1 or -1
	if #halves[side] > 0 then
		for _, b in halves[side] do
			b.fusionIced = true
			tint(b, ICED)
		end
		st.nextId += 1
		local ice: Ice = { id = `Ice{st.nextId}`, side = side, blocks = halves[side], untilT = now + p.Seconds * scale, color = pair.Color, hurt = hurt }
		table.insert(st.ices, ice)
		fx(e, "fusionFrost", side * e.halfWidth / 2, MIDDLE_Z, ice.color, { Id = ice.id, Width = e.halfWidth, Side = side })
	end
	raise(st.bossDebuffs, "Summon", p.SummonSlow, now, p.BossSeconds * scale)
end

-- All of it at the same moment.
local function burstIce(e: any, ice: Ice)
	local at = {}
	for _, b in ice.blocks do
		if not b.destroyed then
			table.insert(at, Vector3.new(e.arenaOrigin.X + b.x, e.arenaOrigin.Y, e.arenaOrigin.Z + b.z))
		end
	end
	fx(e, "fusionShatter", ice.side * e.halfWidth / 2, MIDDLE_Z, ice.color, { Id = ice.id, At = at, Radius = e.halfWidth / 2 })
	for _, b in ice.blocks do
		shatter(e, b, ice.hurt)
		if not e.running then
			return
		end
	end
end

function acts.ZeroFlameWaltz(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	local steps, near = countOf(WALTZ_STEPS, scale), (p.Width / 2) ^ 2
	for i = 1, steps do -- no cast: the street sees them dance past after the scene
		e.clock:After((i - 1) * WALTZ_STEP, function()
			if not e.running then
				return
			end
			if i == 1 then
				fx(e, "fusionWaltz", 0, MIDDLE_Z, pair.Color, { Share = steps / WALTZ_STEPS, Time = steps * WALTZ_STEP, Width = p.Width })
			end
			local x, z = Fusion.Waltz((i - 0.5) / WALTZ_STEPS)
			for _, b in standing(e) do
				local dx, dz = math.max(0, math.abs(b.x - x) - b.halfW), math.max(0, math.abs(b.z - z) - b.halfD)
				if dx * dx + dz * dz <= near then
					fx(e, "fusionGlint", b.x, b.z, pair.Color, { Radius = 3 })
					shatter(e, b, hurt)
				end
			end
		end)
	end
	for _, x in { -p.LaneX, p.LaneX } do
		addZone(e, st, {
			kind = "Lane", id = "", key = `IceLane{x}`, look = "fusionIceLane", x = x, z = e.halfDepth - 8, size = p.LaneWidth, color = pair.Color,
			untilT = e.clock:Now() + p.Seconds * scale, bonus = 0, tick = 0, tickAt = math.huge, surge = p.SpeedMult, surgeFor = p.SurgeSeconds,
		})
	end
end

function acts.ThunderWaterWyrm(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	addZone(e, st, {
		kind = "River", id = "", key = "River", x = 0, z = 0, size = p.Width, color = pair.Color,
		untilT = e.clock:Now() + p.Seconds * scale, bonus = 0, tick = 0, tickAt = math.huge, hurt = hurt,
		zap = { bolts = countOf(p.Bolts, scale), dmg = p.Dmg, rest = p.Cooldown },
	})
end

-- Lightning from a wet ball into the blocks nearest to it. Never into the boss.
local function zap(e: any, zone: Zone, ball: any, now: number)
	local how, list = zone.zap, standing(e)
	if not how or not zone.hurt or #list == 0 or now < (ball.fusionWetAt or -math.huge) + how.rest then
		return
	end
	ball.fusionWetAt = now
	local x, z = ball.x, ball.z
	table.sort(list, function(a, b)
		local da, db = (a.x - x) ^ 2 + (a.z - z) ^ 2, (b.x - x) ^ 2 + (b.z - z) ^ 2
		return da ~= db and da < db or da == db and a.id < b.id
	end)
	for i = 1, math.min(how.bolts, #list) do
		local b = list[i]
		fx(e, "fusionBolt", x, z, zone.color, { To = Vector3.new(e.arenaOrigin.X + b.x, e.arenaOrigin.Y, e.arenaOrigin.Z + b.z), First = i == 1 })
		zone.hurt(b, how.dmg)
	end
end

------------------------------------------------------------------ wave 5
-- With every heart in place there is nothing to choose.
function acts.WishBeam(e, st, pair, _, scale)
	local p = pair.Special.Params
	local energy = math.floor(p.Energy * scale + 0.5)
	if e.hearts >= e.maxHearts then
		refuel(e, energy, pair.Color)
		return
	end
	local now = e.clock:Now()
	local open = st.vote
	if open then -- a second wish while the first is still open: the better one, and more time
		open.untilT, open.energy = math.max(open.untilT, now + p.Seconds), math.max(open.energy, energy)
	else
		st.vote = { untilT = now + p.Seconds, energy = energy, hearts = p.Hearts, votes = {}, color = pair.Color }
	end
end

-- Only those who are still in the match count. Returns votes for the heart, votes for the energy, players.
local function tally(e: any, vote: Vote): (number, number, number)
	local heart, energy, all = 0, 0, 0
	for player in e.playerStates do
		all += 1
		if vote.votes[player] == "Heart" then
			heart += 1
		elseif vote.votes[player] == "Energy" then
			energy += 1
		end
	end
	return heart, energy, all
end
local function grant(e: any, vote: Vote)
	local heart, energy = tally(e, vote)
	local healed = heart > energy and e.hearts < e.maxHearts
	fx(e, "fusionWish", 0, 16, vote.color, { Id = "Wish", Heart = healed })
	if healed then
		e:HealHeart(vote.hearts)
	else
		refuel(e, vote.energy, vote.color)
	end
end

function acts.TwinLegend(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	fx(e, "fusionNova", 0, MIDDLE_Z, pair.Color, { Radius = 34 })
	for _, b in standing(e) do
		hurt(b, p.BlastDmg)
	end
	raise(st.teamBuffs, "Dmg", 1 + (p.DmgMult - 1) * scale, e.clock:Now(), p.Seconds * scale)
	e.teamGauge = math.min(GameConfig.TEAM_SYNC_MAX, e.teamGauge + math.floor(p.Gauge * scale + 0.5))
	for _, ball in e.balls do
		fx(e, "fusionCheer", ball.x, ball.z, pair.Color, { Radius = 6 })
	end
end

function acts.BlackBladeGale(e, st, pair, _, scale)
	local p = pair.Special.Params
	local at = {}
	for _, b in standing(e) do
		if armored(b) then
			if b.ward then
				e:SetWard(b, false)
			end
			b.hp = math.min(b.hp, p.Hp)
			e:UpdateBlockCFrame(b) -- it sits crooked now
			if b.part:GetAttribute("HP") then
				b.part:SetAttribute("HP", b.hp)
			end
			table.insert(at, Vector3.new(e.arenaOrigin.X + b.x, e.arenaOrigin.Y, e.arenaOrigin.Z + b.z))
		end
	end
	fx(e, "fusionStrip", 0, MIDDLE_Z, pair.Color, { At = at, Radius = 24 })
	st.gale = guarded(e, st.gale, pair, scale)
end

function acts.StoppedBarrage(e, st, pair, _, scale)
	local p = pair.Special.Params
	local stop: Stop = st.stop or { untilT = 0, bonus = p.BurstDmg, marks = {}, color = pair.Color }
	stop.untilT = math.max(stop.untilT, e.clock:Now() + p.Seconds * scale)
	st.stop = stop
	fx(e, "fusionStop", 0, MIDDLE_Z, stop.color, { Id = "TimeStop", Radius = 19 })
end
local function unmark(block: any)
	if block.part and block.part.Parent and block.part:GetAttribute("PowerTint") == STOPPED then
		block.part:SetAttribute("PowerTint", nil)
	end
end
-- Time moves on: every blow since it stopped arrives at the same moment.
local function moveOn(e: any, stop: Stop)
	local at = {}
	for b in stop.marks do
		if not b.destroyed then
			table.insert(at, Vector3.new(e.arenaOrigin.X + b.x, e.arenaOrigin.Y, e.arenaOrigin.Z + b.z))
		end
	end
	fx(e, "fusionResume", 0, MIDDLE_Z, stop.color, { Id = "TimeStop", At = at, Radius = 19 })
	for b, mark in stop.marks do
		if not b.destroyed then -- a skill or a bomb may have been faster
			unmark(b)
			if b.ward and mark.hits > 1 then
				e:SetWard(b, false) -- it took the first of them
			end
			e:DamageBlock(b, mark.dmg + stop.bonus, mark.by, false)
			if not e.running then
				return
			end
		end
	end
end

function acts.ShadowLegion(e, st, pair, _, scale)
	local p = pair.Special.Params
	setStand(e, st, "Soldier", Fusion.SOLDIERS, countOf(p.Soldiers, scale), strikers(e, p.Seconds * scale, p.Reach, "fusionSoldier", "fusionSoldierRush", pair.Color, math.floor(p.Dmg * scale + 0.5), p.Energy))
end

------------------------------------------------------------------ wave 6
-- Those who made it and are still in the match, each of them once.
local function present(e: any, members: { Player }): { Player }
	local here = {}
	for _, player in members do
		if e.playerStates[player] and not table.find(here, player) then
			table.insert(here, player)
		end
	end
	return here
end
local function feed(e: any, player: Player?, energy: number)
	local pState = player and e.playerStates[player]
	if pState then
		pState.energy = math.min(GameConfig.ENERGY_MAX, pState.energy + energy)
	end
end

function acts.EclipseSnow(e, st, pair, _, scale)
	local p = pair.Special.Params
	local snow: Snow = st.snow or { untilT = 0, slow = p.Slow, bonus = p.BonusBlockDmg, color = pair.Color }
	snow.untilT = math.max(snow.untilT, e.clock:Now() + p.Seconds * scale)
	st.snow = snow
	fx(e, "fusionSnow", 0, 0, snow.color, { Id = "SnowMoon", Width = e.halfWidth * 2, Depth = e.halfDepth * 2 })
end

function acts.GoldenEclipse(e, st, pair, members, scale, hurt)
	local p = pair.Special.Params
	local now = e.clock:Now()
	local old = st.dance
	if old then -- the rhythm goes on, only longer
		old.untilT = math.max(old.untilT, now + p.Seconds * scale)
		return
	end
	st.dance = { untilT = now + p.Seconds * scale, nextAt = now + p.Every, gap = p.Every, dmg = p.Dmg, energy = p.Energy, members = members, hurt = hurt, color = pair.Color }
end

-- One line of light through the row with the most blocks in it; of two that are as full, the one nearer to the shields.
local function danceStep(e: any, dance: Dance)
	local list = standing(e)
	local row: { any }, rowZ = {}, -math.huge
	for _, from in list do
		local hit = {}
		for _, b in list do
			if math.abs(b.z - from.z) < b.halfD then
				table.insert(hit, b)
			end
		end
		if #hit > #row or #hit == #row and from.z > rowZ then
			row, rowZ = hit, from.z
		end
	end
	if #row == 0 then
		return
	end
	local left, right = Vector3.new(e.arenaOrigin.X - e.halfWidth, e.arenaOrigin.Y, e.arenaOrigin.Z + rowZ), Vector3.new(e.arenaOrigin.X + e.halfWidth, e.arenaOrigin.Y, e.arenaOrigin.Z + rowZ)
	fx(e, "fusionDance", 0, rowZ, dance.color, { From = left, To = right })
	local here = present(e, dance.members)
	for _, player in here do
		feed(e, player, dance.energy * #row / #here)
	end
	for _, b in row do
		dance.hurt(b, dance.dmg)
		if not e.running then
			return
		end
	end
end

function acts.ColossusSpin(e, st, pair, members, scale)
	local p = pair.Special.Params
	local wall: Wall = st.wall or { untilT = 0, slam = 0, members = members, color = pair.Color }
	wall.untilT = math.max(wall.untilT, e.clock:Now() + p.Seconds * scale)
	wall.slam = math.max(wall.slam, math.floor(p.Slam * scale + 0.5))
	st.wall = wall
	fx(e, "fusionWall", 0, Fusion.WALL_Z, wall.color, { Id = "Colossus", Width = e.halfWidth * 2 })
end
-- He gets up, and there is one more blow in him.
local function slam(e: any, wall: Wall)
	fx(e, "fusionSlam", 0, Fusion.WALL_Z, wall.color, { Id = "Colossus", To = BOSS, Time = SLAM_DELAY })
	e.clock:After(SLAM_DELAY, function() -- no cast: it waits through a cutscene
		if e.running then
			local here = present(e, wall.members)
			e.callbacks.onBossDamaged(wall.slam, here[1], BOSS + Vector3.new(0, 8, 0), here)
		end
	end)
end

function acts.FlameWheel(e, st, pair, _, scale)
	local p = pair.Special.Params
	addZone(e, st, {
		kind = "Field", id = "", key = "Whirl", x = 0, z = MIDDLE_Z, size = p.Radius, color = pair.Color, look = "fusionWhirl",
		untilT = e.clock:Now() + p.Seconds * scale, bonus = 0, tick = 0, tickAt = math.huge, curve = p.Turn, yield = p.EnergyMult,
	})
end
-- Only a rising ball is bent, and never past the boss: what falls falls through, so nothing goes round in here.
local function bend(e: any, ball: any, turn: number)
	if ball.vz >= 0 or ball.strike or ball.heldUntil or ball.fusionLeader then
		return
	end
	local x, z = BOSS.X - e.arenaOrigin.X - ball.x, BOSS.Z - e.arenaOrigin.Z - ball.z
	if z >= -1 then
		return
	end
	local speed = math.sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
	local now, want = math.atan2(ball.vx, -ball.vz), math.atan2(x, -z) -- 0 = straight up the street
	local to = now + math.clamp(want - now, -turn, turn)
	ball.vx, ball.vz = math.sin(to) * speed, -math.cos(to) * speed
end

function acts.LightningReel(e, st, pair, members, scale)
	local p = pair.Special.Params
	local now = e.clock:Now()
	local untilT, n = now + p.Seconds * scale, countOf(p.Orbs, scale)
	local old = st.reel
	st.reel = {
		untilT = math.max(untilT, old and old.untilT or 0), left = math.max(n, old and old.left or 0),
		chance = p.Chance, energy = p.Energy, reel = p.Reel, members = members, color = pair.Color,
	}
	for _, player in present(e, members) do
		local ball = e:GetPrimaryBall(player)
		if ball then
			ball.fusionArmorUntil = math.max(ball.fusionArmorUntil or 0, untilT)
			fx(e, "fusionCheer", ball.x, ball.z, pair.Color, { Radius = 6 })
		end
	end
end
-- Taken by a ball or a shield, or wound in by the one who holds the rod.
local function takeMote(e: any, mote: Mote, player: Player?)
	feed(e, player, mote.energy)
	local pState = player and e.playerStates[player]
	fx(e, "fusionMoteTaken", mote.x, mote.z, mote.color, {
		Id = mote.id, To = pState and Vector3.new(e.arenaOrigin.X + pState.x, e.arenaOrigin.Y, e.arenaOrigin.Z + pState.z) or nil,
	})
end
local function stepMotes(e: any, st: State, now: number, dt: number)
	for i = #st.motes, 1, -1 do
		local mote = st.motes[i]
		mote.z = math.min(mote.z + MOTE_FALL * dt, GameConfig.PADDLE_Z)
		local taker: Player? = nil
		if now >= mote.readyAt then
			for _, ball in e.balls do
				if ball.owner and (ball.x - mote.x) ^ 2 + (ball.z - mote.z) ^ 2 <= (ball.radius + MOTE_REACH) ^ 2 then
					taker = ball.owner
					break
				end
			end
			for player, pState in e.playerStates do
				if not taker and math.abs(pState.x - mote.x) <= pState.width / 2 + MOTE_REACH and math.abs(pState.z - mote.z) <= pState.depth / 2 + MOTE_REACH then
					taker = player
				end
			end
		end
		if taker or now >= mote.dueAt then
			table.remove(st.motes, i)
			takeMote(e, mote, taker or present(e, mote.members)[1])
		end
	end
end

function acts.ShadowLightDuet(e, _, pair, members, scale)
	local p = pair.Special.Params
	local untilT = e.clock:Now() + p.Seconds * scale
	for _, player in present(e, members) do
		local ball = e:GetPrimaryBall(player)
		if not ball then
			continue
		end
		local shadow = nil
		for _, other in e.balls do
			if other.fusionLeader == ball then
				shadow = other -- one shadow to a ball
			end
		end
		if shadow then
			shadow.expiresAt = math.max(shadow.expiresAt or 0, untilT)
			continue
		end
		shadow = e:CreateBall(ball.x, ball.z, ball.vx, ball.vz, true, player, untilT, pair.Color)
		if shadow then
			shadow.fusionLeader, shadow.fusionTrack = ball, {}
			shadow.fusionBlockDmg, shadow.noTeamGauge = p.BlockDmg, true
			shadow.part:SetAttribute("Painted", true)
			shadow.part:SetAttribute("Shadow", true) -- BallView: dark, with a rim of light
			fx(e, "fusionShade", ball.x, ball.z, pair.Color, { Radius = 6 })
		end
	end
end

-- The fusion of `pair` has landed. `baseScale`: 1 for the two alone, less inside a bigger team.
function FusionSpecials.Apply(engine: any, pair: Fusion.FusionPair, members: { Player }, baseScale: number, _castId: number?)
	local act = acts[pair.Id]
	if not engine.running or not act then
		return
	end
	local st = stateOf(engine)
	local scale = baseScale
	if st.phaseUsed[pair.Id] then
		scale *= AGAIN
	else
		st.phaseUsed[pair.Id] = true
	end
	act(engine, st, pair, members, scale, FusionSpecials.Breaker(engine, members))
end

-- The boss is in his next phase: every pair has its full special again.
function FusionSpecials.OnBossPhaseChange(engine: any)
	if engine and engine.fusionState then
		table.clear(engine.fusionState.phaseUsed)
	end
end

------------------------------------------------------------------ while the match runs
local function thaw(st: State) -- the ice goes without a burst
	for _, ice in st.ices do
		for _, b in ice.blocks do
			b.fusionIced = nil
			if not b.destroyed and b.part and b.part:GetAttribute("PowerTint") == ICED then
				b.part:SetAttribute("PowerTint", nil)
			end
		end
	end
	table.clear(st.ices)
end
-- Cracks close when their time is up; `now` = math.huge closes all of them.
local function mend(e: any, now: number)
	for _, b in e.blocks do
		if b.crackedUntil and now >= b.crackedUntil then
			b.crackedUntil = nil
			if not b.destroyed and b.part and b.part:GetAttribute("PowerTint") == CRACKED then -- another power's colour stays
				b.part:SetAttribute("PowerTint", nil)
			end
		end
	end
end

function FusionSpecials.Step(engine: any, now: number, dt: number)
	local st: State? = engine.fusionState
	if not st then
		return
	end
	local pulse = now >= st.pulseAt
	if pulse then
		st.pulseAt = now + PULSE
	end
	for i = #st.zones, 1, -1 do
		local zone = st.zones[i]
		while zone.tickAt <= math.min(now, zone.untilT + 1e-6) do
			zone.tickAt += 1
			for _, b in standing(engine) do
				if zone.hurt and inside(zone, b) then
					zone.hurt(b, zone.breaks and armored(b) and EVERYTHING or zone.tick)
				end
			end
			if not engine.running then
				return
			end
		end
		if now >= zone.untilT then
			table.remove(st.zones, i)
		else
			if zone.ignite then
				for _, ball in engine.balls do
					if covers(zone, ball.x, ball.z, 0) then
						ball.fireBuffUntil = math.max(ball.fireBuffUntil or 0, now + zone.ignite)
						ball.fusionFireUntil = math.max(ball.fusionFireUntil or 0, now + zone.ignite)
					end
				end
			end
			if zone.surge then
				for _, ball in engine.balls do
					if covers(zone, ball.x, ball.z, 0) then
						local live = ball.fusionSurgeUntil and now < ball.fusionSurgeUntil and ball.fusionSurge or 1
						ball.fusionSurge, ball.fusionSurgeUntil = math.max(live, zone.surge), now + (zone.surgeFor or 0)
					end
				end
			end
			if zone.curve then
				for _, ball in engine.balls do
					if covers(zone, ball.x, ball.z, 0) then
						bend(engine, ball, zone.curve * dt)
					end
				end
			end
			if zone.zap then
				for _, ball in engine.balls do
					if covers(zone, ball.x, ball.z, 0) then
						zap(engine, zone, ball, now)
					end
				end
				if not engine.running then
					return
				end
			end
			if pulse then
				show(engine, zone)
			end
		end
	end
	for i = #st.ices, 1, -1 do
		local ice = st.ices[i]
		if now >= ice.untilT then
			table.remove(st.ices, i)
			burstIce(engine, ice)
			if not engine.running then
				return
			end
		elseif pulse then
			fx(engine, "fusionFrost", ice.side * engine.halfWidth / 2, MIDDLE_Z, ice.color, { Id = ice.id, Width = engine.halfWidth, Side = ice.side })
			for _, b in ice.blocks do -- another power's colour may have come and gone
				if not b.destroyed and b.part:GetAttribute("PowerTint") == nil then
					tint(b, ICED)
				end
			end
		end
	end
	for key, stand in st.stands do
		if now >= stand.untilT or next(stand.spots) == nil then
			st.stands[key] = nil
			continue
		end
		for i, spot in stand.spots do
			for _, ball in engine.balls do
				if now >= spot.readyAt and (ball.x - spot.x) ^ 2 + (ball.z - spot.z) ^ 2 <= stand.reach ^ 2 then
					local spent = stand.use(spot, ball, now)
					if not engine.running then
						return
					elseif spent then
						stand.spots[i] = nil
						break
					end
				end
			end
			if pulse and stand.spots[i] then
				fx(engine, stand.kind, spot.x, spot.z, stand.color, { Id = spot.id })
			end
		end
	end
	local vote, stop = st.vote, st.stop
	if vote then
		local heart, energy, all = tally(engine, vote)
		if now >= vote.untilT or heart + energy >= all then
			st.vote = nil
			grant(engine, vote)
		elseif pulse then
			fx(engine, "fusionWishOrb", 0, 16, vote.color, { Id = "Wish" })
		end
	end
	if stop then
		if now >= stop.untilT then
			st.stop = nil
			moveOn(engine, stop)
			if not engine.running then
				return
			end
		elseif pulse then
			fx(engine, "fusionStop", 0, MIDDLE_Z, stop.color, { Id = "TimeStop", Radius = 19 })
		end
	end
	local snow, dance, wall, reel = st.snow, st.dance, st.wall, st.reel
	if snow then
		if now >= snow.untilT then
			st.snow = nil
		elseif pulse then
			fx(engine, "fusionSnow", 0, 0, snow.color, { Id = "SnowMoon", Width = engine.halfWidth * 2, Depth = engine.halfDepth * 2 })
		end
	end
	if dance then
		while dance.nextAt <= math.min(now, dance.untilT + 1e-6) do
			dance.nextAt += dance.gap
			danceStep(engine, dance)
			if not engine.running then
				return
			end
		end
		if now >= dance.untilT then
			st.dance = nil
		end
	end
	if wall then
		if now >= wall.untilT then
			st.wall = nil
			slam(engine, wall)
		elseif pulse then
			fx(engine, "fusionWall", 0, Fusion.WALL_Z, wall.color, { Id = "Colossus", Width = engine.halfWidth * 2 })
		end
	end
	if reel and now >= reel.untilT then
		st.reel = nil -- what is still on the street can be taken
	end
	stepMotes(engine, st, now, dt)
	if pulse then
		for _, mote in st.motes do
			fx(engine, "fusionMote", mote.x, mote.z, mote.color, { Id = mote.id, Fall = MOTE_FALL })
		end
	end
	local echo, guard, gale = st.echo, st.guard, st.gale
	if echo and (now >= echo.untilT or echo.left <= 0) then
		st.echo, echo = nil, nil
	end
	if guard and (now >= guard.untilT or guard.left <= 0) then
		st.guard, guard = nil, nil
	end
	if gale and (now >= gale.untilT or gale.left <= 0) then
		st.gale, gale = nil, nil
	end
	if pulse and echo then
		fx(engine, "fusionMark", BOSS.X - engine.arenaOrigin.X, BOSS.Z - engine.arenaOrigin.Z, echo.color, { Id = "BossEcho", Radius = 9 })
	end
	if pulse and guard then
		fx(engine, "fusionWheel", 0, GameConfig.LOSE_Z - 1.5, guard.color, { Id = "GuardWheel", Width = engine.halfWidth * 2, Left = guard.left })
	end
	if pulse and gale then
		fx(engine, "fusionGale", 0, GameConfig.LOSE_Z - 2.5, gale.color, { Id = "GuardGale", Width = engine.halfWidth * 2 })
	end
	mend(engine, now)
	for _, slots in { st.teamBuffs, st.bossDebuffs } do
		for key, slot in slots do
			if now >= slot.untilT then
				slots[key] = nil
			end
		end
	end
	if pulse then
		for key in st.bossDebuffs do
			local mark = MARKS[key]
			fx(engine, "fusionMark", BOSS.X - engine.arenaOrigin.X, BOSS.Z - engine.arenaOrigin.Z, mark.color, { Id = "Boss" .. key, Radius = mark.radius })
		end
		for _, ball in engine.balls do
			if ball.fusionFireUntil and now < ball.fusionFireUntil then
				fx(engine, "fusionGlint", ball.x, ball.z, FLAME, { Radius = 2.6 })
			elseif ball.fusionPierceUntil and now < ball.fusionPierceUntil then
				fx(engine, "fusionGlint", ball.x, ball.z, Color3.fromHex("9E86F0"), { Radius = 2.6 })
			elseif ball.fusionArmorUntil and now < ball.fusionArmorUntil then
				fx(engine, "fusionGlint", ball.x, ball.z, Color3.fromHex("A87CFF"), { Radius = 2.6 })
			end
		end
	end
	fitBalls(engine, FusionSpecials.GetTeamBallSizeMult(engine))
end

-- The match is over, or starts again.
function FusionSpecials.Clear(engine: any)
	if engine.fusionState then
		fitBalls(engine, 1)
		mend(engine, math.huge)
		thaw(engine.fusionState)
		for b in engine.fusionState.stop and engine.fusionState.stop.marks or {} do
			unmark(b)
		end
		for _, ball in engine.balls do
			ball.fusionFireUntil, ball.fusionPierceUntil, ball.fusionSurgeUntil, ball.fusionWetAt, ball.fusionArmorUntil = nil, nil, nil, nil, nil
			if ball.fusionLeader then
				ball.expiresAt = 0
			end
		end
		engine.fusionState = nil
	end
end

------------------------------------------------------------------ what the engine and the boss ask
-- A boss is weakened either for balls or for skills, never for both by the same special. Fusions do not profit.
function FusionSpecials.GetBossDamageMult(engine: any, isSkill: boolean): number
	return 1 + (read(engine, "bossDebuffs", isSkill and "SkillVuln" or "Vuln") or 0)
end
HeroPowers.GetFusionSkillMult = function(engine: any): number
	return FusionSpecials.GetBossDamageMult(engine, true)
end

-- A ball has hit the boss: after PerfectLesson a second fist follows it, for as long as there are any left.
function FusionSpecials.OnBossHit(engine: any, ball: any, hitPos: Vector3)
	local st: State? = engine.fusionState
	local echo = st and st.echo
	if not echo or echo.left <= 0 or engine.clock:Now() >= echo.untilT then
		return
	end
	echo.left -= 1
	local dmg, color, attacker = echo.dmg, echo.color, ball.lastHitBy
	engine.clock:After(ECHO_DELAY, function() -- no cast: it waits through a cutscene
		if engine.running then
			fx(engine, "fusionEcho", hitPos.X - engine.arenaOrigin.X, hitPos.Z - engine.arenaOrigin.Z, color, { Radius = 7 })
			engine.callbacks.onBossDamaged(dmg, attacker, hitPos)
		end
	end)
end

-- A ball is about to be lost behind the shields: true when SpiritParade's wheel or BlackBladeGale's wind catches it.
-- The engine sends it back up. One drop never uses up both.
function FusionSpecials.CheckSave(engine: any, ball: any): boolean
	local st: State? = engine.fusionState
	local now = engine.clock:Now()
	if not st or ball.fusionSavedAt and now - ball.fusionSavedAt < SAVE_REST then
		return false
	end
	local function catch(guard: Guard?, kind: string): boolean
		if not guard or guard.left <= 0 or now >= guard.untilT then
			return false
		end
		guard.left -= 1
		ball.fusionSavedAt = now
		fx(engine, kind, ball.x, ball.z, guard.color, { Radius = 9, Last = guard.left <= 0 })
		return true
	end
	return catch(st.guard, "fusionWheelSave") or catch(st.gale, "fusionGaleSave")
end

-- Time stands still for what the boss has thrown and called in, not for him and not for the balls.
function FusionSpecials.IsTimeHeld(engine: any): boolean
	local stop = engine.fusionState and engine.fusionState.stop
	return stop ~= nil and engine.clock:Now() < stop.untilT
end

-- A ball has hit a block. While time stands still the blow waits (true: the block has not felt it yet). A blade that
-- cancels magic does not care.
function FusionSpecials.KeepHit(engine: any, block: any, damage: number, attacker: Player?): boolean
	if engine._antiMagicHit or not FusionSpecials.IsTimeHeld(engine) then
		return false
	end
	local stop: Stop = engine.fusionState.stop
	local mark = stop.marks[block]
	if not mark then
		mark = { dmg = 0, hits = 0 }
		stop.marks[block] = mark
		tint(block, STOPPED)
	end
	mark.dmg += damage
	mark.hits += 1
	mark.by = attacker or mark.by
	engine.combo += 1
	fx(engine, "fusionStopHit", block.x, block.z, stop.color)
	return true
end

-- How fast everything flies and falls that the boss has thrown or called in: slower through the snow of EclipseSnow.
function FusionSpecials.GetProjectilePace(engine: any): number
	local snow = engine.fusionState and engine.fusionState.snow
	return snow and engine.clock:Now() < snow.untilT and 1 - snow.slow or 1
end

-- The colossus sits behind the shields: no other save is needed, and none is used up.
function FusionSpecials.IsWalled(engine: any): boolean
	local wall = engine.fusionState and engine.fusionState.wall
	return wall ~= nil and engine.clock:Now() < wall.untilT
end
-- A ball has come to his arms: back up the street, never flat along them.
function FusionSpecials.WallBounce(engine: any, ball: any)
	local speed = math.sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
	local up = math.max(math.abs(ball.vz), speed * 0.6)
	ball.z = Fusion.WALL_Z - 0.05
	ball.vx, ball.vz = math.sign(ball.vx) * math.sqrt(math.max(0, speed * speed - up * up)), -up
	fx(engine, "fusionWallHit", ball.x, Fusion.WALL_Z, engine.fusionState.wall.color, { Radius = 7 })
end

-- Flung by the reel: armour is no obstacle for it, and does not survive it.
function FusionSpecials.PiercesArmor(engine: any, ball: any, block: any): boolean
	return ball.fusionArmorUntil ~= nil and engine.clock:Now() < ball.fusionArmorUntil and armored(block)
end

-- How many times its usual energy a block gives that breaks now.
function FusionSpecials.GetEnergyDropMult(engine: any): number
	local mult = 1
	local st: State? = engine.fusionState
	if st then
		for _, zone in st.zones do
			if zone.yield and engine.clock:Now() < zone.untilT then
				mult = math.max(mult, zone.yield)
			end
		end
	end
	return mult
end

-- A block is gone, whoever broke it: the reel may have hooked something in it.
function FusionSpecials.OnBlockBroken(engine: any, block: any)
	local st: State? = engine.fusionState
	local reel = st and st.reel
	local now = engine.clock:Now()
	if not st or not reel or reel.left <= 0 or now >= reel.untilT or math.random() >= reel.chance then
		return
	end
	reel.left -= 1
	st.nextId += 1
	local mote: Mote = {
		id = `Mote{st.nextId}`, x = block.x, z = block.z, readyAt = now + MOTE_GRACE, dueAt = now + reel.reel,
		energy = reel.energy, members = reel.members, color = reel.color,
	}
	table.insert(st.motes, mote)
	fx(engine, "fusionMote", mote.x, mote.z, mote.color, { Id = mote.id, Fall = MOTE_FALL })
end

-- A shadow does what its ball did a moment ago and touches what it touched. True: this was its whole step. Once its
-- ball is lost it is on its own, an ordinary copy that costs nothing when it falls.
function FusionSpecials.StepShadow(engine: any, shadow: any, now: number): boolean
	local ball = shadow.fusionLeader
	if not ball then
		return false
	elseif not ball.part.Parent then
		shadow.fusionLeader, shadow.fusionTrack = nil, nil
		return false
	end
	local track = shadow.fusionTrack
	table.insert(track, { t = now, x = ball.x, z = ball.z, vx = ball.vx, vz = ball.vz })
	while #track > 1 and track[2].t <= now - SHADOW_BEHIND do
		table.remove(track, 1)
	end
	local at = track[1]
	shadow.x, shadow.z, shadow.vx, shadow.vz = at.x, at.z, at.vx, at.vz
	for _, b in standing(engine) do
		local dx, dz = math.max(0, math.abs(b.x - at.x) - b.halfW), math.max(0, math.abs(b.z - at.z) - b.halfD)
		if dx * dx + dz * dz <= (ball.radius + SHADOW_REACH) ^ 2 and now - (shadow.pierceCooldowns[b.id] or -math.huge) >= SHADOW_REST then
			shadow.pierceCooldowns[b.id] = now
			local dmg = shadow.fusionBlockDmg + FusionSpecials.GetBallDamageBonus(engine, b, shadow)
			if not FusionSpecials.KeepHit(engine, b, dmg, shadow.owner) then
				engine:DamageBlock(b, dmg, shadow.owner, false)
			end
			if not engine.running then
				return true
			end
		end
	end
	return true
end

-- What a player asked for while a wish is open. The last word counts, until everybody has spoken or the time is up.
function FusionSpecials.CastVote(engine: any, player: Player, choice: any)
	local vote: Vote? = engine.fusionState and engine.fusionState.vote
	if vote and engine.playerStates[player] and (choice == "Heart" or choice == "Energy") then
		vote.votes[player] = choice
	end
end
-- For the screen of `player`; nil when there is nothing to decide.
function FusionSpecials.OpenVote(engine: any, player: Player): { [string]: any }?
	local vote: Vote? = engine.fusionState and engine.fusionState.vote
	if not vote then
		return nil
	end
	local heart, energy = tally(engine, vote)
	return { Left = math.max(0, vote.untilT - engine.clock:Now()), Mine = vote.votes[player], Heart = heart, Energy = energy, Gain = vote.energy }
end

-- A ball that came through the crater flies faster for a moment; the engine keeps its own limit on top.
function FusionSpecials.GetBallSpeedMult(engine: any, ball: any): number
	return ball.fusionSurgeUntil and engine.clock:Now() < ball.fusionSurgeUntil and ball.fusionSurge or 1
end

-- How many times as long the boss waits between two attacks. Staggered, the wait stands still; what he has already
-- begun goes on.
function FusionSpecials.GetBossCadenceMult(engine: any): number
	if read(engine, "bossDebuffs", "Stagger") then
		return math.huge
	end
	return 1 / (1 - (read(engine, "bossDebuffs", "Slow") or 0))
end

-- How many times as long he takes to call helpers, props and cars. In stopped time nobody comes.
function FusionSpecials.GetSummonCadenceMult(engine: any): number
	if FusionSpecials.IsTimeHeld(engine) then
		return math.huge
	end
	return 1 / (1 - (read(engine, "bossDebuffs", "Summon") or 0))
end

function FusionSpecials.IsCracked(engine: any, block: any): boolean
	return block.crackedUntil ~= nil and engine.clock:Now() < block.crackedUntil
end

-- Extra damage for a ball that hits this block: a burning lane, a crack, a ball on fire, the snow. They do not add up.
function FusionSpecials.GetBallDamageBonus(engine: any, block: any, ball: any?): number
	local st: State? = engine.fusionState
	local bonus = 0
	if st then
		local now = engine.clock:Now()
		for _, zone in st.zones do
			if zone.bonus > bonus and now < zone.untilT and inside(zone, block) then
				bonus = zone.bonus
			end
		end
		if st.snow and now < st.snow.untilT then
			bonus = math.max(bonus, st.snow.bonus)
		end
		if FusionSpecials.IsCracked(engine, block) or ball and ball.fusionFireUntil and now < ball.fusionFireUntil then
			bonus = math.max(bonus, 1)
		end
	end
	return bonus
end

-- `boosts`: what already multiplies this ball's damage (a pass, fire). Together they stop at MAX_TEAM_DMG.
function FusionSpecials.GetTeamBallDmgMult(engine: any, boosts: number?): number
	local mult = read(engine, "teamBuffs", "Dmg") or 1
	return math.max(1, math.min(mult, MAX_TEAM_DMG / math.max(1, boosts or 1)))
end

function FusionSpecials.GetTeamBallSizeMult(engine: any): number
	return read(engine, "teamBuffs", "Size") or 1
end

return FusionSpecials
