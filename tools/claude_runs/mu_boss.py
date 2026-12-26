"""mu_boss.py [phone|pc] : LV2/LV3 ฉากของฝั่งบอสต้องไม่มีกล่องดำ (วัดทุกเฟรม) คัตซีน R ของฮีโร่ต้องยังมีแถบและการ์ด"""
from mu_lib import *
pc=len(sys.argv)>1 and sys.argv[1]=="pc"; tag="pc_" if pc else "after_"
r=Run()
WATCH='''_G.w={bars=0,ink=0,card="",n=0} local h=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD _G.c=game:GetService("RunService").RenderStepped:Connect(function() local w=_G.w w.n+=1 local H=h.AbsoluteSize.Y
for _,b in {h.LetterboxTop,h.LetterboxBottom} do if b.Visible then w.bars=math.max(w.bars,b.AbsoluteSize.Y) end end if h.CutIn.Visible then local t="" for _,d in h.CutIn:GetChildren() do if d:IsA("Frame") and d.Visible then w.ink=math.max(w.ink,d.AbsoluteSize.X) elseif d:IsA("TextLabel") then t..=d.Text.." " end end w.card=t end end) return 1'''
END='_G.c:Disconnect() local w=_G.w return string.format("frames %d, tallest black bar %d, widest ink %d, title [%s] HUD back %s",w.n,w.bars,w.ink,w.card,tostring(game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.MatchHUD.Visible))'
def scene(name,fire,at=1.3,length=4.0,shot=True):
    r.lua(WATCH); t=time.time(); fire(); time.sleep(max(0,at-(time.time()-t)))
    if shot: r.shot(tag+name)
    time.sleep(max(0,length-(time.time()-t))); print(name,r.lua(END))
try:
    r.play(None if pc else "iphone_14"); 
    if not pc: r.tap(400,150)
    for st,kinds in ((2,(1,2,3)),(3,(1,2,3))):
        print("LV",st,r.start(st)); time.sleep(1.2)
        if st==2: r.ask("energy",40); r.shot(tag+"LV2_play")
        for k in (kinds[:1] if pc else kinds):
            scene(f"LV{st}_helper{k}",lambda:r.ask("visit",k)); 
            if k==1: r.shot(tag+f"LV{st}_attack")
        time.sleep(4); scene(f"LV{st}_rage",lambda:r.ask("rage"),1.6,4.5)
        if st==2:
            def cast(): r.ask("energy",40); r.lua('game.ReplicatedStorage.Remotes.TriggerUltimate:FireServer("R") return 1')
            scene("hero_R",cast,1.6,6)
        r.leave()
    r.errors()
finally: r.close()
