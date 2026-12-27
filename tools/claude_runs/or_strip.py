"""or_strip.py key tag start end n cols out [w] : frames start..end of the last recording of a key"""
import sys,json,subprocess
k,l,a,b,n,c,o=sys.argv[1],sys.argv[2],float(sys.argv[3]),float(sys.argv[4]),int(sys.argv[5]),int(sys.argv[6]),sys.argv[7]
v=json.load(open(f'orange_reaper_rework/_{k+'_'+l if l!='-' else k}.json'))["artifacts"]["video"]
subprocess.run(["ffmpeg","-y","-loglevel","error","-ss",str(a),"-t",str(b-a),"-i",v,"-vf",f"fps={n/(b-a)},scale={1280//c}:-2,tile={c}x{-(-n//c)}","-frames:v","1","-q:v","3",f"orange_reaper_rework/{o}.jpg"])
print(subprocess.run(["ffprobe","-v","error","-show_entries","stream=width,height,duration","-of","csv",v],capture_output=True,text=True).stdout)
