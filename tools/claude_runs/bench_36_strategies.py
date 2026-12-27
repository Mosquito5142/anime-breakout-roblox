"""bench_36_strategies.py : 36-Hero x 4-Strategy (Q / E / R / Mix) Real-Play BalanceSim benchmark.
Runs in Studio Edit mode via BalanceSim.luau (NEVER Play mode). Real paddle play & real energy gain.

Usage:
  python tools/claude_runs/bench_36_strategies.py [--push] [--trials 2] [--profile good|mid]
                                                  [--heroes H1,H2] [--limit 200] [--batch 2]
                                                  [--out tools/claude_runs/balance_36_report.txt]
"""
import argparse
import json
import os
import sys
import time

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "studiomcp"))
import mcp_helper
import pull_chunked as pc

T = mcp_helper.text_of

RARITY_ORDER = ["Common", "Rare", "Epic", "Legendary", "Mythic", "Prism"]
TARGET_RANGES = {
    "Common": (115.0, 140.0),
    "Rare": (95.0, 115.0),
    "Epic": (75.0, 92.0),
    "Legendary": (58.0, 72.0),
    "Mythic": (46.0, 56.0),
    "Prism": (36.0, 44.0),
}
PROFILES = {
    "good": "{react=0.2,blur=3,slip=0.5,dodge=0.8}",
    "mid": "{react=0.35,blur=6,slip=1.5,dodge=0.5}",
    "poor": "{react=0.5,blur=9,slip=2.5,dodge=0.2}",
}
STRATEGIES = [
    ("Q", '{"Q"}'),
    ("E", '{"E"}'),
    ("R", '{"R"}'),
    ("Mix", '{"R","E","Q"}'),
]
PUSH_TARGETS = [
    ("ServerScriptService.Server.BreakoutEngine", "src/Server/BreakoutEngine.luau"),
    ("ReplicatedStorage.Shared.HeroPowers", "src/Shared/HeroPowers.luau"),
    ("ReplicatedStorage.Shared.Roster", "src/Shared/Roster.luau"),
]


def lua(m, code, timeout=180):
    r = m.tool("execute_luau", {"datamodel_type": "Edit", "code": code, "timeout": timeout}, timeout=timeout + 30)
    txt = T(r)
    if r.get("result", {}).get("isError"):
        raise RuntimeError(f"Luau error: {txt}")
    return txt


def push_scripts(m):
    print("=== Pushing BreakoutEngine, HeroPowers, Roster to Studio (Edit) ===", flush=True)
    for studio_path, rel_file in PUSH_TARGETS:
        pc.push_chunked(m, studio_path, rel_file)
        expr = pc.get_expr(studio_path)
        res = lua(m, f'local f,e = loadstring({expr}.Source) return f and "OK" or ("ERR: "..tostring(e))', 30).strip()
        print(f"  compile {studio_path}: {res}", flush=True)
        if not res.startswith("OK"):
            raise RuntimeError(f"Compile check failed for {studio_path}: {res}")


def get_roster(m):
    code = """
local Roster = require(game.ReplicatedStorage.Shared.Roster)
local out = {}
for _, h in ipairs(Roster.Heroes) do
    out[#out + 1] = { id = h.Id, name = h.Name, rarity = h.Rarity, crew = h.Crew }
end
return game:GetService("HttpService"):JSONEncode(out)
"""
    return json.loads(lua(m, code, 30))


def install_sim(m):
    src = open(os.path.join(ROOT, "tools", "BalanceSim.luau"), encoding="utf-8").read().replace("\r\n", "\n")
    code = (
        'local old = game.ServerStorage:FindFirstChild("SimTemp")\n'
        'if old then old:Destroy() end\n'
        'local s = Instance.new("ModuleScript")\n'
        's.Name = "SimTemp"\n'
        's.Archivable = false\n'
        's.Source = [=======[\n' + src + '\n]=======]\n'
        's.Parent = game.ServerStorage\n'
        'return "sim_installed"'
    )
    return lua(m, code, 30).strip()


def remove_sim(m):
    try:
        return lua(m, 'local s = game.ServerStorage:FindFirstChild("SimTemp") if s then s:Destroy() end return "sim_removed"', 30).strip()
    except Exception as ex:
        return f"cleanup_warn: {ex}"


