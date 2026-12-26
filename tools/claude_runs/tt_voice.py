"""tt_voice.py : เสียงพากย์ไทย 2 เสียง (edge-tts +10%) ทีละบรรทัด พร้อมเวลาของทุกคำ -> tt_tmp/voice.json"""
import asyncio,edge_tts,json,sys,os
OUT=sys.argv[1]
LINES=[
("hook","เฮ้ย! เคยเห็นเกมตีลูกบอล|ที่ใช้สกิลอนิเมะได้ไหม?"),
("twist","เกมตีลูกบอลแนวใหม่|จัดเต็มสกิลตัวละคร|สไตล์อนิเมะสุดคุ้นตา|หาเล่นแบบนี้ยากมาก!"),
("RubberCaptain","ร่างขาวตื่นพลัง หัวเราะลั่น|แล้วทุบด้วยหมัดยักษ์!"),
("AntiMagicBoy","ดาบยักษ์สีดำแดง|ฟันทีเดียวกระจุย!"),
("ShadowSovereign","ปลุกกองทัพเงา|บุกถล่มบอสทั้งฝูง!"),
("SpottedSurgeon","กางโดมคุมพื้นที่|ทุกอย่างลอย แล้วโดนฟันเรียบ!"),
("SleepyThunder","หลับอยู่ดีๆ|พุ่งเป็นมังกรสายฟ้าเฉยเลย!"),
("gameplay","เกมเพลย์อย่างมันส์|ตีรับลูกบอลกันรัวๆ|ทำลายบล็อกกระจาย!"),
("coop","แถมเล่นกับเพื่อนได้|สูงสุด 4 คน!|ช่วยกันรับลูกบอลอย่างปั่นป่วน|สนุกสุดๆ!"),
("cta","เข้า Roblox แล้วเสิร์ช|Hero Brick Breaker|มาลองเล่นกันเลย!")]
async def one(v,i,key,text):
    j=f"{OUT}/{v}_{i:02d}.json"
    if os.path.exists(j) and (d:=json.load(open(j,encoding="utf-8")))["text"]==text: return d
    c=edge_tts.Communicate(text.replace("|"," "),v,rate="+10%",boundary="WordBoundary"); a=b""; w=[]
    async for x in c.stream():
        if x["type"]=="audio": a+=x["data"]
        elif x["type"]=="WordBoundary": w.append([x["offset"]/1e7,x["duration"]/1e7,x["text"]])
    f=f"{OUT}/{v}_{i:02d}.mp3"; open(f,"wb").write(a); d=dict(key=key,text=text,file=f,words=w); json.dump(d,open(j,"w",encoding="utf-8"),ensure_ascii=False); print("ok",v,i,flush=True); return d
async def retry(*a):
    for n in range(60):
        try: return await one(*a)
        except Exception as e: print("retry",a[0],a[1],type(e).__name__,flush=True); await asyncio.sleep(8)
    raise SystemExit("voice service unavailable: "+a[0])
async def main():
    r={}
    for v in ("th-TH-NiwatNeural","th-TH-PremwadeeNeural"): r[v]=[await retry(v,i,k,t) for i,(k,t) in enumerate(LINES)]
    json.dump(r,open(OUT+"/voice.json","w",encoding="utf-8"),ensure_ascii=False,indent=1)
    for v,l in r.items(): print(v,[round(x["words"][-1][0]+x["words"][-1][1],2) if x["words"] else None for x in l], round(sum(x["words"][-1][0]+x["words"][-1][1] for x in l),1))
    print(r[v][0]["words"],r[v][9]["words"])
asyncio.run(main())
