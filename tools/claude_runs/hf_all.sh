# hf_all.sh <tag> - R ของที่เหลือ ชุดละ 3-4 ตัว (คลิปอัดได้ไม่เกิน 30 วิ)
t=$1
while read -r l; do timeout 70 python hf_scene.py $t $l; done <<'L'
RubberCaptain TriplePirate FlameChef
BlazingBrother CrimsonCaptain SpottedSurgeon
MaskedNinja CrimsonAvenger FoxRascal
CrimsonMoon BlindfoldMage PinkBrawler
ShadowSummoner CurseTyrant HauntedSwordsman
GreenHeir BlastHothead FrostfireProdigy
CheckeredBlade SleepyThunder OrangeFighter
RoyalPrince AntiMagicBoy WindProdigy
StarDelinquent GoldenNightLord OrangeReaper
SnowMaiden SpinningCaptain WallBreaker
SpikyAngler ShadowSovereign GoldenDancer
L
