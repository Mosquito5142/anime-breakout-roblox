
import pathlib
p = pathlib.Path(r"C:\Users\mos\Documents\GitHub\anime-breakout-roblox\tools\claude_runs\review_hero.py")
txt = p.read_text(encoding="utf-8")
old_block = '''-- Unlock & equip in-memory ONLY (mark readOnly or do not trigger DataStore save)
local prof = PDM.GetProfile(p)
if prof then
    local found = false
    for _, id in ipairs(prof.UnlockedHeroes or {{}}) do
        if id == "{HERO}" then found = true break end
    end
    if not found then
        prof.UnlockedHeroes = prof.UnlockedHeroes or {{}}
        table.insert(prof.UnlockedHeroes, "{HERO}")
    end
    prof.EquippedHero = "{HERO}"
    p:SetAttribute("Hero", "{HERO}")
end'''
new_block = '''-- Temporary in-memory override ONLY (never touches profiles or DataStore)
local GC = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameConfig"))
local h = GC.HeroById["{HERO}"]
if not h then return "UNKNOWN_HERO:{HERO}" end
PDM.GetEquippedHero = function(_pl) return h end
p:SetAttribute("Hero", "{HERO}")'''
assert old_block in txt, "old_block not found"
p.write_text(txt.replace(old_block, new_block), encoding="utf-8")
print("Patched review_hero.py")

