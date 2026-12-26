"""spectate + surgeon fix, client side (src only)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
def edit(f,pairs,cuts=()):
    p=os.path.join(R,'src/Client',f); s=open(p,encoding='utf-8').read()
    for a,b,new in cuts:
        assert s.count(a)==1,(f,a); i=s.index(a); j=s.index(b,i); s=s[:i]+new+s[j:]
    for a,b in pairs:
        assert s.count(a)==1,(f,s.count(a),a[:90]); s=s.replace(a,b)
    open(p,'w',encoding='utf-8',newline='\n').write(s); print(f,len(s.encode()))
edit('HUDController.client.luau',[
('local LobbyDock = require(script.Parent:WaitForChild("LobbyDock"))\n','local LobbyDock = require(script.Parent:WaitForChild("LobbyDock"))\nlocal CombatHud = require(script.Parent:WaitForChild("CombatHud"))\n'),
('''	if state == "Playing" then
		lobbyContainer.Visible = false
''','''	if payload.Spectating then -- looking on from the lobby: Spectate draws what there is to see
		inMatch = false
		if stateChanged then
			leaveScene()
		end
		matchContainer.Visible, lobbyContainer.Visible, resultOverlay.Visible = false, false, false
		return
	end

	if state == "Playing" then
		lobbyContainer.Visible = false
'''),
('''PromptTriggered:Connect(function(prompt: ProximityPrompt)
''','''PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if LobbyShow.InMatch then -- somebody who is watching a match still stands in the lobby
		return
	end
'''),
('''	if state ~= "Playing" then
		surgeonHealBadge.Visible = false
	end
''','''	corner.Heal.Set(state == "Playing" and payload.Heal or nil)
'''),
],[
('local heartsPanel = Instance.new("Frame")\n','-- Stunned Warning Badge\n','''local corner = { Hearts = CombatHud.Hearts(matchContainer, MOST_HEARTS), Combo = CombatHud.Combo(matchContainer), Heal = CombatHud.Heal(matchContainer) }
corner.Hearts.Panel.Position = UDim2.fromOffset(18, 56)
corner.Combo.Badge.Position = UDim2.fromOffset(18, 112)
corner.Heal.Panel.Position = UDim2.fromOffset(18, 160) -- once a surgeon has opened his dome

'''),
('	if type(hearts) == "number" then\n		local most = payload.MaxHearts','	local uid = localPlayer.UserId\n','''	if type(hearts) == "number" then
		corner.Hearts.Set(hearts, payload.MaxHearts or GameConfig.TEAM_MAX_HEARTS)
	end
	corner.Combo.Set(tonumber(payload.combo or payload.Combo) or 0)

'''),
(''';(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: string, data: any)
''','updateProfileUI()\nfetchProfileAsync()',''';(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: string)
	if inMatch and kind == "HeartRestored" then
		corner.Heal.Healed()
	end
end)

'''),
])
edit('ArenaController.client.luau',[('		if state == "Playing" then\n			enterArenaMode()','		if state == "Playing" and not payload.Spectating then\n			enterArenaMode()')])
edit('TestTools.client.luau',[('gui.Enabled = p.State == "Playing"','gui.Enabled = p.State == "Playing" and not p.Spectating')])
edit('TeamHUD.client.luau',[
('	local on = p.State == "Playing" and p.Team == true and','	local on = p.State == "Playing" and p.Team == true and not p.Spectating and'),
('	list.Visible = on\n','	list.Visible = on\n	list.Position = UDim2.fromOffset(18, p.Heal and 208 or 160) -- below the combo, and below the heal gauge while there is one\n'),
])
edit('StageKit.luau',[('-- Call once a frame. Returns','''-- Who only watches is sent no scene, just that the match stands still.
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) == "table" and p.Spectating then
		frozen = p.Frozen and 0.25 or 0
	end
end)

-- Call once a frame. Returns''')])
edit('LobbyLife.client.luau',[
('''	if state == "Playing" and before ~= "Playing" then
		LobbyShow.InMatch = true
		LobbyShow.Abort()
''','''	if state == "Playing" and before ~= "Playing" then
		LobbyShow.InMatch = true
		LobbyShow.Abort()
		watched = p.Spectating == true
		if watched then -- no title card: the match has long begun, and they walked in on it
			task.spawn(function()
				LobbyShow.Cover("ดูการแข่ง", 0)
				task.wait(0.9)
				LobbyShow.Reveal(0.45)
			end)
			return
		end
'''),
('''		task.spawn(function()
			LobbyShow.Cover("สถานีชิบุยะ", 0)
			task.wait(1.7)
''','''		local short = watched
		watched = false
		task.spawn(function()
			LobbyShow.Cover("สถานีชิบุยะ", 0)
			task.wait(short and 0.9 or 1.7)
'''),
('------------------------------------------------------------------ state: wipes and countdown\n','------------------------------------------------------------------ state: wipes and countdown\nlocal watched = false -- the match on screen is somebody else\'s\n'),
])
edit('HudIcons.luau',[('function draw.Play(o)','''function draw.Watch(o) -- an eye, wide open
	local lid = Color3.fromHex("CFEFFF")
	piece(o, 0, 0, 25, 25, INK, 5).Rotation = 45
	piece(o, 0, 0, 40, 22, INK, 11)
	piece(o, 0, 0, 20, 20, WHITE, 3).Rotation = 45
	bands(piece(o, 0, 0, 34, 16, WHITE, 8), lid, WHITE, 0.3)
	piece(o, 0, 0, 17, 17, Color3.fromHex("2E9BE6"), 9, 2.5)
	piece(o, 0, 0, 8, 8, INK, 4)
	piece(o, 3, -4, 5, 5, WHITE, 3)
end

function draw.Play(o)''')])
