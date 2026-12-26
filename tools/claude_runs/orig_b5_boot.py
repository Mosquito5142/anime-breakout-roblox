"""orig_b5_boot.py - read only: the shared boot mesh (Foot_Boot) out of the kit -> tex/src_boot.npz"""
import sys; sys.argv=["x","NONE"]
src=open(__file__.replace("boot","pull"),encoding="utf-8").read().split("parts=run(")[0].replace("TEX[me]","0"); exec(src)
import re; code=mesh.__globals__
f=None
_r=run
run=lambda c:_r(c.replace('game.ServerStorage["Backup_2026-12-25_OriginalityBatch5"]["Foot_Boot"]','game.ReplicatedStorage.Kit["Foot_Boot"]'))
f=mesh("Foot_Boot"); np.savez_compressed(D+"src_boot.npz",f=f,C=np.array([0,.0605,-.0691])); print(f.shape); m.close()
