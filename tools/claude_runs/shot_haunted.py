"""shot_haunted.py <tag> name=seconds ... - full-size frames from the last recording of a tag, taken in parallel"""
import json,subprocess,sys,os
R=os.path.dirname(os.path.abspath(__file__)); d=f"{R}/frames_HauntedSwordsman_{sys.argv[1]}"; v=json.load(open(d+"/info.json"))["video"]
ps=[]
for a in sys.argv[2:]:
    n,t=a.split("="); ps.append(subprocess.Popen(["ffmpeg","-y","-v","error","-ss",t,"-i",v,"-frames:v","1","-q:v","3",f"{d}/{n}.jpg"]))
[p.wait() for p in ps]
