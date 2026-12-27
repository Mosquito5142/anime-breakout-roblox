f='src/Client/AnimeScenesCrimsonMoon.luau';s=open(f,encoding='utf-8',newline='').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
# eyes: a glint, not a mask
r("i % 2 == 0 and 1.15 or 0.5 }","i % 2 == 0 and 0.62 or 0.4 }")
r("e.long * p.scale * 0.62 * k, 0.17 * p.scale * k)","e.long * p.scale * 0.62 * k, 0.13 * p.scale * k)")
r("V(0.17, 0.17, 0.06) * p.scale * k","V(0.12, 0.12, 0.05) * p.scale * k")
# embers: slivers
r("d = rng:NextNumber(0.16, 0.4) }","d = rng:NextNumber(0.1, 0.24) }")
r('e.p.Size = V(1, 1.7, 0.5) * math.max','e.p.Size = V(0.8, 2.2, 0.5) * math.max')
# Q wall
r("lerp(8.5, 14.5, seg(k, 0.1, 0.55))","lerp(11, 23, seg(k, 0.1, 0.5))")
r("V(clamp(G.X * 0.6 + 7, -20, 20), FLOOR + 17, math.min(G.Z + 21, 46)), V(G.X * 0.5, FLOOR + 3, G.Z - 14)","V(clamp(G.X * 0.6 + 7, -20, 20), FLOOR + 11, math.min(G.Z + 20, 46)), V(G.X * 0.5, FLOOR + 7, G.Z - 14)")
# E 1: he is small before it
r("local Z = 1.42\n","local Z = 1.75\n")
r("local lair = G + V(0, 0, -21)","local lair = G + V(0, 0, -25)")
r("local eye, look = G + V(2.2, 1.7, 12.5), G + V(0, 12.4, -16)","local eye, look = G + V(3.4, 1.5, 19), G + V(-0.6, 14.5, -20)")
r("FX.Puffs(lair + V(0, 1, 8), 14, 22, 2.2, DUST, 0.9, 2)","FX.Puffs(lair + V(0, 1, 6), 12, 26, 1.8, DUST, 0.7, 2)")
r("nod = -0.5 + 0.25 * howl","nod = -0.42 + 0.25 * howl")
r("* 1.42 * Z + 1.4 * p.scale","* 1.42 * Z + 1.4 * p.scale") 
# E 2
r("local eye2, look2 = F + fwd * 31 + V(12, 3.2, 0), F + fwd * 3 + V(0, 12.5, 0)","local eye2, look2 = F + fwd * 36 + V(13, 3.4, 0), F + fwd * 3 + V(0, 14.5, 0)")
# E 3: seen from beside it
r("local e = at - fwd * 33 + side * 13 + V(0, 17, 0)","local e = at + fwd * 5 + side * 30 + V(0, 8.5, 0)")
r("return V(clamp(e.X, -23, 23), e.Y, math.min(e.Z, 47)), at + fwd * 9 + V(0, 5, 0)","return V(clamp(e.X, -24, 24), e.Y, math.min(e.Z, 47)), at + fwd * 10 + V(0, 8, 0)")
r("cut(c, e0, l0, 66, 5)","cut(c, e0, l0, 76, 5)"); r("cam(e, l, 66 + 4 * k, 5 - 7 * k)","cam(e, l, 76 + 4 * k, 5 - 7 * k)")
r("settle(seg(k, 0.12, 0.95), e4, l4, 70, -2)","settle(seg(k, 0.3, 0.95), e4, l4, 80, -2)")
# R: the rock itself shows, wearing a crown of fire
r('inked(c, "MoonMeteor", FIRE_INK, nil, 1)','inked(c, "MoonMeteor", FIRE_INK, hex("B5452A"), 0.55)')
r("local flow = (out3 * (0.16 + 0.12 * sin(t * 13 + i)) + V(0, 0, 1)).Unit","local flow = (out3 * ((q.kind == 0 and 0.35 or 0.75) + 0.12 * sin(t * 13 + i)) + V(0, 0, 1)).Unit")
r("local ring = q.kind == 0 and 0.86 or q.kind == 1 and 0.98 or 0.9","local ring = q.kind == 0 and 0.99 or q.kind == 1 and 0.98 or 0.9")
r("local lead = q.kind == 0 and -0.5 or q.kind == 1 and -0.22 or 0.3","local lead = q.kind == 0 and -0.12 or q.kind == 1 and 0.05 or 0.3")
r("list[i] = { solid","list[i] = { solid")
r("hit, 1 - smooth(seg(T, 0.1, 0.6)))","hit, 0)")
r("q.dir * x * 0.25 * s, q.dir, len, x * 0.3 * z + 0.05)","q.dir * x * 0.25 * s, q.dir, len, x * 0.21 * z + 0.05)")
r("thorns(30), { thorns(30), thorns(30) }","thorns(44), { thorns(44), split > 0 and thorns(44) or nil }")
r("first(rest1, dir1, BIG1, hit, 1)\n","first(rest1, dir1, BIG1, hit, 0)\n")
r("BIG2 * 0.66, SECOND, 1); second(spots[2]","BIG2 * 0.66, SECOND, 0); second(spots[2]"); r("BIG2 * 0.66, SECOND + 2, 1)\n","BIG2 * 0.66, SECOND + 2, 0)\n")
r("first(); second(rest2, dir2, BIG2, SECOND, 1)","first(); second(rest2, dir2, BIG2, SECOND, 0)")
r("SECOND + i, 1 - melt)","SECOND + i, 0)")
r("CameraRig.Hit(1.2); FX.ImpactFrame(FLAME, 0.4); FX.Shake(1.25)","CameraRig.Cap = 1.25 -- the second is the big one\n\t\tCameraRig.Hit(1.2); FX.ImpactFrame(FLAME, 0.4); FX.Shake(1.25)")
r("CameraRig.Hit(1.4); FX.ImpactFrame(CRIMSON","CameraRig.Cap = SHAKE\n\t\tCameraRig.Hit(1.4); FX.ImpactFrame(CRIMSON")
r("FLOOR + 11, math.min(M1.Z + 33, 45)), M1 + V(0, 7, 0)","FLOOR + 14, math.min(M1.Z + 42, 47)), M1 + V(0, 9, 0)")
r("V(M2.X + 17, FLOOR + 13, M2.Z + 45), M2 + V(0, 10, 0)","V(M2.X + 18, FLOOR + 15, M2.Z + 55), M2 + V(0, 13, 0)")
open(f,'w',encoding='utf-8',newline='').write(s)
# probe: who makes neon; and how many blocks are left when all is over
f='tools/claude_runs/cm_lib.py';s=open(f,encoding='utf-8').read()
r('neon[n]=(neon[n] or 0)+1 end end)','n=n.." "..(BY[d] or "") neon[n]=(neon[n] or 0)+1 end end)')
r("local CR=require","local BY=setmetatable({},{__mode='k'}) local FXM=require(C:WaitForChild('FX')) for _,k in {'Mesh','Ball','Box'} do local f=FXM[k] FXM[k]=function(...) local p=f(...) BY[p]=(debug.info(2,'s') or ''):match('[^.]*$')..':'..debug.info(2,'l')..'<'..(debug.info(3,'s') or ''):match('[^.]*$')..':'..tostring(debug.info(3,'l')) return p end end local CR=require")
open(f,'w',encoding='utf-8').write(s)
f='tools/claude_runs/cm_video.py';s=open(f,encoding='utf-8').read()
r('e.callbacks.onBossDamaged=cb return string.format("blocks %d -> %d, boss','e.callbacks.onBossDamaged=cb local n2=0 for _,q in e.blocks do n2+=q.destroyed and 0 or 1 end return "end "..n2..string.format(" blocks %d -> %d, boss')
open(f,'w',encoding='utf-8').write(s)
