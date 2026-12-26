"""sdf_strip.py <tag> <key> <from> <len> <fps> ... - larger frames of one stretch, seconds after the cast; several stretches run side by side."""
import json,subprocess,sys,os
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/frames_SkillDeliveryFix_r1'); t=sys.argv[1]; d=json.load(open(t+'.json')); a=sys.argv[2:]; ps=[]
for i in range(0,len(a),4):
    k,f,l,r=a[i],float(a[i+1]),float(a[i+2]),float(a[i+3]); n=round(l*r)
    ps.append(subprocess.Popen(["ffmpeg","-y","-v","error","-ss",f"{d['marks'][k][0]+f:.2f}","-i",d['video'],"-t",str(l),"-vf",f"fps={r},scale=560:-2,tile=3x{-(-n//3)}","-frames:v","1","-q:v","3",f"{t}_{k}_strip.jpg"]))
[p.wait() for p in ps]
