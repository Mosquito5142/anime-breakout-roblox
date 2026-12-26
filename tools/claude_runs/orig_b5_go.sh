# build batch 5, then the six previews side by side in parallel
cd "$(dirname "$0")"; python orig_b5_build.py || exit 1
for h in GreenHeir BlastHothead SleepyThunder AntiMagicBoy WallBreaker SilverAssassin small; do python orig_b5_prev.py $h & done; wait
python - <<'P'
import cv2,numpy as np; D='originality_batch5/tex/'; H="GreenHeir BlastHothead SleepyThunder AntiMagicBoy WallBreaker SilverAssassin".split(); r=[cv2.imread(D+'_p_'+h+'.png') for h in H]
cv2.imwrite(D+'_n1.jpg',np.vstack(r[:3])); cv2.imwrite(D+'_n2.jpg',np.vstack(r[3:]))
P
