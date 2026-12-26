"""tt_edit.py <tmp> [Niwat|Premwadee ...] : ตัดคลิป TikTok 1080x1920 จากฟุตเทจจริง ให้คัตและซับตรงกับเวลาพูดของแต่ละเสียง"""
import sys,os,json,subprocess,concurrent.futures as cf
from PIL import Image,ImageDraw,ImageFont
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); RAW=R+'/assets/promo/raw/'; OUT=R+'/assets/promo/videos/'
TMP=sys.argv[1].replace('\\','/'); VOICES=sys.argv[2:] or ["Niwat","Premwadee"]
RB,AM,SS,SP,ST="RubberCaptain_Awakened_QER_hd","AntiMagicBoy_R_hd","ShadowSovereign_R_hd","SpottedSurgeon_R_hd","SleepyThunder_R_hd"; GP,CO="Gameplay_Fast","Coop_Match"
# (คลิป, เข้า, ออก, จุดกลางครอปแนวนอนตอนเริ่ม, ตอนจบ, ซูม)
SHOTS={
"hook":[(GP,4.0,4.95,.52,.54,1.12),(ST,3.5,4.2,.59,.6,1),(RB,11.85,12.7,.53,.48,1)],
"twist":[(GP,1.0,2.5,.5,.5,1),(RB,1.0,1.55,.43,.45,1),(RB,13.2,14.7,.53,.53,1.1),(ST,4.5,5.4,.47,.47,1.1),(GP,6.4,7.9,.5,.5,1.2)],
"RubberCaptain":[(RB,9.03,10.03,.52,.52,1),(RB,10.55,11.3,.43,.48,1),(RB,11.4,11.78,.42,.43,1),(RB,11.86,12.95,.53,.48,1)],
"AntiMagicBoy":[(AM,1.28,1.86,.54,.53,1),(AM,2.3,2.62,.57,.52,1),(AM,3.1,3.8,.49,.49,1),(AM,4.12,4.7,.56,.48,1),(AM,4.92,5.35,.5,.5,1)],
"ShadowSovereign":[(SS,1.3,1.74,.52,.52,1),(SS,2.2,2.6,.5,.5,1),(SS,3.35,4.25,.54,.46,1),(SS,4.68,5.5,.58,.5,1)],
"SpottedSurgeon":[(SP,1.1,1.66,.5,.43,1),(SP,1.7,2.15,.6,.5,1),(SP,2.7,3.25,.53,.55,1),(SP,3.4,3.62,.55,.55,1),(SP,4.28,5.05,.46,.44,1),(SP,5.08,5.7,.46,.49,1)],
"SleepyThunder":[(ST,1.35,1.9,.48,.5,1),(ST,2.04,2.46,.5,.5,1),(ST,2.5,2.9,.53,.51,1),(ST,3.5,4.2,.59,.6,1),(ST,4.24,4.5,.44,.46,1),(ST,4.5,4.9,.47,.47,1.1)],
"gameplay":[(GP,8.0,9.7,.5,.5,1),(GP,10.0,11.6,.5,.5,1.2),(GP,12.0,14.6,.5,.5,1)],
"coop":[(CO,0.7,2.7,.5,.5,1),(CO,3.6,5.6,.5,.5,1.12),(CO,8.2,10.6,.5,.5,1)],
"cta":[(CO,11.2,16.0,.5,.5,1.05)]}
NAMES={"RubberCaptain":("Rubber Laugh Captain","ร่างหัวเราะตื่น","FFE678"),"AntiMagicBoy":("Shouting Anti-Magic Boy","","FF5A5A"),"ShadowSovereign":("Shadow Army Sovereign","","B98BFF"),"SpottedSurgeon":("Spotted Hat Surgeon","","8FF0C0"),"SleepyThunder":("Sleepy Thunder Blade","","FFD84A")}
GAP,TAIL,FPS=.22,1.3,30
MIN={"RubberCaptain":3.25,"AntiMagicBoy":2.7,"ShadowSovereign":2.75,"SpottedSurgeon":3.2,"SleepyThunder":2.9,"gameplay":4.0,"coop":5.0} # ให้ท่าเล่นใกล้ความเร็วจริง
def sh(c): 
    p=subprocess.run(c,capture_output=True,text=True,encoding="utf-8",errors="replace",cwd=TMP)
    if p.returncode: raise SystemExit(" ".join(map(str,c))[:400]+"\n"+p.stderr[-900:])
    return p.stdout
