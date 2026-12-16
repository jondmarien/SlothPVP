# SlothPVP

SlothPVP is a **1v1 knockback game for Roblox**. Race for apples, knock your opponent off the arena and watch for the floor to open under you. Each match lasts six one-minute rounds, from dusk to midnight.

![Demon Time begins at 9 PM in round four. A Caveman with a Stop Sign chases the practice bot toward an apple.](docs/m1-playtest.png)

**Milestone 1 is playable in Studio.** A full solo match against the practice bot passed. The two-player duel still needs a two-client playtest.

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

All six rounds use **Greed** on **ARENA**. Demon Time begins in round four at 9 PM and changes the lighting and sound. The scoring rules stay the same. Falling through the trap or off the rim sends you to the opposite edge, where you’re immobilized for two seconds. Weapons deal knockback only.

## Controls

| Action | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move and auto-sprint | WASD | Left stick | Virtual stick |
| Roll | Q | B | Roll |
| Attack | Left click | X | Attack |

Moving drains stamina. At zero stamina, you move at **70% speed**. Standing still refills the bar in **2.5 seconds**. You can roll even at zero stamina. Every roll empties the bar and has a 0.6-second cooldown. You can still get hit during a roll. Attacks cost no stamina.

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
| Caveman | 20 | 10 | 12 | Short forward roll |

| Weapon | Reach (studs) | Arc | Weight | Power | Effect |
| --- | ---: | ---: | --- | --- | --- |
| Stop Sign | 12 | 40° | High | Medium | Narrow swing with full reach at the tip |
| Feather Duster | 12 | 40° | Medium | Low | Clears horizontal momentum before a small push |
| Scissors | 8 | 24° | Low | Low | Passable length but a thin slice: the narrowest arc in the game, with low knockback |
| Cymbals | 5 | 180° | Low | Medium | A soundwave lingers for 0.5 seconds. Each swing hits once per opponent. |
| Box Fan | 5 | 130° | Medium | High | Wide, short-range gust |
| Hose | 8 | 80° | High | High | One-second windup and a 2.5-second reload |

See [Tuning](src/shared/Config/Tuning.luau), [Styles](src/shared/Config/Styles.luau) and [Weapons](src/shared/Config/Weapons.luau) for the values used in play.

## Play in Studio

The project uses [Rojo](https://rojo.space/docs/v7/) and [Rokit](https://github.com/rojo-rbx/rokit). On Jon’s Windows setup, keep `ROKIT_ROOT` set to `E:\DevTools\rokit`. The pinned tool versions live in [rokit.toml](rokit.toml).

```powershell
git clone --branch milestone-1 https://github.com/jondmarien/SlothPVP.git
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

Jon’s friend designed the game. The [M1 brief](docs/m1-prompt.md) fills in playtest defaults. The following mechanics are planned for later milestones.

| Milestone | Planned work |
| --- | --- |
| M2 | OBBY and ROYALE, additional modes, Demon Time variants, mode selection and the Sloth tiebreaker |
| M3 | 2v2 and 3v3 pads, team loadouts and matchmaking |
| M4 | Progression, cosmetics and Quickplay/Ranked. Sin Tokens are a proposal outside the original design. |
| M5 | Competitive integrity and seasons |
| M6 | Live operations and optional Robux cosmetics with Jon’s approval |

<details>
<summary>Planned modes and match rules</summary>

The design calls for a random first mode. After each round the loser picks the next mode, without repeating their own most recent pick.

| Stage | Mode | Demon Time variant |
| --- | --- | --- |
| ARENA | **Greed** uses the current apple race. | **Gluttony** increases the player’s size every two apples. A hit knocks out one stage of growth without costing points. |
| OBBY | **Lust** is tag through an obstacle course. A tag swaps roles and freezes the tagged player at the edge for two seconds. If nobody is tagged for 15 seconds, Lovestruck auto-swaps; a tag inside the final ten seconds resets that timer to 15 seconds. Whoever was Satisfied the most wins, with ties going to the player who finished Satisfied. | **Envy** grants double stamina regen while the opponent is Satisfied and halves weapon cooldowns while the opponent is Lovestruck. |
| ROYALE | **Wrath** adds a shrinking rim and projectiles. Oil slows movement, Glue blocks jumping and Shocked blocks swings. Falling costs a point. | **Pride** disables jumping for the leader. |

The planned **Sloth** tiebreaker rewards the player who travelled less, swung fewer times or rolled less often across the match. Winning two of those three comparisons breaks the tie, and midnight on the clock is reserved for a match that reaches it.

</details>
