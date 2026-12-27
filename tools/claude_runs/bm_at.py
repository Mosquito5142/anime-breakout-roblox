"""bm_at.py key tag out cols w t1 t2 ... : frames of the last recording at those seconds of the scene (scene start is found by the cut from the raid camera, or give S=<sec>)"""
import sys,json,subprocess,os
k,l,o,c,w=sys.argv[1],sys.argv[2],sys.argv[3],int(sys.argv[4]),int(sys.argv[5]); ts=[float(x) for x in sys.argv[6:]]
s=float(os.environ.get("S","0.9")); D='blindfold_r_rework/'
v=json.load(open(D+f'_{k}_{l}.json'))["artifacts"]["video"]
sel="+".join(f"lt(prev_pts*TB\\,{t+s:.3f})*gte(t\\,{t+s:.3f})" for t in ts)
subprocess.run(["ffmpeg","-y","-loglevel","error","-i",v,"-vf",f"select='{sel}',scale={w}:-2,tile={c}x{-(-len(ts)//c)}","-frames:v","1","-fps_mode","passthrough","-q:v","2",D+o+".jpg"])
