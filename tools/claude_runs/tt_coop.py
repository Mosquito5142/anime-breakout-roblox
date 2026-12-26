"""tt_coop.py : แมตช์ทีมจริงหลายไคลเอนต์ ถ่ายหน้าต่างของผู้เล่นคนแรกด้วย gfxcapture (เรียกผ่าน tt_capture.py coop N)"""
import re,time,threading,subprocess,ctypes,os
import ctypes.wintypes as W
import win_shot
from cs_push import R
U=ctypes.windll.user32
HEROES=["RubberCaptain","SleepyThunder","AntiMagicBoy","SpottedSurgeon"]
SECS=16
def rect(h):
    r=W.RECT(); U.GetWindowRect(W.HWND(h),ctypes.byref(r)); return r.left,r.top,r.right,r.bottom
def run(n,c):
    server=c.SERVER_COMMON+'''local STS=game:GetService("StudioTestService") local N=%d local H={%s}
local r=Instance.new("RemoteEvent") r.Name="TTGo" r.Parent=RS local done,fps={},{} r.OnServerEvent:Connect(function(p,s) done[p]=s end)
local t0=os.clock() while #Players:GetPlayers()<N and os.clock()-t0<45 do task.wait(.1) end task.wait(4)
local l=Players:GetPlayers() table.sort(l,function(a,b) return a.Name<b.Name end) local o={}
for i,p in l do o[i]=p.Name.."="..tostring(D.EquipHero(p,H[i])) r:FireClient(p,i,#l) end
t0=os.clock() local k=0 while k<#l and os.clock()-t0<95 do task.wait(.2) k=0 for _ in done do k+=1 end end
for p,s in done do o[#o+1]=p.Name.." "..s end STS:EndTest(#l.." players | "..table.concat(o," | "))'''%(n,",".join('"%s"'%h for h in HEROES))
    client=c.COMMON+'''local ask,r=RS:WaitForChild("TTAsk"),RS:WaitForChild("TTGo")
r.OnClientEvent:Connect(function(who,n) local last Re.GameStateUpdate.OnClientEvent:Connect(function(p) last=p end)
 local tag=Instance.new("ScreenGui",PG) tag.Name="LobbyShow" tag.IgnoreGuiInset=true tag.DisplayOrder=999 local f=Instance.new("Frame",tag) f.Size=UDim2.fromScale(1,1) f.BackgroundColor3=who==1 and Color3.new(0,1,0) or Color3.new(0,0,1) f.BorderSizePixel=0

 local CP=game:GetService("ContentProvider") local ok=false task.spawn(function() pcall(function() P:RequestStreamAroundAsync(Vector3.new(0,3,0),10) P:RequestStreamAroundAsync(Vector3.new(0,3,-34),10) end) task.wait(1) CP:PreloadAsync({workspace.World}) ok=true end)
 local w0=os.clock() while not (ok and CP.RequestQueueSize==0) and os.clock()-w0<25 do task.wait(.2) end
 local LT=os.clock()-w0 _G.TTLane=(who-2.5)*13 P.Character:PivotTo(CFrame.new(-900+(who-2.5)*2,4,-1)) task.wait(.8) if who==1 then Re.SetCircleSize:FireServer(n) end
 local t0=os.clock() while not (last and last.State=="Playing") and os.clock()-t0<30 do task.wait(.05) end
 if who==1 then task.wait(2) local q0=os.clock() while CP.RequestQueueSize>0 and os.clock()-q0<8 do task.wait(.1) end ask:InvokeServer("pace",22) end f.Visible=false
 mode={at=Vector3.new(0,99,59),to=Vector3.new(0,0,-1),fov=60} clean() local fr=0 local fc=Run.RenderStepped:Connect(function() fr+=1 end)
 t0=os.clock() local k=0 while os.clock()-t0<%d do task.wait(.5) clean() local want=math.floor((os.clock()-t0-who)/4) if want>k then k=want ask:InvokeServer("energy") Re.TriggerUltimate:FireServer(k%%2==1 and "Q" or "E") end end
 r:FireServer(string.format("load %%.0fs ",os.clock()*0+LT)..string.format("fps %%.0f state %%s view %%s",fr/(os.clock()-t0),tostring(last and last.State),tostring(cam.ViewportSize))) end)'''%(SECS+4)
    box={}
    def film():
        t=time.time(); wins=[]
        while time.time()-t<70 and len(wins)<n:
            time.sleep(.5); wins=[(h,s) for h,s in win_shot.windows() if s.startswith("Place1")]
        time.sleep(1.5); box["wins"]=wins; print([s for _,s in wins],flush=True)
        for i,(h,_) in enumerate(wins): U.ShowWindow(W.HWND(h),9); U.SetWindowPos(W.HWND(h),0,i*20,-197,900,1350,0x0040|0x0400)
        from PIL import Image
        import glob
        t=time.time(); hit=None
        while time.time()-t<60 and not hit: # ไคลเอนต์คนแรกขึ้นจอเขียวเต็มวิวพอร์ต = หาตำแหน่งวิวพอร์ต
            for f in glob.glob("C:/Users/mos/tt_tmp/w_*.jpg"): os.remove(f)
            win_shot.grab("C:/Users/mos/tt_tmp/w")
            allw=win_shot.windows()
            for f in glob.glob("C:/Users/mos/tt_tmp/w_*.jpg"):
                im=Image.open(f); m=im.point(lambda v:v).split(); import PIL.ImageChops as X
                g=X.multiply(m[1].point(lambda v:255 if v>240 else 0),X.multiply(m[0].point(lambda v:255 if v<25 else 0),m[2].point(lambda v:255 if v<25 else 0))); b=g.getbbox()
                if b and b[1]<230 and (b[2]-b[0])>300 and (b[3]-b[1])>300: hit=(allw[int(f.split("_")[-1][:-4])][0],b,im.size)
            time.sleep(.2)
        box["hit"]=hit; print([rect(h) for h,_ in wins]); print("viewport",hit,flush=True)
        if not hit: return
        h,b,sz=hit; U.SetForegroundWindow(W.HWND(h)); U.SetWindowPos(W.HWND(h),0,0,-197,900,1350,0x0040|0x0400)
        x0,y0,x1,y1=[int(v) for v in b]; y1=max(y1,sz[1]-73); w,k=(x1-x0)//2*2,(y1-y0)//2*2
        cmd=["ffmpeg","-y","-v","error","-filter_complex",f"gfxcapture=hwnd={h}:capture_cursor=0:capture_border=1:max_framerate=60,hwdownload,format=bgra,crop={w}:{k}:{x0}:{y0},fps=60,format=yuv420p","-t","62","-c:v","libx264","-preset","veryfast","-crf","14",c.RAW+"Coop_full.mp4"]
        p=subprocess.run(cmd,capture_output=True,text=True); print("ffmpeg",p.returncode,p.stderr[-500:],flush=True)
    try:
        c.setup(server,client)
        # เซฟจำลองใช้ร่วมกันทุกคน แล้วเปลี่ยนฮีโร่รายคนจากเซิร์ฟเวอร์
        th=threading.Thread(target=film,daemon=True); th.start()
        print(c.lua(f'return tostring(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync({n},"tt"))'),flush=True); th.join(20)
    finally: time.sleep(2); c.restore(); print(c.state()[:120])
