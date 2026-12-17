# SlothPVP

SlothPVP is a **1v1 knockback game for Roblox**. Race for apples, knock your opponent off the arena and watch for the floor to open under you. Each match lasts six one-minute rounds, from dusk to midnight, and should easily fit within ten minutes. It is a 1v1 game; a future 3v3 could be added later.

![Demon Time begins at 9 PM in round four. A Caveman with a Stop Sign chases the practice bot toward an apple.](docs/m1-playtest.png)

**Milestone 1 is playable in Studio.** Phase 1 brings movement, respawns, Cymbals, the clock palette and the ARENA trap door in line with Francis’s [Dec 17 decisions](#m1-rules-to-update). A full solo match against the practice bot passed. The duel still needs a two-client playtest.

[Play in Studio](#play-in-studio) · [Controls](#controls) · [Loadouts](#loadouts) · [Verification](#verification) · [Roadmap](#roadmap)

## How to play

1. Open **Loadout** in Dusk Plaza. Pick one movement style and one weapon for your own avatar. You start with Caveman and Stop Sign.
2. Stand on the **gold pad** for practice or have both players stand on the **mint pad** for a duel. Hold the pad for 1.5 seconds. Only one match runs at a time.
3. Collect glowing apples. An apple becomes collectible one second after it drops. Up to two can be on the arena at once.
4. Watch for **Centre opening**. The door flashes and sounds a warning for two seconds, then opens for three seconds. Move onto the 24-stud-wide outer ring to stay on the stage. The cycle repeats every 12 seconds.
5. Win rounds by collecting more apples than your opponent. The player with more round wins wins the match. A match drawn after six rounds goes to Sloth, which is the only time the clock reaches midnight.

| Dusk Plaza | The centre trap |
| --- | --- |
| ![Mint duel pad on the left and gold practice pad on the right in Dusk Plaza](docs/m1-lobby.jpg) | ![The centre trap flashes red as the warning appears above the arena](docs/m1-trap.jpg) |

*These two screenshots show earlier local playtests. The palette and props are placeholders while the art direction is undecided.*

All six rounds use **Greed** on **ARENA**. Demon Time begins in round four at 9 PM and changes the lighting and sound. The scoring rules stay the same. The sky, clock and arena accents progress from yellow through orange, deep orange, red, deep red and crimson. Only a Sloth result brings midnight, with a black sky and a crimson glow.

Falling through the trap or off the rim sends you to the opposite edge. **Both timers start on respawn.** You’re frozen for one second and protected from hits for two seconds. That gives you one second to move while protected. A pulsing shield marks protected fighters, and the HUD shows the countdown. Weapons deal knockback only.

## Controls

| Action | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move and auto-sprint | WASD | Left stick | Virtual stick |
| Roll | Q | B | Roll |
| Attack | Left click | X | Attack |

Moving automatically sprints and drains stamina. Shift has no sprint function. At zero stamina, you move at **70% speed**. Stand still for **0.5 seconds** to start refilling. Every style then refills an empty bar in **1.0 second**. Moving or rolling restarts the delay.

You can roll even at zero stamina. Every roll empties the bar, bypasses turn limits and has a 0.6-second cooldown. A hit stops the roll. Attacks cost no stamina.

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
| Caveman | 20 | 10 | 12 | Short roll. Skips on all fours, chimp style. |

| Weapon | Reach (studs) | Arc | Weight | Power | Effect |
| --- | ---: | ---: | --- | --- | --- |
| Stop Sign | 12 | 40° | High | Medium | Narrow swing with full reach at the tip |
| Feather Duster | 12 | 40° | Medium | Low | Clears horizontal momentum before a small push |
| Scissors | 8 | 24° | Low | Low | Passable length but a thin slice: the narrowest arc in the game, with low knockback |
| Cymbals | 5 | 180° clap | Low | Medium | A 90° soundwave expands to full reach over 0.5 seconds. The clap and wave share one hit per opponent. |
| Box Fan | 5 | 130° | Medium | High | Wide, short-range gust |
| Hose | 8 | 80° | High | High | One-second windup and a 2.5-second reload |

The wave keeps the position and direction of the original clap. The server checks the cone every simulation step so a fast roll through it can still be hit. `TODO(Francis)` marks the provisional 90° full angle in `Weapon.cymbalsConeDegrees`. See [Tuning](src/shared/Config/Tuning.luau), [Styles](src/shared/Config/Styles.luau) and [Weapons](src/shared/Config/Weapons.luau) for the values used in play.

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
git diff --check
```

Open **M1-Tests.rbxl** in Studio, press **Play** and look for `M1 simulation checks passed: 6 styles, 6 weapons` in Output. The test project runs separately from the game.

| Check | Result |
| --- | --- |
| Rojo, Selene, StyLua and Git | Game and test builds passed. No lint, formatting or whitespace issues. |
| Simulation checks | Passed in Studio for all six styles and six weapons, including stutter steps, interrupted rolls, protected respawns, cone boundaries, wave expiry and Sloth. |
| Movement A/B logic | Both settings passed. The snap-speed test now looks up Caveman’s speed through its Medium tier. |
| Solo practice | Completed six rounds and returned to the lobby with the bot and apples removed |
| Solo timing | After a roll, stamina measured 0 at 0.5 s, 50 at 1.0 s and 100 at 1.5 s of standing still. Movement returned 1 s after a ring-out and the shield cleared at 2 s. |
| Two-client duel, touch and controller layouts, High-Fidelity | Still to test |

**Studio audio warning resolved.** The [earlier playtest notes](docs/m1-netcode-decision.md) mention an asset-type mismatch for `203785492`. This is the Rojo Studio plugin’s notification sound. Neither SlothPVP place contains that ID. [Rojo 7.8.0](https://github.com/rojo-rbx/rojo/releases/tag/v7.8.0) fixes sound preloading. After updating the Studio plugin and restarting Studio, the simulation suite and solo ring-out playtest ran without the warning. Updating the command-line tool alone leaves the old plugin installed.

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

The server checks distance, facing and respawn protection before confirming hits with box or radius queries. It validates `LoadoutSelect` in the lobby, sends reliable `RoundState` updates and uses `SyncStats` for loss-tolerant HUD snapshots. `VoteMode` is reserved for a later milestone.

Edit strict Luau on disk under `src/`. Weld props to the player’s avatar, keep match state on the server and clean up round-specific resources. See [AGENTS.md](AGENTS.md) for the project rules.

## Roadmap

Francis designed the game. The [M1 brief](docs/m1-prompt.md) records the original playtest defaults. Phase 1 implements the Dec 17 M1 changes documented in PR #4. **Milestone 2 is next.**

| Milestone | Status and planned work |
| --- | --- |
| M1 | **Done.** One arena, Greed, six rounds, practice bot, six Styles and six Weapons, movement A/B toggle. |
| M2 | **Next.** OBBY and ROYALE stages, Lust, Wrath and the Demon Time variants (Gluttony, Envy, Pride), loser-picks, the Sloth results screen, round-start grandfather-clock cutscenes and title cards, and match quality (forfeit and AFK). 1v1 only. |
| M3 | Matchmaking for 1v1, including the AFK queue lock-out. 2v2 is dropped. A possible later 3v3 would be nine rounds of staggered 1v1s, where each player plays each opposing player; after each round the losing team votes for the next game, and a 1/1/1 vote is redone. |
| M4 | Replayability, cosmetics and Quickplay/Ranked: persistent player data, the Sins currency, quests, cosmetics, Repentance, and a ranked queue alongside Quickplay. Every player starts with all Styles and Weapons unlocked. |
| M5 | Competitive integrity and seasons. |
| M6 | Live operations, Hubris mode and other extra modes, and optional Robux cosmetics or passes only with Jon's explicit approval. |

### M1 rules to update

Francis answered both stage questions on Dec 17.

| Rule | Francis’s decision | Status |
| --- | --- | --- |
| ARENA trap door | The door spans 60% of the stage diameter. Its radius is 36 studs on a radius-60 stage, leaving a 24-stud-wide outer ring. | Answered and implemented in M1. |
| ROYALE ring-out respawn | Respawn at the edge of the remaining rings. The outer 60% of the diameter crumbles gradually, reducing the playable radius from 60 to 24 studs by round end. | Answered. Implementation is scheduled for Phase 2. |

### Phase 1 mode notes

Lust, Wrath and Pride gameplay remains scheduled for M2. [Lust’s stub](src/server/Modes/LustMode.luau) and tuning distinguish the 15-second automatic swap from `Lust.finalResetSeconds = 18`. A tag in the final 10 seconds resets the round clock to 18 seconds. Tag immobility stays at two seconds. [Wrath’s stub](src/server/Modes/WrathMode.luau) now describes ROYALE crumbling inward in rings and Pride disabling sprint when a player leads by two or more points.

### Design doc rules (Dec 17)

The following sections describe Francis’s design, including features planned for M2 and later. The playable M1 rules are under [How to play](#how-to-play).

**Match.** 1v1. Exactly six 60-second rounds; rounds 4-6 are Demon Time. The whole match should easily fit within ten minutes. The first round's game is random. The loser of each round picks the next game and cannot repeat their own most recent pick. A tie after six rounds goes to **Sloth**: least distance travelled, fewest weapon swings and fewest rolls over the match, best two out of three.

**Match quality.** Forfeit is a greyed-out button that becomes clickable after three consecutive lost rounds and greys out again after a win; forfeiting takes the loss without extra penalty. If a player gives no movement input for two consecutive rounds, the match ends: no result in rounds 1-2, otherwise the AFK player takes the loss and a queue lock-out (lock-out comes with matchmaking).

**Movement.** Sprint is automatic while moving with stamina, for balance, and Shift has no function. At zero stamina you move at 70% speed. Stamina drains while moving and refills after standing still for 0.5 s, taking 1.0 s. Rolling empties the bar, gives no invincibility frames, ignores turn-speed limits, and can be stopped by a well-placed hit. Attacks cost no stamina.

**Stages.** All are closed and circular. Ring-outs give 1 s of immobility and 2 s of invulnerability starting together. **ARENA** (Greed, Gluttony) has a centre trap door spanning 60% of the diameter. **OBBY** (Lust, Envy) adds a jungle gym. **ROYALE** (Wrath, Pride) shrinks in rings from a playable radius of 60 studs to 24. Respawns follow the edge of the remaining rings.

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
