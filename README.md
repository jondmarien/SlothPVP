# SlothPVP

SlothPVP is a **1v1 knockback game for Roblox**. Race for apples, knock your opponent off the arena and watch for the floor to open under you. Each match lasts six one-minute rounds, from dusk to midnight, and should easily fit within ten minutes. It is a 1v1 game; a future 3v3 could be added later.

![Demon Time begins at 9 PM in round four. A Caveman with a Stop Sign chases the practice bot toward an apple.](docs/m1-playtest.png)

**Milestone 1 is playable in Studio.** A full solo match against the practice bot passed. The two-player duel still needs a two-client playtest. **Milestone 2 is next.** Some M1 behaviour still follows older rules and is listed under [M1 rules to update](#m1-rules-to-update).

[Play in Studio](#play-in-studio) · [Controls](#controls) · [Loadouts](#loadouts) · [Verification](#verification) · [Roadmap](#roadmap)

## How to play

1. Open **Loadout** in Dusk Plaza. Pick one movement style and one weapon for your own avatar. You start with Caveman and Stop Sign.
2. Stand on the **gold pad** for practice or have both players stand on the **mint pad** for a duel. Hold the pad for 1.5 seconds. Only one match runs at a time.
3. Collect glowing apples. An apple becomes collectible one second after it drops. Up to two can be on the arena at once.
4. Watch for **Centre opening**. The door flashes and sounds a warning for two seconds, then opens for three seconds. The cycle repeats every 12 seconds.
5. Win rounds by collecting more apples than your opponent. The player with more round wins wins the match. A match drawn after six rounds goes to Sloth, which is the only time the clock reaches midnight.

| Dusk Plaza | The centre trap |
| --- | --- |
| ![Mint duel pad on the left and gold practice pad on the right in Dusk Plaza](docs/m1-lobby.jpg) | ![The centre trap flashes red as the warning appears above the arena](docs/m1-trap.jpg) |

*These two screenshots show earlier local playtests. The palette and props are placeholders while the art direction is undecided.*

All six rounds use **Greed** on **ARENA**. Demon Time begins in round four at 9 PM and changes the lighting and sound. The scoring rules stay the same. Falling through the trap or off the rim sends you to the opposite edge, where you’re immobilized for two seconds. *(The design doc now says one second of immobility and two seconds of invulnerability; see below.)* Weapons deal knockback only.

## Controls

| Action | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move and auto-sprint | WASD | Left stick | Virtual stick |
| Roll | Q | B | Roll |
| Attack | Left click | X | Attack |

Moving drains stamina. At zero stamina, you move at **70% speed**. Standing still refills the bar in **2.5 seconds**. *(The design doc now says 1.0 seconds, starting after a 0.5-second delay; see below.)* You can roll even at zero stamina. Every roll empties the bar and has a 0.6-second cooldown. You can still get hit during a roll. Attacks cost no stamina.

### Movement feel A/B toggle

Acceleration, deceleration and turn speed are switchable so their effect on juking can be compared directly. The flag is `Movement.jukeInertia` in [Tuning](src/shared/Config/Tuning.luau) and is **on by default**.

| `jukeInertia` | What happens |
| --- | --- |
| `true` (default) | Velocity ramps toward the target at `acceleration` 90 / `deceleration` 120 studs/s², and facing turns at `turnSpeedDegrees` 540°/s. The Character Controller Library gets matching ramp times. |
| `false` | Movement snaps instantly to the target velocity, and facing snaps to the movement direction. Ramp times go to zero and the facing constraint becomes rigid. |

To flip it in Studio without touching code, set an attribute on Workspace:

```lua
workspace:SetAttribute("JukeInertia", false)
```

Attributes replicate from the server, and the server is authoritative, so it and every client resolve the same value. Delete the attribute to fall back to the config value. The attribute name lives in `Movement.jukeInertiaAttribute`.

## Loadouts

Speed is measured in studs per second, roll distance in studs and stamina drain in points per second out of 100.

| Style | Speed | Roll distance | Drain | Roll |
| --- | ---: | ---: | ---: | --- |
| Unicycle | 24 | 10 | 17 | Short barrel roll |
| Hedgehog | 24 | 16 | 25 | Spin dash |
| Astronaut | 16 | 24 | 17 | Long, low-gravity roll |
| Wizard | 20 | 24 | 25 | Quick shift with a brief fade |
| Zombie | 16 | 16 | 12 | Lunge with a sideways wobble |
| Caveman | 20 | 10 | 12 | Short forward roll (design: skips on all fours, chimp style) |

| Weapon | Reach (studs) | Arc | Weight | Power | Effect |
| --- | ---: | ---: | --- | --- | --- |
| Stop Sign | 12 | 40° | High | Medium | Narrow swing with full reach at the tip |
| Feather Duster | 12 | 40° | Medium | Low | Clears horizontal momentum before a small push |
| Scissors | 8 | 24° | Low | Low | Passable length but a thin slice: the narrowest arc in the game, with low knockback |
| Cymbals | 5 | 180° | Low | Medium | A conical soundwave expands and lingers for 0.5 seconds. Each swing hits once per opponent. |
| Box Fan | 5 | 130° | Medium | High | Wide, short-range gust |
| Hose | 8 | 80° | High | High | One-second windup and a 2.5-second reload |

See [Tuning](src/shared/Config/Tuning.luau), [Styles](src/shared/Config/Styles.luau) and [Weapons](src/shared/Config/Weapons.luau) for the values used in play.

## Play in Studio

The project uses [Rojo](https://rojo.space/docs/v7/) and [Rokit](https://github.com/rojo-rbx/rokit). On Jon’s Windows setup, keep `ROKIT_ROOT` set to `E:\DevTools\rokit`. The pinned tool versions live in [rokit.toml](rokit.toml).

```powershell
git clone https://github.com/jondmarien/SlothPVP.git
cd SlothPVP
rokit install
rojo serve default.project.json
```

1. Open the SlothPVP place in Roblox Studio and save a backup before syncing.
2. In **Explorer**, select **Workspace** and confirm **AuthorityMode** is **Server**. In **Avatar Settings → Movement → Motion System**, select **Classic Movement**. High-Fidelity is optional and untested.
3. In **Plugins → Rojo**, connect to **localhost:34873**. Check that the sync preview says SlothPVP.
4. Press **Play**. The server builds Dusk Plaza and ARENA at runtime.

For a standalone local build, run `rojo build default.project.json -o SlothPVP-M1.rbxl` and open the resulting file in Studio. Standalone builds can lack the experience’s Avatar Settings. Use the synced experience to evaluate Classic Movement.

## Verification

```powershell
rojo build default.project.json -o build-check.rbxl
selene src
stylua --check src
rojo build tests.project.json -o M1-Tests.rbxl
```

Open **M1-Tests.rbxl** in Studio, press **Play** and look for `M1 simulation checks passed: 6 styles, 6 weapons` in Output. The test project runs separately from the game.

| Check | Result |
| --- | --- |
| Rojo, Selene and StyLua | Passed with zero lint errors or warnings |
| Simulation checks | M1 passed for all six styles; the suite now covers six weapons, the A/B toggle and Sloth. Re-run **M1-Tests.rbxl** in Studio to confirm the new checks. |
| Movement A/B logic | Passed 19 offline assertions on the shared Motion and Sloth modules |
| Solo practice | Completed six rounds and returned to the lobby with the bot and apples removed |
| Synced Classic Movement | Verified running, exhaustion, roll distance, ring-outs and round-four Demon Time |
| Two-client duel, touch and controller layouts, High-Fidelity | Still to test |

Studio reported an asset type mismatch for `203785492` in the initial test place and subsequent runs. The final playtests showed no M1 script errors or warnings. See the [networking decision and playtest notes](docs/m1-netcode-decision.md) for details.

## Project guide

| Path | Responsibility |
| --- | --- |
| [default.project.json](default.project.json) | Maps Luau into Studio and defines input bindings, remotes and server authority settings |
| [src/SlothModules.luau](src/SlothModules.luau) | Resolves the shared ModuleScript even when an unrelated folder has the same name |
| [src/shared](src/shared) | Shared simulation and frozen configuration, including the [playtest palette](src/shared/Config/Theme.luau) |
| [src/server](src/server) | Match loop, stage, fighters, equipment, hit detection, bot and modes |
| [src/client](src/client) | Movement prediction, combat effects, loadout menu, HUD and lighting |
| [src/tests](src/tests) | Simulation checks mapped only by [tests.project.json](tests.project.json) |

The [server-authoritative simulation](https://create.roblox.com/docs/projects/server-authority) runs at 60 Hz. The [Input Action System](https://create.roblox.com/docs/input/input-action-system) supplies roll and attack input. The [Character Controller Library](https://create.roblox.com/docs/characters/character-controller-library) drives normal running. Rolls and knockback temporarily control horizontal velocity.

The server resolves hits with box and radius queries, then checks distance and facing. It validates `LoadoutSelect` in the lobby, sends reliable `RoundState` updates and uses `SyncStats` for loss-tolerant HUD snapshots. `VoteMode` is reserved for a later milestone.

Edit strict Luau on disk under `src/`. Weld props to the player’s avatar, keep match state on the server and clean up round-specific resources. See [AGENTS.md](AGENTS.md) for the project rules.

## Roadmap

Francis designed the game. The [M1 brief](docs/m1-prompt.md) is the historical Milestone 1 brief and fills in playtest defaults. Milestone 1 and the Scissors / A-B toggle follow-up (PR #3) are merged on `main`. **Milestone 2 is next**, together with the M1 rule fixes below.

| Milestone | Status and planned work |
| --- | --- |
| M1 | **Done.** One arena, Greed, six rounds, practice bot, six Styles and six Weapons, movement A/B toggle. |
| M2 | **Next.** Fix the M1 rules that changed in the design doc (below). Then OBBY and ROYALE stages, Lust, Wrath and the Demon Time variants (Gluttony, Envy, Pride), loser-picks, the Sloth tiebreaker and result screen, round-start grandfather-clock cutscenes and title cards, and match quality (forfeit and AFK). 1v1 only. |
| M3 | Matchmaking for 1v1, including the AFK queue lock-out. 2v2 is dropped. A possible later 3v3 would be nine rounds of staggered 1v1s, where each player plays each opposing player; after each round the losing team votes for the next game, and a 1/1/1 vote is redone. |
| M4 | Replayability, cosmetics and Quickplay/Ranked: persistent player data, the Sins currency, quests, cosmetics, Repentance, and a ranked queue alongside Quickplay. Every player starts with all Styles and Weapons unlocked. |
| M5 | Competitive integrity and seasons. |
| M6 | Live operations, Hubris mode and other extra modes, and optional Robux cosmetics or passes only with Jon's explicit approval. |

### M1 rules to update

The design doc changed these rules on Dec 17. The M1 code on `main` still uses the older values.

| Rule | Design doc (Dec 17) | `main` today |
| --- | --- | --- |
| Stamina refill | 1.0 s, starting after a 0.5 s delay of standing still (no stutter-step refill) | 2.5 s, no delay |
| Ring-out respawn | Opposite edge after 1 s immobility and 2 s invulnerability | 2 s immobility |
| ARENA trap door | Centre panel is 60% of the stage (unclear whether width or area) | Radius 14 on a radius-60 stage |
| Cymbals | Expanding conical soundwave | Radius (sphere) query clipped to the clap arc |
| Round clock colors | Title cards: yellow, orange, deep orange, red, deep red, crimson; Midnight black with a crimson aura | Peach-to-navy placeholder sky ramp |

A hit already stops a roll (`RollUntil` is cleared on knockback), which matches the doc. Shift has no sprint function, as the doc says.

### Design doc rules (Dec 17)

**Match.** 1v1. Exactly six 60-second rounds; rounds 4-6 are Demon Time. The whole match should easily fit within ten minutes. The first round's game is random. The loser of each round picks the next game and cannot repeat their own most recent pick. A tie after six rounds goes to **Sloth**: least distance travelled, fewest weapon swings and fewest rolls over the match, best two out of three.

**Match quality.** Forfeit is a greyed-out button that becomes clickable after three consecutive lost rounds and greys out again after a win; forfeiting takes the loss without extra penalty. If a player gives no movement input for two consecutive rounds, the match ends: no result in rounds 1-2, otherwise the AFK player takes the loss and a queue lock-out (lock-out comes with matchmaking).

**Movement.** Sprint is automatic while moving with stamina, for balance, and Shift has no function. At zero stamina you move at 70% speed. Stamina drains while moving and refills after standing still for 0.5 s, taking 1.0 s. Rolling empties the bar, gives no invincibility frames, ignores turn-speed limits, and can be stopped by a well-placed hit. Attacks cost no stamina.

**Stages.** All closed and circular. Falling off respawns you at the opposite edge after 1 s immobility and 2 s invulnerability. **ARENA** (Greed, Gluttony) has a centre trap door covering 60% of the stage. **OBBY** (Lust, Envy) adds a jungle gym. **ROYALE** (Wrath, Pride) has an outer edge that periodically crumbles away in rings.

**Clock and presentation.** Each round starts with a very short grandfather-clock cutscene and a title card: Round 1 (6 PM) `DUSK` in yellow, R2 (7 PM) orange, R3 (8 PM) deep orange, R4 (9 PM) `DEMON TIME` in red, R5 (10 PM) deep red, R6 (11 PM) crimson. `MIDNIGHT` (12 AM), black text with a crimson aura, plays only when Sloth decides the match, before the winner and each player's stats. The palette takes inspiration from sunsets, blood moons and lunar eclipses. The overall art style is still undecided.

<details>
<summary>Modes</summary>

| Stage | Mode | Demon Time variant |
| --- | --- | --- |
| ARENA | **Greed**: collect the most apples. An apple can be picked up one second after it drops and stays until collected; at most two are on screen. | **Gluttony**: every two apples make you one stage fatter, slightly reducing movement speed and moderately increasing hitboxes. A hit makes you throw up one stage, with no movement or score penalty. |
| OBBY | **Lust**: a random player starts Lovestruck and tags the other to swap roles. The tagged player is blown to the edge with two seconds of immobility. No tag for 15 seconds auto-swaps Lovestruck. A tag in the final ten seconds resets the timer to 18 seconds. Whoever was Satisfied the most wins; a tie goes to whoever finished Satisfied. | **Envy**: Enraged (double stamina regen) while the opponent is Satisfied; Spiteful (half weapon cooldown) while the opponent is Lovestruck. |
| ROYALE | **Wrath**: survive bullet-hell debuffs (Oil slows, Glue blocks jumping, Shocked blocks swings) on a stage whose edge crumbles in rings. Falling off costs a point. Highest score wins. | **Pride**: a player leading by two or more cannot sprint. |

</details>

<details>
<summary>Replayability (later milestones)</summary>

- **Unlocks:** every player starts with all Styles and Weapons unlocked.
- **Currencies:** Robux, and Sins, earned from every match plus quests.
- **Cosmetics:** character, weapon and stage reskins.
- **Quests:** dailies and weeklies, streaks, and challenges that reward every time they are achieved.
- **Repentance** (still being worked out): virtue buffs, Chastity and Patience (Lust and Envy), Temperance and Charity (Greed and Gluttony), Kindness and Humility (Wrath and Pride), and Diligence (an alternate win condition for Sloth).
- **Modes:** Hubris mode. Access can be bought with Sins only for a limited time; after unlocking it once, a player may buy a Robux subscription pass to keep it. Proposed flow: after six rounds, regardless of score, the clock hits midnight and Sloth is calculated; the current winner gets Hubris (debuff undecided); the clock continues to 1 AM, 2 AM and 3 AM for three harder rounds (Mega Pride, Ultra Gluttony, Super Envy); winning with Hubris earns a large Challenge prize.
- **Guardrails:** never sell Styles, Weapons, boosts, queue or ranked access, loss shields or luck. No paid random items: if Sin Tokens are ever sold, any token roll becomes regulated. Robux cosmetics, private servers or a cosmetic pass come later and only with Jon's explicit OK. The proposed Robux subscription pass for Hubris mode may clash with "never sell ... queue or ranked access" and needs Jon's decision.

</details>
