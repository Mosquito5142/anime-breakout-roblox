p='C:/Users/PC/Desktop/CODE/MCPROBLOX/src/Client/AwakeningFX.luau'; b=open(p,'rb').read().decode('utf8'); c='\r\n' in b; t=b.replace('\r\n','\n')
def r(x,y):
    global t
    assert t.count(x)==1,(t.count(x),x[:80]); t=t.replace(x,y)
r('type Sign = { make:','-- Stage: how much larger it is in a scene, where it stands behind a head as wide as the street.\ntype Sign = { Stage: number?, make:')
for k,v in dict(cloud=1.55,blades=1.6,tails=1.6,moon=1.7).items():
    i=t.index('signs.%s = {'%k); j=t.index('\n	make = ',i); t=t[:j]+'\n	Stage = %s,'%v+t[j:]
r('		signs[a.s.sign].draw(a.sign, CFrame.lookAt(floor, floor + (staged and lens or a.way)), radius, t)\n','		local sign = signs[a.s.sign]\n		sign.draw(a.sign, CFrame.lookAt(floor, floor + (staged and lens or a.way)), radius * (staged and sign.Stage or 1), t)\n')
open(p,'wb').write((t.replace('\n','\r\n') if c else t).encode('utf8'))
