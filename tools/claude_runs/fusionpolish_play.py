import os, sys, json, time, subprocess, pathlib, ctypes
from PIL import Image, ImageDraw
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools", "studiomcp"))
import mcp_helper

TAG = sys.argv[1] if len(sys.argv) > 1 else "before"
IDS = sys.argv[2:] if len(sys.argv) > 2 else ["NineSwordFist","FoxSpiritArrow","DomainClash","DoubleSmash","TwinLegend","CrimsonMoonfall"]
OUT = pathlib.Path(REPO) / "tools" / "claude_runs" / f"fusionpolish_{TAG}"
OUT.mkdir(parents=True, exist_ok=True)

def wake():
    try:
        u32 = ctypes.windll.user32
        EnumWindowsProc = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)
        buf = ctypes.create_unicode_buffer(256)
        def cb(hwnd, lp):
            if u32.IsWindowVisible(hwnd):
                u32.GetWindowTextW(hwnd, buf, 256)
                if "Roblox Studio" in buf.value:
                    u32.ShowWindow(hwnd, 9)
                    u32.SetForegroundWindow(hwnd)
                    return False
            return True
        u32.EnumWindows(EnumWindowsProc(cb), 0)
    except Exception:
        pass

wake()
m = mcp_helper.MCP()
m.init()
time.sleep(3)

def wait_state(want, tries=20):
    st = ""
    for _ in range(tries):
        st = mcp_helper.text_of(m.tool("get_studio_state", timeout=20))
        if want in st:
            return st
        time.sleep(1)
    return st

st = wait_state("Edit", 8)
if "Client" in st:
    m.tool("start_stop_play", {"is_start": False}, timeout=30)
    time.sleep(3)


