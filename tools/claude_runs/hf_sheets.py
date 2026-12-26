"""hf_sheets.py - ประกอบแผ่นตรวจ/ก่อน-หลัง ลง hairfix_sheets/"""
from hf_lib import *
P=lambda h,v,t:f"{RAW}{h}_{v}_{t}.png"
FIX="RubberCaptain TriplePirate FlameChef CrimsonCaptain SpottedSurgeon CrimsonMoon BlindfoldMage PinkBrawler HauntedSwordsman PolearmFighter GreenHeir BlastHothead FrostfireProdigy GoldenChampion CheckeredBlade SleepyThunder OrangeFighter RoyalPrince AntiMagicBoy WindProdigy StarDelinquent GoldenNightLord OrangeReaper SnowMaiden SpinningCaptain WallBreaker SpikyAngler SilverAssassin ShadowSovereign GoldenDancer".split()
def grid(hs,cells,path,cols,heads,sz=260):
    """ฮีโร่ละแถว แบ่งเป็น cols คอลัมน์ใหญ่ รูปละ sz"""
    n=len(cells); rows=-(-len(hs)//cols); bw=n*sz+12; o=Image.new("RGB",(cols*bw,44+rows*(sz+30)),"white"); d=ImageDraw.Draw(o)
    for c in range(cols):
        for i,t in enumerate(heads): d.text((c*bw+i*sz+6,10),t,fill="#333",font=F)
    for k,h in enumerate(hs):
        x,y=k//rows*bw,44+k%rows*(sz+30); d.rectangle((x,y,x+bw-12,y+28),fill="#1d2233" if h in FIX else "#5b6472"); d.text((x+6,y+2),h+("" if h in FIX else "  (OK, unchanged)"),fill="white",font=F)
        for i,(v,t) in enumerate(cells):
            im=Image.open(P(h,v,t)); w,H=im.size; b=int(H*.72); im=im.crop((w//2-min(w,b)//2,H//2-min(H,b)//2-(int(H*.02)),w//2+min(w,b)//2,H//2+min(H,b)//2)); s=min(sz/im.width,sz/im.height); im=im.resize((int(im.width*s),int(im.height*s)),3); o.paste(im,(x+i*sz+(sz-im.width)//2,y+30))
    o.save(OUT+path); print(path,o.size)
if __name__=="__main__":
    for a in (0,1):
        hs=HEROES[a*18:a*18+18]
        grid(hs,[("away","before"),("toward","before")],f"audit_topdown_{a+1}.png",3,["TOP (back)","TOP (face)"])
        grid(hs,[("front","before"),("q","before")],f"audit_front_{a+1}.png",3,["FRONT","3/4"])
    for a in range(0,len(FIX),6):
        grid(FIX[a:a+6],[("away","before"),("away","after"),("toward","before"),("toward","after"),("q","before"),("q","after")],f"hair_before_after_{a//6+1}.png",1,["BEFORE top","AFTER top","BEFORE top/face","AFTER top/face","BEFORE lobby 3/4","AFTER lobby 3/4"],300)
