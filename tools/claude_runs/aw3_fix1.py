import os
R='C:/Users/PC/Desktop/CODE/MCPROBLOX/'
def ed(p,rs):
    b=open(R+p,'rb').read().decode('utf8'); c='\r\n' in b; t=b.replace('\r\n','\n')
    for x,y,n in rs:
        assert t.count(x)==n,(p,t.count(x),x[:80]); t=t.replace(x,y)
    open(R+p,'wb').write((t.replace('\n','\r\n') if c else t).encode('utf8'))
ed('src/Server/BreakoutEngine.luau',[
('function BreakoutEngine:TriggerBalloonShockwave(ball: BallObj)\n','-- `at`: the block it goes out from; without one, the ball\nfunction BreakoutEngine:TriggerBalloonShockwave(ball: BallObj, at: BlockObj?)\n	local cx, cz = at and at.x or ball.x, at and at.z or ball.z\n',1),
('	local worldPos = Vector3.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)\n\n	local vfxEvent = Remotes.VFXEvent :: RemoteEvent\n	self:FireMatch(vfxEvent, "InflatedGiantForm"','	local worldPos = Vector3.new(self.arenaOrigin.X + cx, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + cz)\n\n	local vfxEvent = Remotes.VFXEvent :: RemoteEvent\n	self:FireMatch(vfxEvent, "InflatedGiantForm"',1),
('			local dx = other.x - ball.x\n			local dz = other.z - ball.z\n			if (dx * dx + dz * dz) <= shockSq','			local dx = other.x - cx\n			local dz = other.z - cz\n			if (dx * dx + dz * dz) <= shockSq',1),
('							if ball.transformBehavior == "InflatedGiantForm" then\n								self:TriggerBalloonShockwave(ball)','							if ball.transformBehavior == "InflatedGiantForm" then\n								self:TriggerBalloonShockwave(ball, ball.awLaugh and block or nil)',1),
('	local bdx = (bossCfg.Position.X - self.arenaOrigin.X) - ball.x\n	local bdz = (bossCfg.Position.Z - self.arenaOrigin.Z) - ball.z\n	if (bdx * bdx + bdz * bdz) <= (shockRadius','	local bdx = (bossCfg.Position.X - self.arenaOrigin.X) - cx\n	local bdz = (bossCfg.Position.Z - self.arenaOrigin.Z) - cz\n	if (bdx * bdx + bdz * bdz) <= (shockRadius',1)])
ed('src/Client/SkillPreview.luau',[
('function Engine:TriggerBalloonShockwave(ball: any)\n	Engine.emit("InflatedGiantForm", { Position = ball.part.Position,','function Engine:TriggerBalloonShockwave(ball: any, at: any?)\n	local cx, cz = at and at.x or ball.x, at and at.z or ball.z\n	Engine.emit("InflatedGiantForm", { Position = V(self.arenaOrigin.X + cx, ball.part.Position.Y, self.arenaOrigin.Z + cz),',1),
('		return (b.x - ball.x) ^ 2 + (b.z - ball.z) ^ 2 <= ball.transformRadius ^ 2\n','		return (b.x - cx) ^ 2 + (b.z - cz) ^ 2 <= ball.transformRadius ^ 2\n',1),
('						self:TriggerBalloonShockwave(ball)\n','						self:TriggerBalloonShockwave(ball, ball.awLaugh and b or nil)\n',1)])
ed('tools/claude_runs/aw1_unit.luau',[
('if not strike and ball.part.Parent then ball.x, ball.z, ball.vx, ball.vz = 28, 28,','if not strike and ball.part.Parent then ball.x, ball.z, ball.vx, ball.vz = ball.transformBehavior == "StretchPunchChain" and 18 or 28, 28,',1),
('			local pushed = 0','			ball.x, ball.z = 0, 9 e:TriggerBalloonShockwave(ball) local pushed = 0',1)])
