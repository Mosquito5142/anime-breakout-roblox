"""sheet_haunted.py <tag> <out> <start> <end> <step> [cols] - contact sheet from the last recording of a tag"""
import json,subprocess,sys,os
R=os.path.dirname(os.path.abspath(__file__)); tag,o,a,b,st=sys.argv[1:6]; cols=int(sys.argv[6]) if len(sys.argv)>6 else 4
d=f"{R}/frames_HauntedSwordsman_{tag}"; i=json.load(open(d+"/info.json"))
n=round((float(b)-float(a))/float(st)); rows=-(-n//cols)
subprocess.run(["ffmpeg","-y","-v","error","-ss",a,"-t",str(float(b)-float(a)),"-i",i["video"],"-vf",f"fps={1/float(st)},scale={1600//cols}:-2,tile={cols}x{rows}","-frames:v","1",f"{d}/{o}.jpg"]); print(d+"/"+o+".jpg")