PROBE_LUA = '''
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local a = SPS:FindFirstChild("_FusionCaptureProbe"); if a then a:Destroy() end
local b = RS:FindFirstChild("_FusionCaptureEvt"); if b then b:Destroy() end
local ev = Instance.new("BindableEvent"); ev.Name = "_FusionCaptureEvt"; ev.Parent = RS
local ls = Instance.new("LocalScript"); ls.Name = "_FusionCaptureProbe"
ls.Source = [[
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Http = game:GetService("HttpService")
local Fusion = require(RS:WaitForChild("Shared"):WaitForChild("Fusion"))
local Client = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client")
local LobbyShow = require(Client:WaitForChild("LobbyShow"))
local SkillShow = require(Client:WaitForChild("SkillShow"))
local CameraRig = require(Client:WaitForChild("CameraRig"))
local FX = require(Client:WaitForChild("FX"))
local ev = RS:WaitForChild("_FusionCaptureEvt")
local rec
-- the scenes no pair owns: a pair is previewed and its data turned into theirs (Team with the two that fit the street)
local SHAPES = { Solo = { { 0.8, 1.6, 2.45 }, 2.45, 3 }, Duo = { { 4.1 }, 4.1, 5 }, Team = { { 0.9, 1.7 }, 4.4, 5.3 } }
local shape
local playCut = FX.PlayCutscene
task.spawn(function()
	while not FX.PlayCutscene do task.wait() end
	playCut = FX.PlayCutscene
	FX.PlayCutscene = function(d)
		local s = SHAPES[shape]
		if s then d.Fusion.Id, d.Fusion.Beats, d.HitAt, d.Duration = shape, s[1], s[2], s[3] end
		return playCut(d)
	end
end)
-- wrapped, so every call of a scene is seen with its strength and its second
local shake, hit = CameraRig.Shake, CameraRig.Hit
local function log(list, v) if rec and rec.on then table.insert(list, { math.floor((os.clock()-rec.t0)*100)/100, math.floor(v*100)/100 }) end end
FX.Shake = function(v) if rec then log(rec.shakes, v) end shake(v) end
CameraRig.Hit = function(v) if rec then log(rec.hits, v or 1) end hit(v) end
RunService.Heartbeat:Connect(function()
	if not rec then return end
	if SkillShow.Active and not rec.on and not rec.done then
		rec.on, rec.t0, rec.unix = true, os.clock(), DateTime.now().UnixTimestampMillis/1000
		rec.parts0 = #FX.Folder:GetDescendants()
	elseif rec.on and not SkillShow.Active then
		rec.on, rec.done, rec.len = false, true, os.clock()-rec.t0
		task.delay(1.2, function() rec.left = #FX.Folder:GetDescendants() workspace:SetAttribute("_FusionDone", (workspace:GetAttribute("_FusionDone") or 0) + 1) end)
	end
	if rec.on then
		rec.frames += 1
		for _, d in FX.Folder:GetDescendants() do
			if d:IsA("BasePart") and d.Material == Enum.Material.Neon and d.Transparency < 1 and d.LocalTransparencyModifier < 1 and d.Position.Y > -40 then
				rec.neon += 1
				rec.names[d:GetFullName()] = true
			end
		end
	end
end)
ev.Event:Connect(function(fid)
	if fid == "__HOME__" then if LobbyShow.Home then pcall(LobbyShow.Home) end return end
	if fid == "__REPORT__" then
		local out = table.clone(rec) out.names = {} for n in rec.names do table.insert(out.names, n) end
		workspace:SetAttribute("_FusionReport", Http:JSONEncode(out)) return
	end
	rec = { shakes = {}, hits = {}, neon = 0, frames = 0, names = {}, on = false, done = false }
	shape = fid
	for _, p in ipairs(Fusion.Pairs) do
		if p.Id == (SHAPES[fid] and "DoubleSmash" or fid) then task.spawn(function() LobbyShow.PreviewFusion(p, function() LobbyShow.Abort() end) end) break end
	end
end)
]]
ls.Parent = SPS
return "OK"
'''
CLEAN_LUA = '''
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local a = SPS:FindFirstChild("_FusionCaptureProbe"); if a then a:Destroy() end
local b = RS:FindFirstChild("_FusionCaptureEvt"); if b then b:Destroy() end
return "CLEANED"
'''
TIMES = [0.35, 0.95, 1.3, 1.6, 2.0, 2.6, 3.0, 3.35, 3.55, 3.75, 3.95, 4.08, 4.18, 4.3, 4.45, 4.85]
FRAMES = "noframes" not in sys.argv
IDS = [i for i in IDS if i != "noframes"]
def lua(code, dm="Client"): return mcp_helper.text_of(m.tool("execute_luau", {"datamodel_type": dm, "code": code}, timeout=30))
def fire(x): return lua(f'game:GetService("ReplicatedStorage"):WaitForChild("_FusionCaptureEvt"):Fire("{x}")')
reports = {}
try:
    lua(PROBE_LUA, "Edit")
    m.tool("start_stop_play", {"is_start": True}, timeout=45)
    wait_state("Client", 20); time.sleep(6); wake()
    for fid in IDS:
        if FRAMES: m.tool("video_capture", {"datamodel_type": "Client", "is_start": True}, timeout=30)
        n0 = lua('return tostring(workspace:GetAttribute("_FusionDone") or 0)')
        fire(fid)
        time.sleep(7.5)
        for _ in range(12):
            if lua('return tostring(workspace:GetAttribute("_FusionDone") or 0)') != n0: break
            time.sleep(0.4)
        if FRAMES:
            vc = mcp_helper.text_of(m.tool("video_capture", {"datamodel_type": "Client", "is_start": False}, timeout=90))
        fire("__REPORT__"); time.sleep(0.2)
        txt = lua('return workspace:GetAttribute("_FusionReport")')
        try: rep = json.JSONDecoder().raw_decode(txt[txt.index("{"):])[0]
        except Exception: print(fid, "NO REPORT", txt[:300]); continue
        reports[fid] = rep
        fire("__HOME__"); time.sleep(0.8)
        if "unix" not in rep: print(fid, "NEVER STARTED"); continue
        ss = [x[1] for x in rep["shakes"]]
        print(f"{fid}: len={rep.get('len',-1):.2f} frames={rep['frames']} neon={rep['neon']} {rep['names'][:4] if rep['names'] else ''} maxShake={max(ss or [0])} hits={rep['hits']} parts {rep.get('parts0')}->{rep.get('left')} big={[x for x in rep['shakes'] if x[1] >= 0.85]}", flush=True)
        if not FRAMES: continue
        try: vid = json.loads(vc)["artifacts"]["video"]
        except Exception: print("no video", vc[:300]); continue
        mk = subprocess.run(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",vid],capture_output=True,text=True).stdout.strip()
        # the scene start in the film: the hard fact is when it was filed on disk
        T0 = float(os.environ.get("T0", "0")) or None
        end = os.path.getmtime(vid)
        start = T0 if T0 else rep["unix"] - (end - float(mk))
        print("   film", mk, "scene at", round(start, 2), flush=True)
        ims = []
        for t in TIMES:
            p = OUT / f"{fid}_{t:.2f}.jpg"
            subprocess.run(["ffmpeg","-y","-ss",f"{start+t:.2f}","-i",vid,"-frames:v","1","-vf","scale=640:-2","-q:v","3",str(p)],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
            if p.exists(): ims.append((t, Image.open(p).convert("RGB")))
        import shutil; shutil.copy(vid, OUT / f"{fid}{os.path.splitext(vid)[1]}")
        if ims:
            w, h = ims[0][1].size
            sheet = Image.new("RGB", (w*4, h*((len(ims)+3)//4)))
            for i,(t,im) in enumerate(ims):
                sheet.paste(im,((i%4)*w,(i//4)*h)); ImageDraw.Draw(sheet).text(((i%4)*w+8,(i//4)*h+6), f"{fid} t={t:.2f}", fill=(255,230,90))
            sheet.save(OUT / f"{fid}_sheet.jpg", quality=85)
    con = mcp_helper.text_of(m.tool("get_console_output", {}, timeout=30))
    (OUT / "console.txt").write_text(con, encoding="utf-8")
    (OUT / "report.json").write_text(json.dumps(reports, indent=1), encoding="utf-8")
finally:
    m.tool("start_stop_play", {"is_start": False}, timeout=45); wait_state("Edit", 15)
    print(lua(CLEAN_LUA, "Edit")); m.close()
