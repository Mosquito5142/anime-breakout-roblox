python fr_push.py SpiritFoxRig | tail -1
python fr_model.py m1 0.9 0.7 1 15 6 -24 0 10 0 >/dev/null; python fr_model.py m2 0.15 0 1 0 6 -36 0 14 0 >/dev/null; python fr_model.py m3 1 1 1 30 5 -14 0 11 -4; python fr_model.py m4 0.4 0.3 1 7 9 -17 0 12 -6
cd fox_rework; ffmpeg -y -loglevel error -i _m1.jpg -i _m2.jpg -i _m3.jpg -i _m4.jpg -filter_complex "[0][1]hstack[a];[2][3]hstack[b];[a][b]vstack,scale=1500:-1" _m.jpg
