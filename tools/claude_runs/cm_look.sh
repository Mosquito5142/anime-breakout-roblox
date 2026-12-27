# cm_look.sh keys level x z tag : push the scenes, film them, cut all strips at once
python cm_push.py AnimeScenesCrimsonMoon CrimsonFX SpiritFoxArmor | grep -v PUSHED
python cm_video.py $1 $2 $3 $4 $5 | grep -v "PUSHED\|compiles\|clean"
for k in $(echo $1 | grep -o .); do case $k in Q) python cm_strip.py Q $5 .8 3.1 20 5 v_q >/dev/null&;; E) python cm_strip.py E $5 .8 3.8 24 5 v_e >/dev/null&;; R) python cm_strip.py R $5 .8 3.8 20 5 v_r1 >/dev/null& python cm_strip.py R $5 3.8 6.8 20 5 v_r2 >/dev/null&;; esac; done; wait
