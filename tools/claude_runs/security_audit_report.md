# Red-Team Security Audit, pass 2 (after v321)

Date: 2026-12-26. Scope: `src/Server`, `src/Shared`, `src/Client`, and every script in the open place.
Not published, not committed.

## 1. Found and fixed

| # | Severity | Problem | Fix |
|---|---|---|---|
| 1 | **Critical** | **Permanent invulnerability.** `isDashing` ended only when a later `PaddleInput` carried a boolean. Dash once, then send `nil`: every boss attack counted as a perfect dodge for the rest of the match (free energy, dodge quest, no stun). | `BossAI:Spared` uses only the server's own dash timer; `PaddleInput` recomputes `isDashing` on every packet. |
| 2 | **High** | **Save-scumming summons.** After the save was handed over for a teleport, the old server still accepted rolls. Roll, cancel the teleport if the result is good, let it go through if it is bad. | Rolls, equips, awakening and receipts are refused from the start of the hand-over until it is given up. |
| 3 | **High** | **Late server could overwrite a newer save** (rollback / dupe): a released save has no lock, and "no lock" was accepted as "mine". | Every save carries an `Owner`; only the server that last claimed it may write. |
| 4 | **High** | **Rejoining the same server within a second** gave the player the old, already released profile: nothing from that visit was ever saved. | Loading waits for the last save, then reads fresh. |
| 5 | **High** | **DataStore flood.** Every equip, roll and awakening wrote to the store (up to 3 a second for one player), using up the budget shared by everybody's saves and purchases. | First save at once, later ones joined, at most one per 8 s per player. Purchases still save immediately. |
| 6 | **High** | **Testing saves would go live.** Turning `TEST_MODE` off kept the same data store, so testers would launch with 99,999 coins. | Test and live saves use separate stores (`..._v1` and `..._Live1`). |
| 7 | Medium | Game pass granted on the "purchase finished" signal alone. | Ownership is confirmed with `UserOwnsGamePassAsync` first (Studio test purchases excepted). |
| 8 | Medium | 2x / VIP / subscription bonus read from Player attributes. A client cannot change those on the server, but it was one careless `SetAttribute` away from being wrong. | Kept in a server-only table; the attributes are for display. |
| 9 | Medium | Shield could move at 2.6x speed for ever. | A distance budget: 1.6x sustained (dragging needs 1.5x), 0.35 s of burst, plus the dash and the team speed buff. |
| 10 | Medium | Teleport data accepted without checking where it came from. | `SourcePlaceId` must be this place. |
| 11 | Medium | An error while a match was being set up left the server "Playing" for ever: nobody could play there. | Set-up is protected and undone on failure. |
| 12 | Medium | Unreadable save left the player loading for ever. | Falls back to a temporary profile that is never written. |
| 13 | Medium | Players could fling or push others out of party circles. | Characters no longer collide with each other. |
| 14 | Low | Fusion (F) could be started while stunned. | Refused, like R. |
| 15 | Low | One failing timed effect (say, somebody leaving mid-scene) swallowed the others due in the same moment. | Each runs protected and is reported. |
| 16 | Low | Log and queue flooding through `TestEnergy` and through the server-to-client events. | Silent refusal; server-only events drain what clients send. |

Also corrected along the way:
- **v321 regression:** the `GetProfile` limit (12) was below what a normal join uses (about 14), so real players could get an empty answer and stale screens. Now 40.
- **Second Starter Pack purchase:** was refused for good although the Robux were already taken. It now pays its 1,500 coins.
- "Daily cap reached" was reported wrongly for players with a coin bonus.

## 2. Checked and found safe

- All 11 client-to-server events and all 7 functions: NaN, infinity, negatives, fractions, long strings, nested tables, missing arguments.
- 40 simultaneous summons with money for one: exactly one goes through. An error inside a summon never locks the player out.
- Receipts: granted once when asked repeatedly, when the store is down, and when the player leaves mid-purchase.
- Daily cap (80) holds across 8 rejoins; quests pay once a day.
- Skills: only the hero equipped at the start, only with energy, never while stunned (except the one skill designed for it).
- Ball, blocks, boss and projectiles are anchored and simulated by the server. 0 unanchored parts in Workspace; the server never reads character positions during a match.
- `HttpEnabled` and `LoadStringEnabled` are off.

### TEST_MODE
Every use was read. With it off (tested live): 250 coins, no free hero, nothing unlocked, stages 2 and 3 locked, `TestEnergy` dead, real leaderboards, separate saves. It is still **on**, as asked.

## 3. How it was tested

`python tools/claude_runs/sec2_pen.py` (about 50 s): economy attacks on copies of the data module with pretend stores, so no real save is touched, then attacks through the real remotes in a real solo raid, then ordinary play.
`python tools/claude_runs/sec2_dash.py`: LV3 with the real client and real keys.

| Run | Result |
|---|---|
| Penetration suite (economy, live attacks, ordinary play) | all passed, 0 console errors |
| LV3 with real keys | server follows the client exactly; only one of the four dash checks ended mid-street, the other three ended at a wall |
| Older regressions: awakening data, 36-hero audit, 108 skills, fusions | all passed, 0 script errors |
| Two real clients (one fights LV1, one in the lobby) | 0 server errors, nothing leaks into the lobby |

The tests caught one bug in this audit's own work: the first version of fix 3 would have stopped all saving after a server change. Fixed, and covered by a test with four server changes in a row.

Changes to older tests: `aw1_unit` lifts the rate limit and button pause in its private copy, and skips the purchase block of the Haunted Swordsman copy, which is not in the shop now.

**Neon:** this audit added none. `BossAI`, `Shirogane`, `Verdan` and ten client scripts still name `Material.Neon` in their source, as before; not touched here.

**Not tested**
- Real DataStore, real purchases and real teleports: Studio has API access off, so these ran against stand-ins.
- Team raids with several real clients, phone and gamepad.

**Cannot be prevented:** a bot that moves its shield perfectly at legal speed. The server decides everything that counts, but it cannot tell a good player from a program.

## 4. Before launch

**Must do**
- [ ] Set `GameConfig.TEST_MODE = false`, then publish. Everybody then starts with a clean save; anything earned or bought while testing stays in the test store.
- [ ] **Do not sell yet what the code does not deliver:**
  - `BallTrailPack` (99 R$): its three styles (`FlameComet`, `VoidRift`, `LightningArc`) do not exist, so the buyer gets nothing.
  - `AutoSummon` (149 R$): no such mode in the code.
  - Hero Pass: the daily summon ticket is missing. VIP: the golden name tag is missing. Starter Pack: the special trail is missing.
- [ ] Coins sold for Robux make the summons **paid random items** under Roblox's rules. The code never asks `PolicyService` (`ArePaidRandomItemsRestricted`); it has to before coin packs go on sale.
- [ ] Haunted Ring Swordsman copies are no longer in the shop list, though the plan has them at 249 R$.

**Should do**
- [ ] `_FusionCaptureProbe` in StarterPlayerScripts is a leftover capture tool that every player would download. Harmless (it waits for an event that never comes), but it should go. Left in place because it was not made in this task.
- [ ] Old script backups in ServerStorage: players cannot see them, but they can be removed.
- [ ] After publishing, on a private server: one real purchase, one team raid there and back, one quick rejoin.
