"""tt_finish.py <tmp> : ตรวจ mp4 ทั้งสองไฟล์ ทำแผ่นภาพรวม และไฟล์สคริปต์"""
import sys,json,subprocess,os
from PIL import Image,ImageDraw,ImageFont
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); V=R+'/assets/promo/videos/'; TMP=sys.argv[1]
run=lambda c: subprocess.run(c,capture_output=True,text=True,encoding="utf-8",errors="replace")
TL={v:json.load(open(f"{TMP}/{v}_timeline.json",encoding="utf-8")) for v in ("Niwat","Premwadee")}
for v in TL:
    f=V+f"TikTok_Promo_{v}.mp4"; p=json.loads(run(["ffprobe","-v","error","-show_entries","stream=codec_name,profile,width,height,pix_fmt,r_frame_rate,sample_rate,channels,bit_rate:format=duration,size","-of","json",f]).stdout)
    print(v,json.dumps(p["streams"]),p["format"]); l=run(["ffmpeg","-hide_banner","-i",f,"-af","ebur128=peak=true","-f","null","-"]).stderr.splitlines(); print("decode errors:",sum("rror" in x for x in l),[x.strip() for x in l if x.strip().startswith(("I:","Peak:"))][-2:])
    s,a=p["streams"][0],p["streams"][1]; assert (s["width"],s["height"],s["codec_name"],a["codec_name"])==(1080,1920,"h264","aac") and 30<=float(p["format"]["duration"])<=45
# แผ่นภาพ: Niwat 20 เฟรม + Premwadee 4 เฟรม
pick=[]
for v,keys in (("Niwat",{"hook":(.15,.75),"twist":(.2,.6),"RubberCaptain":(.12,.42,.8),"AntiMagicBoy":(.12,.5),"ShadowSovereign":(.5,.9),"SpottedSurgeon":(.1,.3,.93),"SleepyThunder":(.27,.68),"gameplay":(.6,),"coop":(.2,.75),"cta":(.6,)}),("Premwadee",{"RubberCaptain":(.12,),"SpottedSurgeon":(.93,),"coop":(.5,),"cta":(.6,)})):
    for s in TL[v]:
        for k in keys.get(s["key"],()): pick.append((v,s["key"],s["start"]+(s["end"]-s["start"])*k))
W,H,C=432,768,6; S=Image.new("RGB",(C*W,-(-len(pick)//C)*(H+34)),(16,12,26)); d=ImageDraw.Draw(S); F=ImageFont.truetype("tahomabd.ttf",20)
for i,(v,k,t) in enumerate(pick):
    subprocess.run(["ffmpeg","-y","-v","error","-ss",f"{t:.3f}","-i",V+f"TikTok_Promo_{v}.mp4","-frames:v","1","-vf",f"scale={W}:{H}:flags=lanczos",TMP+"/f.png"],check=True)
    x,y=i%C*W,i//C*(H+34); S.paste(Image.open(TMP+"/f.png"),(x,y+34)); d.text((x+8,y+4),f"{t:05.2f}s  {k}  ({v})",font=F,fill=(255,214,64))
S.save(V+"TikTok_Promo_sheet.jpg",quality=90); print("sheet",S.size,len(pick),"frames")
NM={"RubberCaptain":"Rubber Laugh Captain · ร่างหัวเราะตื่น (A6) · R Skyfall Giant Fist","AntiMagicBoy":"Shouting Anti-Magic Boy · R","ShadowSovereign":"Shadow Army Sovereign · R","SpottedSurgeon":"Spotted Hat Surgeon · R LevitatingSlashZone (โดม)","SleepyThunder":"Sleepy Thunder Blade · R"}
o=["Hero Brick Breaker — สคริปต์คลิป TikTok (9:16)","","บทพากย์เต็ม (ทั้งสองเสียงใช้บทเดียวกัน)",""]+[s["text"] for s in TL["Niwat"]]
for v in TL:
    o+=["",f"เวลา — {v} (th-TH-{v}Neural, rate +10%) รวม {TL[v][-1]['end']:.2f} วิ"]+[f"{s['start']:05.2f}–{s['end']:05.2f}  [{s['key']}]  {s['text']}" for s in TL[v]]
o+=["","ฮีโร่ในคลิป (ชื่อในเกม)"]+[f"{i+1}. {k} — {n}" for i,(k,n) in enumerate(NM.items())]
o+=["","หมายเหตุ: ภาพทั้งหมดถ่ายจากเกมจริงใน Studio · เสียงมีแค่เสียงพากย์กับเอฟเฟกต์ในเกม ไม่มีเพลง"]
open(V+"TikTok_Promo_script.txt","w",encoding="utf-8-sig").write("\n".join(o)+"\n")