def size(f): s=json.loads(sh(["ffprobe","-v","error","-select_streams","v","-show_entries","stream=width,height","-of","json",RAW+f+".mp4"]))["streams"][0]; return s["width"],s["height"]
SZ={f:size(f) for f in (RB,AM,SS,SP,ST,GP,CO)}
def render(job): # ภาพกับเสียงเอฟเฟกต์ของหนึ่งช็อต ยาวตามจำนวนเฟรมพอดี
    n,out,(f,a,b,c0,c1,z),flash=job; d=n/FPS; sp=(b-a)/d; W,H=SZ[f]; h=int(H/z)//2*2; w=int(h*9/16)//2*2; y=int((H-h)*.45)
    x=f"min(max({W}*({c0}+({c1}-{c0})*min(t/{d:.4f}\\,1))-{w/2}\\,0)\\,{W-w})"
    v=f"[0:v]trim={a}:{b+.3},setpts=(PTS-STARTPTS)/{sp:.5f},fps={FPS},crop={w}:{h}:'{x}':{y},scale=1080:1920:flags=lanczos,setsar=1,eq=saturation=1.08:contrast=1.03,unsharp=5:5:0.4"+(",eq=brightness='max(0\\,0.5-t*3.5)':eval=frame" if flash else "")+",tpad=stop_mode=clone:stop=10[v]"
    src,sa=(GP,1.0+(a%8)) if f==CO else (f,a) # หน้าต่างโหมดทีมถ่ายได้แต่ภาพ ใช้เสียงตีบอลจากเกมเพลย์แทน
    au=f"[1:a]atrim={sa}:{sa+(b-a)+.2},asetpts=PTS-STARTPTS,atempo={min(2,max(.5,sp)):.5f},aresample=48000,aformat=channel_layouts=stereo,afade=in:d=0.02,apad,atrim=0:{d:.5f},afade=out:st={max(0,d-.05):.4f}:d=0.05[a]"
    sh(["ffmpeg","-y","-v","error","-i",RAW+f+".mp4","-i",RAW+src+".mp4","-filter_complex",v+";"+au,"-map","[v]","-map","[a]","-frames:v",str(n),"-c:v","libx264","-preset","fast","-crf","14","-pix_fmt","yuv420p","-c:a","pcm_s16le",out])
def ts(t): t=max(0,t); return f"{int(t//3600)}:{int(t//60%60):02d}:{t%60:05.2f}"
FT=lambda s: ImageFont.truetype("C:/Windows/Fonts/tahomabd.ttf",s)
def chunks(line): # เวลาเริ่ม/จบของซับแต่ละท่อนจากเวลาของคำ
    parts=line["text"].split("|"); full="".join(p.replace(" ","") for p in parts); ends=[]; k=0
    for p in parts: k+=len(p.replace(" ","")); ends.append(k)
    pos=0; st=[None]*len(parts); en=[0]*len(parts)
    for o,d,w in line["words"]:
        w=w.replace(" ",""); i=full.find(w,pos); i=pos if i<0 else i; j=next((n for n,e in enumerate(ends) if i<e),len(parts)-1); pos=i+len(w)
        if st[j] is None: st[j]=o
        en[j]=o+d
    assert None not in st,line; return [(p,s,e) for p,s,e in zip(parts,st,en)]
