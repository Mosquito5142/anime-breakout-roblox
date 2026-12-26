# polq_strip.py <tag> <mark> - bigger frames of the swing, contact and launch
import json,subprocess,sys,os
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/frames_PolearmFighterQ_r1'); t,k=sys.argv[1:]
d=json.load(open(t+'.json'))
subprocess.run(["ffmpeg","-y","-v","error","-ss",f"{d['marks'][k]+.5:.2f}","-i",d['video'],"-t","1.1","-vf","fps=20,select='not(between(n,1,6))',scale=640:-2,tile=3x5","-frames:v","1","-q:v","3",f"{t}_{k}_hit.jpg"])