def run_batch(m, hero_ids, trials, profile_lua, limit, base_idx):
    ids_lua = "{" + ",".join(f'"{h}"' for h in hero_ids) + "}"
    strats_lua = "{" + ",".join(f'{{name="{name}", keys={klua}}}' for name, klua in STRATEGIES) + "}"
    code = f"""
local S = assert(loadstring(game.ServerStorage.SimTemp.Source))()
local HS = game:GetService("HttpService")
local HEROES = {ids_lua}
local STRATS = {strats_lua}
local WHO = {profile_lua}
local TRIALS = {trials}
local LIMIT = {limit}
local BASE_IDX = {base_idx}
local ENERGY_90 = (S.Cfg.ENERGY_MAX or 100) * 0.9

local function inForm(e, pl)
    local now = e.clock:Now()
    if e.IsInActiveSkillForm and e:IsInActiveSkillForm(pl) then
        return true
    end
    for _, b in e.balls do
        if not b.isClone and b.owner == pl and b.part and b.part.Parent then
            if (b.transformUntil and b.transformUntil > now)
                or b.transformBehavior ~= nil
                or (b.homingUntil and b.homingUntil > now)
                or b.figure8 ~= nil
                or b.thunderVertical ~= nil
                or b.wire ~= nil
                or b.orbitLoop ~= nil
                or b.wavePath ~= nil
                or b.bladeDance ~= nil
                or b.twinBlades ~= nil
                or b.strike ~= nil
                or (b.strikeHold and b.strikeHold > now)
                or b.blinkAt ~= nil
            then
                return true
            end
        end
    end
    return false
end

local results = {{}}
for hi, hid in ipairs(HEROES) do
    local hres = {{}}
    for si, strat in ipairs(STRATS) do
        local trialList = {{}}
        for tr = 1, TRIALS do
            math.randomseed(100003 * (BASE_IDX + hi) + 1009 * si + 37 * tr)
            local steps, activeSteps, formEnds, refill90 = 0, 0, 0, 0
            local prevForm = false
            local t5k = nil
            local startHearts = nil
            local ok, r = pcall(S.play, hid, WHO, strat.keys, 3, function(ai, e, st)
                if not startHearts then
                    startHearts = (e.rules and e.rules.Hearts) or 5
                end
                steps += 1
                local cur = inForm(e, st.player)
                if cur then
                    activeSteps += 1
                end
                if prevForm and not cur then
                    formEnds += 1
                    if st.energy >= ENERGY_90 then
                        refill90 += 1
                    end
                end
                prevForm = cur
                if not t5k and (ai.dealt or 0) >= 5000 then
                    t5k = e.clock:Now()
                    if ai.callbacks and ai.callbacks.onBossDefeated then
                        ai.callbacks.onBossDefeated()
                    end
                end
            end, LIMIT)
            if ok then
                local sh = startHearts or 5
                local hl = sh - (r.hearts or 0)
                local afPct = steps > 0 and (activeSteps * 100.0 / steps) or 0
                trialList[#trialList + 1] = {{
                    ok = true,
                    t5k = t5k or LIMIT,
                    reached = (t5k ~= nil),
                    matchTime = r.time or 0,
                    dealt = math.floor(r.dealt or 0),
                    heartsLost = hl,
                    activePct = math.floor(afPct * 10 + 0.5) / 10,
                    formEnds = formEnds,
                    refill90 = refill90,
                    lost = (not t5k and (r.hearts or 0) <= 0),
                }}
            else
                trialList[#trialList + 1] = {{
                    ok = false,
                    err = tostring(r),
                    t5k = LIMIT,
                    reached = false,
                    matchTime = 0,
                    dealt = 0,
                    heartsLost = 5,
                    activePct = 0,
                    formEnds = 0,
                    refill90 = 0,
                    lost = true,
                }}
            end
        end
        hres[strat.name] = trialList
    end
    results[hid] = hres
end
return HS:JSONEncode(results)
"""
    raw = lua(m, code, timeout=300)
    return json.loads(raw)


