"""orig_b6_wolf.py - read only: the shadow wolf's mesh and texture"""
import sys; sys.argv=["x","NONE"]
exec(open(__file__.replace("wolf","pull"),encoding="utf-8").read().split("parts=run(")[0])
pull(92065393768893).save(D+"src_P_Wolf.png"); f=mesh("P_Wolf"); np.savez_compressed(D+"src_P_Wolf.npz",f=f); print(f.shape,f.min((0,1)),f.max((0,1))); m.close()
