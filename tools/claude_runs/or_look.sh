# or_look.sh keys level x z tag : push the scenes, film them, cut all strips at once (R -> v_r1..v_r3)
python or_push.py AnimeScenesOrangeReaper ReaperFX | grep -v PUSHED
python or_video.py $1 $2 $3 $4 $5 | grep -v "PUSHED\|compiles\|clean"
bash or_cut.sh $1 $5