def card(): # โลโก้ชื่อเกม + ช่องค้นหา (ตัวอักษรละติน) ข้อความไทยอยู่ใน .ass
    S=2; im=Image.new("RGBA",(1080*S,1920*S),(0,0,0,0)); d=ImageDraw.Draw(im); F=lambda s: ImageFont.truetype("C:/Windows/Fonts/ariblk.ttf",s*S)
    d.rectangle((0,0,1080*S,1920*S),fill=(10,6,28,150))
    for t,y,s,c in (("Hero Brick",430,158,(255,255,255)),("Breaker",605,196,(255,214,64))):
        f=F(s); x=540*S; d.text((x+8*S,y*S+10*S),t,font=f,anchor="ma",fill=(60,20,120,255),stroke_width=16*S,stroke_fill=(60,20,120,255)); d.text((x,y*S),t,font=f,anchor="ma",fill=c+(255,),stroke_width=11*S,stroke_fill=(18,8,44,255))
    f=F(52); t="ROBLOX"; w=d.textlength(t,font=f)/S+130; x0=540-w/2; d.rounded_rectangle((x0*S,300*S,(x0+w)*S,392*S),46*S,fill=(226,35,26,255)); d.text(((x0+88)*S,346*S),t,font=f,anchor="lm",fill="white")
    q=Image.new("RGBA",(44*S,44*S),(255,255,255,255)); qd=ImageDraw.Draw(q); qd.rectangle((15*S,15*S,29*S,29*S),fill=(226,35,26,255)); q=q.rotate(-15,expand=True,resample=Image.BICUBIC); im.alpha_composite(q,(int((x0+22)*S),int((346-q.size[1]/S/2)*S)))
    d.rounded_rectangle((90*S,960*S,990*S,1080*S),60*S,fill=(255,255,255,255),outline=(255,214,64,255),width=7*S); d.ellipse((128*S,992*S,172*S,1036*S),outline=(70,70,90,255),width=8*S); d.line((166*S,1030*S,186*S,1050*S),fill=(70,70,90,255),width=10*S)
    d.text((220*S,1020*S),"Hero Brick Breaker",font=ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf",66*S),anchor="lm",fill=(24,20,44,255)); im.resize((1080,1920),Image.LANCZOS).save(TMP+"/card.png")
def build(v):
    lines=[json.load(open(f"{TMP}/th-TH-{v}Neural_{i:02d}.json",encoding="utf-8")) for i in range(10)]
    t=0; jobs=[]; ev=[]; voice=[]; tl=[]
    for i,l in enumerate(lines):
        w=l["words"]; lead=max(0,w[0][0]-.04); dur=w[-1][0]+w[-1][1]+.1-lead+(TAIL if l["key"]=="cta" else GAP); dur=max(dur,MIN.get(l["key"],0)); F0=round(t*FPS); F1=round((t+dur)*FPS); shots=SHOTS[l["key"]]
        L=sum(s[2]-s[1] for s in shots); need=(F1-F0)/FPS; use=[]; acc=0
        sp=max(1,min(1.3,L/need)) if l["key"] not in NAMES else min(1.35,max(.72,L/need)); k=F0
        if L/need<sp: sp=L/need
        for n,s in enumerate(shots):
            if k>=F1: break
            acc+=(s[2]-s[1])/sp; e=F1 if n==len(shots)-1 else min(F1,F0+round(acc*FPS))
            if F1-e<8: e=F1
            real=min(s[2],s[1]+(e-k)/FPS*sp); jobs.append((e-k,f"{TMP}/{v}_{len(jobs):02d}.mkv",(s[0],s[1],real)+s[3:],n==0 and i>1)); k=e
        voice.append((l["file"],lead,F0/FPS)); tl.append((F0/FPS,F1/FPS,l,sp))
        cs=chunks(l)
        for n,(p,s,e) in enumerate(cs):
            a=F0/FPS+s-lead-.03; b=F0/FPS+(cs[n+1][1]-lead-.03 if n+1<len(cs) else e-lead+(.9 if l["key"]=="cta" else .2)); fs=88
            while FT(fs).getlength(p)>930: fs-=2
            ev.append(f"Dialogue: 2,{ts(a)},{ts(min(b,F1/FPS))},Sub,,0,0,0,,{{\\fs{round(fs*1.207)}\\fscx86\\fscy86\\t(0,90,\\fscx100\\fscy100)}}{p}")
        if l["key"] in NAMES:
            nm,sub,c=NAMES[l["key"]]; col=f"&H{c[4:6]}{c[2:4]}{c[0:2]}&"
            ev.append(f"Dialogue: 1,{ts(F0/FPS)},{ts(F1/FPS)},Name,,0,0,0,,{{\\1c{col}\\fad(80,0)}}{nm}"+(f"\\N{{\\fs58\\1c&HFFFFFF&}}{sub}" if sub else ""))
        t=F1/FPS
    ass=f"{TMP}/{v}.ass"; open(ass,"w",encoding="utf-8-sig").write("""[Script Info]
ScriptType: v4.00+
PlayResX: 1080
PlayResY: 1920
WrapStyle: 2
ScaledBorderAndShadow: yes

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Sub,Tahoma,106,&H00FFFFFF,&H00FFFFFF,&H00180814,&H78000000,-1,0,0,0,100,100,0,0,1,8,4,2,40,40,450,222
Style: Name,Tahoma,78,&H00FFFFFF,&H00FFFFFF,&H00180814,&H78000000,-1,0,0,0,100,100,0,0,1,6,3,8,40,40,230,222

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""+"\n".join(ev)+"\n")
    with cf.ThreadPoolExecutor(3) as ex: list(ex.map(render,jobs))
    open(f"{TMP}/{v}.txt","w").write("".join(f"file '{j[1]}'\n" for j in jobs))
    c0=tl[-1][0]; fl=[f"[0:v]setpts=PTS-STARTPTS[b]",f"[b][1:v]overlay=0:0:enable='gte(t,{c0:.4f})'[o]",f"[o]ass=f={v}.ass:fontsdir=fonts[v]"]; mix=""
    for i,(f,lead,at) in enumerate(voice): fl.append(f"[{i+2}:a]atrim=start={lead:.4f},asetpts=PTS-STARTPTS,aresample=48000,aformat=channel_layouts=stereo,adelay={round(at*1000)}:all=1[n{i}]"); mix+=f"[n{i}]"
    fl+= [mix+f"amix=inputs={len(voice)}:normalize=0,apad,atrim=0:{t:.4f},loudnorm=I=-15:TP=-1.5:LRA=7,aresample=48000,asplit[vo][key]","[0:a]aresample=48000,loudnorm=I=-26:TP=-6:LRA=9,aresample=48000[fx]","[fx][key]sidechaincompress=threshold=0.03:ratio=6:attack=8:release=220[duck]","[vo][duck]amix=inputs=2:normalize=0,alimiter=limit=0.84:level=0[a]"]
    dst=OUT+f"TikTok_Promo_{v}.mp4"
    sh(["ffmpeg","-y","-v","error","-f","concat","-safe","0","-i",f"{TMP}/{v}.txt","-i",TMP+"/card.png"]+[x for f,_,_ in voice for x in ("-i",f)]+["-filter_complex",";".join(fl),"-map","[v]","-map","[a]","-t",f"{t:.4f}","-r",str(FPS),"-c:v","libx264","-preset","medium","-crf","18","-maxrate","12M","-bufsize","24M","-pix_fmt","yuv420p","-c:a","aac","-b:a","192k","-ar","48000","-movflags","+faststart",dst])
    json.dump([dict(key=l["key"],start=a,end=b,speed=s,text=l["text"].replace("|"," "),shots=[list(x) for x in SHOTS[l["key"]]]) for a,b,l,s in tl],open(f"{TMP}/{v}_timeline.json","w",encoding="utf-8"),ensure_ascii=False)
    print(v,f"{t:.2f}s",[f"{l['key']} {a:.2f}-{b:.2f} x{s:.2f}" for a,b,l,s in tl],os.path.getsize(dst)//1024,"KB")
os.makedirs(TMP+"/fonts",exist_ok=True)
import shutil; shutil.copy("C:/Windows/Fonts/tahomabd.ttf",TMP+"/fonts/"); card()
for v in VOICES: build(v)