def summarize(roster, raw_results, args, elapsed_s):
    by_id = {h["id"]: h for h in roster}
    hero_summaries = []
    errors = []

    for h in roster:
        hid = h["id"]
        if hid not in raw_results:
            continue
        sdata = raw_results[hid]
        strat_stats = {}
        for sname, _ in STRATEGIES:
            tlist = sdata[sname]
            for tr in tlist:
                if not tr.get("ok"):
                    errors.append((hid, sname, tr.get("err", "unknown")))
            n = len(tlist)
            avg_t5k = sum(t["t5k"] for t in tlist) / n
            reached_n = sum(1 for t in tlist if t["reached"])
            avg_af = sum(t["activePct"] for t in tlist) / n
            max_af = max(t["activePct"] for t in tlist)
            sum_r90 = sum(t["refill90"] for t in tlist)
            sum_fe = sum(t["formEnds"] for t in tlist)
            avg_hl = sum(t["heartsLost"] for t in tlist) / n
            min_hl = min(t["heartsLost"] for t in tlist)
            avg_dealt = sum(t["dealt"] for t in tlist) / n
            lost_n = sum(1 for t in tlist if t.get("lost"))
            strat_stats[sname] = {
                "avg_t5k": avg_t5k,
                "reached": reached_n,
                "trials": n,
                "avg_af": avg_af,
                "max_af": max_af,
                "refill90": sum_r90,
                "formEnds": sum_fe,
                "avg_hl": avg_hl,
                "min_hl": min_hl,
                "avg_dealt": avg_dealt,
                "lost": lost_n,
            }

        best_strat = min(STRATEGIES, key=lambda x: strat_stats[x[0]]["avg_t5k"])[0]
        best_t5k = strat_stats[best_strat]["avg_t5k"]
        max_af_strat = max(STRATEGIES, key=lambda x: strat_stats[x[0]]["max_af"])[0]
        max_af_val = strat_stats[max_af_strat]["max_af"]
        total_r90 = sum(strat_stats[s]["refill90"] for s, _ in STRATEGIES)
        min_hl_strat = min(STRATEGIES, key=lambda x: strat_stats[x[0]]["avg_hl"])[0]
        min_hl_val = strat_stats[min_hl_strat]["avg_hl"]

        flags = []
        if max_af_val > 55.0:
            flags.append(f"AF>{55}({max_af_strat}:{max_af_val:.1f}%)")
        if total_r90 > 0:
            r90_strats = [f"{s}:{strat_stats[s]['refill90']}" for s, _ in STRATEGIES if strat_stats[s]["refill90"] > 0]
            flags.append("R90(" + ",".join(r90_strats) + ")")
        if strat_stats[best_strat]["reached"] == 0:
            flags.append("DNF")

        hero_summaries.append({
            "id": hid,
            "name": h["name"],
            "rarity": h["rarity"],
            "strats": strat_stats,
            "best_strat": best_strat,
            "best_t5k": best_t5k,
            "max_af": max_af_val,
            "max_af_strat": max_af_strat,
            "total_r90": total_r90,
            "min_hl": min_hl_val,
            "min_hl_strat": min_hl_strat,
            "flags": flags,
        })

    lines = []
    lines.append("=" * 126)
    lines.append(
        f"36-HERO 4-STRATEGY REAL-PLAY BALANCESIM REPORT | Stage=LV3 Endless | Target=5000 Score | Cap={args.limit}s | "
        f"Trials={args.trials} | Bot={args.profile} | Wall={elapsed_s:.1f}s"
    )
    lines.append("=" * 126)

    rarity_avgs = {}
    for rar in RARITY_ORDER:
        group = [x for x in hero_summaries if x["rarity"] == rar]
        if not group:
            continue
        group.sort(key=lambda x: x["best_t5k"])
        lo, hi = TARGET_RANGES[rar]
        lines.append("")
        lines.append(f"--- {rar.upper()} ({len(group)}) | Target Best T5k: {lo:.0f}s - {hi:.0f}s ---")
        lines.append(
            f"{'HeroId':<20} {'Q_T5k':>7} {'E_T5k':>7} {'R_T5k':>7} {'Mix_T5k':>8} | "
            f"{'Best':>7} {'Str':>3} | {'MaxAF%':>7} {'AFStr':>5} {'R90':>4} {'MinHL':>5} | Flags"
        )
        lines.append("-" * 126)

        for x in group:
            st = x["strats"]
            def fmt_t(s):
                v = st[s]["avg_t5k"]
                mark = "*" if st[s]["reached"] < st[s]["trials"] else " "
                return f"{v:6.1f}{mark}"

            tier_flag = ""
            if x["best_t5k"] < lo:
                tier_flag = f"FAST({x['best_t5k']-lo:+.1f}s)"
            elif x["best_t5k"] > hi:
                tier_flag = f"SLOW({x['best_t5k']-hi:+.1f}s)"
            all_flags = list(x["flags"])
            if tier_flag:
                all_flags.append(tier_flag)

            lines.append(
                f"{x['id']:<20} {fmt_t('Q'):>7} {fmt_t('E'):>7} {fmt_t('R'):>7} {fmt_t('Mix'):>8} | "
                f"{x['best_t5k']:6.1f}s {x['best_strat']:>3} | "
                f"{x['max_af']:6.1f}% {x['max_af_strat']:>5} {x['total_r90']:4d} {x['min_hl']:5.1f} | "
                f"{', '.join(all_flags)}"
            )

        avg_best = sum(x["best_t5k"] for x in group) / len(group)
        min_best = min(x["best_t5k"] for x in group)
        max_best = max(x["best_t5k"] for x in group)
        avg_q = sum(x["strats"]["Q"]["avg_t5k"] for x in group) / len(group)
        avg_e = sum(x["strats"]["E"]["avg_t5k"] for x in group) / len(group)
        avg_r = sum(x["strats"]["R"]["avg_t5k"] for x in group) / len(group)
        avg_m = sum(x["strats"]["Mix"]["avg_t5k"] for x in group) / len(group)
        rarity_avgs[rar] = (avg_best, min_best, max_best, len(group))
        lines.append("-" * 126)
        lines.append(
            f"{'AVG ' + rar:<20} {avg_q:6.1f}  {avg_e:6.1f}  {avg_r:6.1f}  {avg_m:7.1f}  | "
            f"{avg_best:6.1f}s     | range [{min_best:.1f}s .. {max_best:.1f}s] (target {lo:.0f}..{hi:.0f}s)"
        )

    lines.append("")
    lines.append("(* = at least 1 trial did not reach 5,000 Score before defeat/cap)")
    lines.append("")
    lines.append("=" * 126)
    lines.append("RARITY PYRAMID SUMMARY (Best T5k)")
    lines.append("=" * 126)
    lines.append(f"{'Rarity':<12} {'N':>3} {'AvgBest':>9} {'MinBest':>9} {'MaxBest':>9} {'Target':>13} {'Overlap/Order'}")
    prev_rar = None
    prev_min = None
    for rar in RARITY_ORDER:
        if rar not in rarity_avgs:
            continue
        avg_b, min_b, max_b, cnt = rarity_avgs[rar]
        lo, hi = TARGET_RANGES[rar]
        note = "OK"
        if prev_min is not None and max_b >= prev_min:
            note = f"OVERLAP with {prev_rar} (max {max_b:.1f}s >= {prev_rar} min {prev_min:.1f}s)"
        if avg_b < lo or avg_b > hi:
            note += f" | AVG_OUT_OF_TARGET"
        lines.append(f"{rar:<12} {cnt:3d} {avg_b:8.1f}s {min_b:8.1f}s {max_b:8.1f}s {lo:5.0f}-{hi:<5.0f}s  {note}")
        prev_rar, prev_min = rar, min_b

    lines.append("")
    lines.append("=" * 126)
    lines.append("FLAGGED LOOPS (ActiveForm% > 55% OR Refill90 > 0)")
    lines.append("=" * 126)
    loop_count = 0
    for x in hero_summaries:
        for sname, _ in STRATEGIES:
            st = x["strats"][sname]
            if st["max_af"] > 55.0 or st["refill90"] > 0:
                loop_count += 1
                lines.append(
                    f"  [LOOP] {x['id']:<20} ({x['rarity']:<9}) strat={sname:<3} "
                    f"MaxAF={st['max_af']:5.1f}% AvgAF={st['avg_af']:5.1f}% "
                    f"Refill90={st['refill90']}/{st['formEnds']} "
                    f"HeartsLost={st['avg_hl']:.1f} T5k={st['avg_t5k']:.1f}s"
                )
    if loop_count == 0:
        lines.append("  NONE! (0 strategies with ActiveForm% > 55% or Refill90 > 0)")

    lines.append("")
    lines.append("=" * 126)
    lines.append("LOW-RISK / ZERO-HEART-LOSS CHECK (Avg HeartsLost == 0 AND MaxAF% >= 35%)")
    lines.append("=" * 126)
    zhl = 0
    for x in hero_summaries:
        for sname, _ in STRATEGIES:
            st = x["strats"][sname]
            if st["avg_hl"] == 0 and st["max_af"] >= 35.0:
                zhl += 1
                lines.append(
                    f"  [0-HL] {x['id']:<20} ({x['rarity']:<9}) strat={sname:<3} "
                    f"MaxAF={st['max_af']:5.1f}% Refill90={st['refill90']}/{st['formEnds']} T5k={st['avg_t5k']:.1f}s"
                )
    if zhl == 0:
        lines.append("  NONE")

    lines.append("")
    lines.append("=" * 126)
    lines.append("DETAILED PER-STRATEGY BREAKDOWN (ActiveForm% / Refill90 / HeartsLost)")
    lines.append("=" * 126)
    for rar in RARITY_ORDER:
        group = [x for x in hero_summaries if x["rarity"] == rar]
        if not group:
            continue
        group.sort(key=lambda x: x["best_t5k"])
        for x in group:
            parts = []
            for sname, _ in STRATEGIES:
                st = x["strats"][sname]
                parts.append(f"{sname}:T={st['avg_t5k']:5.1f}s AF={st['max_af']:4.1f}% R90={st['refill90']}/{st['formEnds']} HL={st['avg_hl']:.1f}")
            lines.append(f"  {x['id']:<19} ({rar[:4]}) | " + " | ".join(parts))

    if errors:
        lines.append("")
        lines.append(f"RUNTIME ERRORS ({len(errors)}):")
        for hid, sname, err in errors:
            lines.append(f"  {hid} [{sname}]: {err}")

    return "\n".join(lines) + "\n", {"heroes": hero_summaries, "errors": errors}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--push", action="store_true", help="Push BreakoutEngine, HeroPowers, Roster to Studio first")
    ap.add_argument("--trials", type=int, default=2, help="Trials per (hero, strategy)")
    ap.add_argument("--profile", choices=list(PROFILES.keys()), default="good", help="Bot skill profile")
    ap.add_argument("--heroes", type=str, default="", help="Comma-separated subset of hero IDs")
    ap.add_argument("--limit", type=int, default=200, help="Match time cap in seconds")
    ap.add_argument("--batch", type=int, default=3, help="Heroes per Luau call")
    ap.add_argument("--out", type=str, default=os.path.join(ROOT, "tools", "claude_runs", "balance_36_report.txt"))
    args = ap.parse_args()

    m = mcp_helper.MCP()
    m.init()
    t0 = time.time()
    try:
        if args.push:
            push_scripts(m)

        roster = get_roster(m)
        if args.heroes:
            want = set(x.strip() for x in args.heroes.split(",") if x.strip())
            roster = [h for h in roster if h["id"] in want]
        print(f"=== BalanceSim 4-Strategy Benchmark: {len(roster)} heroes x 4 strats x {args.trials} trials (profile={args.profile}, limit={args.limit}s) ===", flush=True)

        print("  " + install_sim(m), flush=True)
        raw_results = {}
        hero_ids = [h["id"] for h in roster]
        for i in range(0, len(hero_ids), args.batch):
            chunk = hero_ids[i : i + args.batch]
            bt0 = time.time()
            res = run_batch(m, chunk, args.trials, PROFILES[args.profile], args.limit, i)
            raw_results.update(res)
            bt = time.time() - bt0
            brief = []
            for hid in chunk:
                best = min(
                    sum(t["t5k"] for t in res[hid][s]) / len(res[hid][s])
                    for s, _ in STRATEGIES
                )
                max_af = max(
                    max(t["activePct"] for t in res[hid][s])
                    for s, _ in STRATEGIES
                )
                r90 = sum(sum(t["refill90"] for t in res[hid][s]) for s, _ in STRATEGIES)
                brief.append(f"{hid}(best={best:.1f}s,AF={max_af:.0f}%,R90={r90})")
            print(f"  [{i+len(chunk):2d}/{len(hero_ids)}] {bt:4.1f}s | " + " ".join(brief), flush=True)

        elapsed = time.time() - t0
        report_txt, summary_json = summarize(roster, raw_results, args, elapsed)
        print("\n" + report_txt, flush=True)

        if not args.heroes:
            os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
            with open(args.out, "w", encoding="utf-8") as f:
                f.write(report_txt)
            json_path = os.path.splitext(args.out)[0] + ".json"
            with open(json_path, "w", encoding="utf-8") as f:
                json.dump(summary_json, f, indent=2)
            print(f"Saved report -> {args.out}", flush=True)
    finally:
        print("  " + remove_sim(m), flush=True)
        m.close()


if __name__ == "__main__":
    main()
