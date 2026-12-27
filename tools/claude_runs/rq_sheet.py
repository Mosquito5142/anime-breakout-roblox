"""rq_sheet.py start end n cols out [width] : contact sheet from the last recording"""
import sys,json,subprocess,os
O=os.path.dirname(os.path.abspath(__file__))+'/rubber_q_rework/'
v=json.load(open(O+'_last.json'))["artifacts"]["video"]
a,b,n,c=float(sys.argv[1]),float(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]); w=int(sys.argv[6]) if len(sys.argv)>6 else 1280//c
subprocess.run(["ffmpeg","-y","-loglevel","error","-ss",str(a),"-t",str(b-a),"-i",v,"-vf",f"fps={n/(b-a)},scale={w}:-2,tile={c}x{-(-n//c)}","-frames:v","1","-q:v","3",O+sys.argv[5]+".jpg"])
print(subprocess.run(["ffprobe","-v","error","-show_entries","stream=width,height,r_frame_rate,duration","-of","csv",v],capture_output=True,text=True).stdout)
