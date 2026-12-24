# SlothPVP

SlothPVP is a **1v1 knockback game for Roblox**. Six Sin games on three circular stages: race for apples, chase or flee in a game of tag, and dodge a bullet hell on a crumbling stage. Each match lasts six one-minute rounds, from dusk to midnight, and fits within ten minutes. It is a 1v1 game; a future 3v3 could be added later.

![Round one at 6 PM: Lust on OBBY. The Satisfied player, holding the Stop Sign, keeps away from the Lovestruck practice bot behind the oxblood-brick walls.](docs/m4b/readme-hero-obby.jpg)

**Milestone 2 is playable in Studio.** All six games, three stages, loser-picks, Demon Time variants, grandfather-clock cutscenes, the Sloth result screen, forfeit and AFK handling. A full solo match against the practice bot took 417 seconds. The duel still needs a two-client playtest.

[Play in Studio](#play-in-studio) · [Controls](#controls) · [Loadouts](#loadouts) · [Verification](#verification) · [Art direction](#art-direction-m4a) · [Roadmap](#roadmap)

## How to play

1. Open **Loadout** in Dusk Plaza. Pick one movement style and one weapon for your own avatar. You start with Caveman and Stop Sign.
2. Stand on the **gold pad** for practice or have both players stand on the **pale pad** for a duel. Hold the pad for 1.5 seconds. Only one match runs at a time.
3. Round one is a random game. A short grandfather-clock cutscene and title card open every round; the 60-second timer starts after it.
4. The loser of each round picks the next game. Games can be played more than once; a player just can’t pick the same game as their own last pick, so after Player A picks Greed, Player B can pick Greed next. A drawn round or a bot loser gets a server pick. Rounds four to six are **Demon Time** and play each picked game’s Demon variant.
5. The player with more round wins takes the match. A match drawn after six rounds goes to **Sloth**: least distance, fewest swings and fewest rolls, best two of three. Only Sloth brings the midnight cutscene.
6. Lose three rounds in a row and **Forfeit** unlocks between rounds; winning a round locks it again. Two rounds in a row without any movement input ends the match: no result in rounds one and two, an AFK loss after that.

| Stage | Game | Demon Time variant |
| --- | --- | --- |
| **ARENA**: the centre trap door warns for 2 s, opens for 3 s, every 12 s | **Greed**: most apples wins. Apples arm 1 s after dropping; at most two on stage. | **Gluttony**: every two apples adds a fat stage: slightly slower, bigger hitbox and body. A hit makes you throw up one stage. |
| **OBBY**: a jungle gym of walls, pillars and ramps | **Lust**: Lovestruck tags Satisfied by contact to swap roles; the tagged player is blown to the edge and frozen 2 s. No tag for 15 s swaps roles. A tag in the final 10 s resets the clock to 18 s. Most time Satisfied wins. | **Envy**: opponent Satisfied makes you **Enraged** (double stamina regen); opponent Lovestruck makes you **Spiteful** (half swing cooldown). |
| **ROYALE**: the outer rings crumble, radius 60 to 24, each flashing first | **Wrath**: bolts apply **Oil** (slow), **Glue** (no jump) or **Shocked** (no swing). +1 per second survived, −1 per ring-out. | **Pride**: leading by 2+ points means you cannot sprint (70% speed). |

| Dusk Plaza | The centre trap |
| --- | --- |
| ![Dusk Plaza: the pale duel pad on the left, the gold practice pad on the right, and the IGNORANCE and HUBRIS portals behind](docs/m4b/readme-lobby.jpg) | ![The dinner-plate trap door flashes as CENTRE OPENING appears, in the ARENA banquet hall at 7 PM](docs/m4b/readme-trap.jpg) |

*Screenshots from a Studio playtest of the current build, at 1080p and high graphics quality.*

The sky, clock, title cards and stage accents progress from yellow (DUSK) through orange, deep orange, red (DEMON TIME), deep red and crimson. Only a Sloth result brings MIDNIGHT, with black text and a crimson aura. The HUD shows status chips for roles, auras, debuffs with seconds left, fat stage and Pride’s no-sprint handicap, for you and your opponent.

Falling off any stage, through the trap or onto a crumbled ROYALE ring sends you to the opposite edge of what remains. **Both timers start on respawn.** You’re frozen for one second and protected from hits for two seconds. That gives you one second to move while protected. A pulsing shield marks protected fighters, and the HUD shows the countdown. Weapons deal knockback only.

## Controls

| Action | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move and auto-sprint | WASD | Left stick | Virtual stick |
| Roll | Q | B | Roll |
| Attack | Left click | X | Attack |
| Pick the next game, Forfeit | Click | D-pad to select, A to confirm | Tap |

The server removes the Character Controller Library abilities SlothPVP doesn’t use (`Movement.unusedAbilities`: Sprint, Crouch and the grab-and-hold set). Their default bindings collided with Roll and Attack, and their hints covered the stamina bar; only Jump remains. The removal call is exported but undocumented, so also untick those abilities in **Avatar Settings → Movement** as the documented backstop.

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
| Robot | 24 | 10 | 17 | Short dash on its boot thrusters, like Astroboy |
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
3. In **Plugins → Rojo**, connect to **localhost:34873** while Studio is in Edit mode. During a playtest the Rojo panel belongs to the test client, and connecting fails with `Http requests can only be executed by game server`; stop the playtest first. Check that the sync preview says SlothPVP. Keep **Enable Sync Fallback** on in the Rojo plugin's settings (the default): the mesh models in `assets/models/HeroMeshes` and `assets/models/WeaponMeshes` sync into **ServerStorage** through it, because the plugin can't set a MeshPart's mesh directly. With it off, the meshes arrive without geometry; build a place file instead. If a weapon renders as a grey box after a live sync, reconnect Rojo.
4. Press **Play**. The server builds Dusk Plaza at runtime. Each match builds the stages it needs, keeps only the active one in Workspace and destroys them at match end.

Set **Lighting → LightingStyle** to **Realistic** by hand in Studio's Properties and save the place. Nothing else can set it: game scripts lack the permission, and Rojo 7.8's plugin can't set it either. Don't add it to `default.project.json`: the plugin then tries to replace the whole Lighting service, fails, and skips the rest of the Lighting sync.

Set **StarterPlayer → AvatarJointUpgrade** to **Enabled** by hand as well. Rojo's plugin skips it, though `rojo build` writes it. See the [Avatar Joint Upgrade notes](docs/m4b/import-guide.md#avatar-joint-upgrade-aju).

For a standalone local build, run `rojo build default.project.json -o SlothPVP.rbxl` and open the resulting file in Studio. Standalone builds can lack the experience’s Avatar Settings. Use the synced experience to evaluate Classic Movement.

## Verification

```powershell
rojo build default.project.json -o build-check.rbxl
selene src
stylua --check src
rojo build tests.project.json -o M2-Tests.rbxl
git diff --check
lune run tools/run_checks
```

The last line is optional and needs [Lune](https://lune-org.github.io/docs). It runs the presentation checks without Studio, and drives the props, effects and pose code through simulated play.

Open **M2-Tests.rbxl** in Studio, press **Play** and look for `M2 match rule checks passed`, `M1 simulation checks passed: 6 styles, 6 weapons` and `Presentation checks passed` in Output. The test project runs separately from the game.

| Check | Result |
| --- | --- |
| Rojo, Selene, StyLua and Git | Game and test builds passed. No lint, formatting or whitespace issues. |
| Match rules | Passed: pairings, Demon Time, random round one, loser-picks (games repeat; no player repeats their own last pick), forfeit lock and unlock, AFK outcomes, Sloth, clock and title cards, Lust timers, fat stages, Wrath and Pride scoring, ROYALE cadence. |
| Simulation checks | Passed for all six styles and six weapons, plus the M2 modifiers: fat speed and hitbox, Oil, Pride cap, Enraged regen, Spiteful cooldown, Shocked and Glue. |
| Presentation (headless) | Passed: pose timing and maths, effect limits, mesh tables, Style and weapon equipping, stages, Greed and Wrath props, client effects for all 36 loadouts. Not yet seen in Studio; see the [checklist](docs/m4b/import-guide.md#check-in-studio). |
| Solo practice | Six rounds covered all six games and all three stages, with one pick screen and Demon Time; 417.4 s from start to result. Stages, bot, apples, bolts and effects were removed afterwards. |
| Devices | Pick and result screens checked on a simulated iPhone 17 Pro in landscape (buttons 44 px) and Xbox (gamepad selection). |
| Two-client duel, physical touch, live forfeit and AFK, High-Fidelity | Still to test |

**Studio audio warning resolved.** The [earlier playtest notes](docs/m1-netcode-decision.md) mention an asset-type mismatch for `203785492`. This is the Rojo Studio plugin’s notification sound. Neither SlothPVP place contains that ID. [Rojo 7.8.0](https://github.com/rojo-rbx/rojo/releases/tag/v7.8.0) fixes sound preloading. After updating the Studio plugin and restarting Studio, the simulation suite and solo ring-out playtest ran without the warning. Updating the command-line tool alone leaves the old plugin installed.

## Project guide

| Path | Responsibility |
| --- | --- |
| [default.project.json](default.project.json) | Maps Luau and mesh models into Studio and defines input bindings, remotes, server authority settings, and the static Lighting setup and post-processing effects |
| [src/SlothModules.luau](src/SlothModules.luau) | Resolves the shared ModuleScript even when an unrelated folder has the same name |
| [src/shared](src/shared) | Shared simulation and frozen configuration, including the [playtest palette](src/shared/Config/Theme.luau) |
| [src/shared/MatchRules.luau](src/shared/MatchRules.luau) | Pure match rules: picks, Demon Time, forfeit, AFK, Sloth, clock and mode scoring |
| [src/shared/Config/WeaponMeshes.luau](src/shared/Config/WeaponMeshes.luau) | How each weapon mesh is held: grip point, turn, where both fists go on the Hose, and the Cymbals' two halves |
| [src/shared/Config/Grade.luau](src/shared/Config/Grade.luau) | Per-hour lighting grade: outdoor fill, sun tint, exposure, contrast, bloom and sun rays |
| [src/shared/Config/Poses.luau](src/shared/Config/Poses.luau) | Procedural animation: weapon key poses, Style stances, body motion. `workspace:SetAttribute("PoseLayer", false)` turns it off live |
| [src/shared/Config/Vfx.luau](src/shared/Config/Vfx.luau) | Every particle look, trail and arc, using Theme colours and textures that ship with the engine |
| [src/client/Vfx](src/client/Vfx) | Weapon, Style, and mode and stage effects |
| [assets/source](assets/source) | Blender exports (FBX) and PBR maps, built by `tools/build_*.py`. [Import guide](docs/m4b/import-guide.md) |
| [assets/models](assets/models) | Hero and weapon mesh models (`.rbxm`) that Rojo syncs into ServerStorage |
| [src/server](src/server) | Match loop, stage registry and the three stage builders, picks and forfeit, fighters, equipment, hit detection, bot |
| [src/server/Modes](src/server/Modes) | The six Sin games behind one [interface](src/server/Modes/ModeInterface.luau) |
| [src/client](src/client) | Movement prediction, combat effects, loadout, pick and result screens, HUD, cutscenes and lighting |
| [src/tests](src/tests) | Match rule and simulation checks mapped only by [tests.project.json](tests.project.json) |
| [ROADMAP.md](ROADMAP.md) | Milestone status and decisions, including the Hubris pass and Jon’s monetization stance |
| [monetization-research-2026-12-17.md](monetization-research-2026-12-17.md) | Roblox monetization research for M6. Notes only; nothing is implemented. |
| [CLAUDE.md](CLAUDE.md) | Rules learned by the coding agent (keep Rojo at 7.8.0) |
| [assets/icons](assets/icons) | Game mode icons, 1024 px transparent PNGs, rendered by [tools/build_icons.py](tools/build_icons.py). The HUD shows the uploaded copies listed in `icons` in [Modes.luau](src/shared/Config/Modes.luau) |
| [tools/sky.py](tools/sky.py) | Draws the per-hour skybox faces in [assets/sky](assets/sky) from the sky gradient in Theme |
| [docs/m4a](docs/m4a) | In-game screenshots of the M4A art pass |
| [docs/m4b](docs/m4b) | In-game screenshots of the M4B weapon holds and the lighting pass |
| `docs/art-direction/asset-list-m4a.md` | M4B asset list: lobby, ARENA, and OBBY, checked against current Roblox specs |

The [server-authoritative simulation](https://create.roblox.com/docs/projects/server-authority) runs at 60 Hz. The [Input Action System](https://create.roblox.com/docs/input/input-action-system) supplies roll and attack input. The [Character Controller Library](https://create.roblox.com/docs/characters/character-controller-library) drives normal running. Rolls and knockback temporarily control horizontal velocity.

The server checks distance, facing and respawn protection before confirming hits with box or radius queries. It validates `LoadoutSelect` in the lobby and `PickGame` and `Forfeit` between rounds (rate limit, arguments, known ids, then legality; rejections are counted). It sends reliable `RoundState` updates and uses `SyncStats` for loss-tolerant HUD snapshots. `VoteMode` is reserved for a later milestone.

Mode effects (fat stage, auras, roles, debuffs) are attributes on the character Model, not the root part: under Server Authority an instance’s attributes are capped at 1024 bytes, and the root already carries the simulation state and the Character Controller Library’s own attributes.

Edit strict Luau on disk under `src/`. Weld props to the player’s avatar, keep match state on the server and clean up round-specific resources. See [AGENTS.md](AGENTS.md) for the project rules.

## Art direction (M4A)

Francis’s tone: a serious, sinister world against cute, innocent fighters and weapons, “literal hell with nothing but a stapler.” Colors, materials and fonts live in [Theme.luau](src/shared/Config/Theme.luau), the per-hour lighting grade in [Grade.luau](src/shared/Config/Grade.luau), and weapon holds in [WeaponMeshes.luau](src/shared/Config/WeaponMeshes.luau), so art can be swapped without touching gameplay.

| Area | In game now | Status |
| --- | --- | --- |
| Lobby (Dusk Plaza) | Exactly two portals: IGNORANCE (the default queue for the default mode, straight ahead of the arrival point) and HUBRIS (the harder gated mode: raised, grander, barred). Both are visual only, with hero mesh frames. Stone pillars topped with gold candle meshes, and a blood moon | Locked direction |
| ARENA | Elegant banquet hall with no clock elements: dark wood deck, marble columns with candelabras, crimson drapes, a sunken hall with banquet tables, chandeliers. The trap door is an ornate dinner plate with the same 36-stud radius, collision and timing | Locked direction |
| OBBY | One solid floor across the whole stage, oxblood-brick jungle gym with gold caps, stone plinths and ember seams (trim is decor only; gameplay blocks keep their size), lava only around the outside | Locked direction |
| Weapons | Six textured meshes, held in the Roblox tool pose with IK on the arms: Feather Duster v3 (6 studs, the long-reach pair with the Stop Sign), Scissors, Stop Sign, a stainless Box Fan, Cymbals, one in each hand, and the Hose, held by the sides of its barrel with both hands, with a stainless nozzle, a black spray front and a blue water tank. Plain, everyday colours; creative colour is saved for skins | Box Fan and Hose nozzle stainless are drafts; the rest are locked |
| Lighting | Realistic lighting with metal reflections, bloom on candles, flames, lava and vortexes, and a colour grade per hour that deepens into Demon Time. Fighters stay readable at every hour | See below |
| Typography | Gothic display (Grenze Gotisch) for title cards; serif (Merriweather) everywhere else. Set as `FontFace` in Theme | Locked. Phone legibility of the serif is still to check |
| Color ramp | 6 PM → 12 AM title-card colors split from per-hour sky gradients. Bright crimson is kept for the Midnight aura; mint is kept for protective states | Proposed, not locked |
| Sky | One gradient skybox per hour, swapped by the client each round | See below |
| Style hats, back items and boots | Six sets modelled with PBR maps ([worn preview](docs/m4b/models/style-fit.jpg)); simple parts until they are imported | Draft, waiting for import |
| Greed apple and Wrath bolts | Modelled: crimson apple that turns gold when it can be picked up; oil drop, glue bottle and lightning bolt. Simple parts until imported | Draft, waiting for import |
| VFX and animation | Weapon arcs at true reach, hit flashes, Style trails, debuff auras, trap door and lava effects, and procedural poses for swings and movement | Draft, needs a Studio pass |
| Grandfather clock | A horned longcase clock with a blood-moon eye ([preview](docs/m4b/models/clock.jpg)), shown in front of the camera at the start of each round. A flat clock is drawn until it is imported | Draft, waiting for import |
| ROYALE | Unchanged | Open |

Set dressing never affects play: decorative parts have collision, queries and touches turned off, and reskinned collidable parts keep their original physical properties.

### Sky

Roblox’s default blue skybox mixed with the warm ramp reads olive green, so each hour has its own skybox. [tools/sky.py](tools/sky.py) draws the faces from the `skyGradient` values in Theme (one side face, one top face per hour, one shared bottom face), and `Theme.skybox` stores the uploaded image ids. Atmosphere haze stays low because the skybox carries the gradient.

**The sky does not follow Theme edits by itself.** The game stores only the uploaded images’ asset ids, so changing a `skyGradient` color leaves the sky at the old color while the rest of the lighting changes. After any sky color change:

1. Run `python -I tools/sky.py` to redraw the 15 faces in `assets/sky/`.
2. Upload the 15 new images to Roblox.
3. Paste the new ids into `skybox` in Theme.luau.

The ramp is still proposed, so expect to repeat this.

### Lighting

`default.project.json` holds the static setup: environment specular 1 (metals reflect the sky), environment diffuse 0.6, `PrioritizeLightingQuality`, shadow softness 0.25, the Default tonemapper, and the Bloom, Grade (ColorCorrection) and SunRays effects. `LightingStyle` is Realistic, set by hand in the place (see [Play in Studio](#play-in-studio)). Each round, [Presentation.luau](src/client/Presentation.luau) tweens the hour's values from [Grade.luau](src/shared/Config/Grade.luau) along with the clock, sky and atmosphere. The colours come from `Theme.sky`, so the ramp stays in one place.

Keep the outdoor fill close to neutral grey when tuning the grade. A dark red fill at night turns fighters near-black. Judge changes from phone-size captures at both low and high quality: low quality turns bloom off.

| 9 PM, before | 9 PM, after |
| --- | --- |
| ![Lobby at 9 PM before the lighting pass](docs/m4b/lighting-lobby-9pm-before.jpg) | ![Lobby at 9 PM after the lighting pass](docs/m4b/lighting-lobby-9pm-after.jpg) |

| | |
| --- | --- |
| ![Dusk Plaza at 6 PM with the IGNORANCE and HUBRIS portals](docs/m4a/lobby-6pm.jpg) | ![ARENA banquet hall at 6 PM](docs/m4a/arena-6pm.jpg) |
| ![ARENA at 9 PM, Demon Time](docs/m4a/arena-9pm-demon-time.jpg) | ![OBBY at 6 PM: solid floor, lava around the outside](docs/m4a/obby-6pm.jpg) |

### Art pipeline (M4B)

Forge owns M4B, the art pipeline that follows the M4A pass. About 90% of the world stays Roblox parts and shared materials. Custom meshes are for a few hero pieces, cleaned in Blender 5.3 and exported as FBX or glTF, with later updates through Reimport. Default free sources are ambientCG, Poly Haven, and Studio's built-in generators.

The first checked list is `docs/art-direction/asset-list-m4a.md`, covering the lobby, ARENA, and OBBY. The hero meshes are in the game: the IGNORANCE and HUBRIS portal frames, the dinner-plate trap door, the ARENA chandeliers and the candles. The stage builders clone them from **ServerStorage.HeroMeshes**. The weapons come from **ServerStorage.WeaponMeshes**, and `Equipment` clones and welds them.

**Updating a mesh.** Rojo only copies the `.rbxm` files in `assets/models/` into Studio; it never writes Studio changes back. After a Reimport or any mesh or material edit in Studio, export the updated model back over its file in `assets/models/HeroMeshes` or `assets/models/WeaponMeshes` and commit it. Otherwise the next sync puts the old mesh back.

ROYALE is still open. The Style meshes, mode props, round clock, VFX and poses are drafts until Jon has imported and seen them in Studio.

## Roadmap

Francis designed the game. The [M1 brief](docs/m1-prompt.md) records the original playtest defaults. Phase 1 implements the Dec 17 M1 changes documented in PR #4. **Milestone 3 is next.**

| Milestone | Status and planned work |
| --- | --- |
| M1 | **Done.** One arena, Greed, six rounds, practice bot, six Styles and six Weapons, movement A/B toggle. |
| M2 | **Done.** OBBY and ROYALE stages, Lust, Wrath and the Demon Time variants (Gluttony, Envy, Pride), loser-picks, the Sloth results screen, round-start grandfather-clock cutscenes and title cards, and match quality (forfeit and AFK). 1v1 only. |
| M3 | **Next.** Matchmaking for 1v1, including the AFK queue lock-out. 2v2 is dropped. A possible later 3v3 would be nine rounds of staggered 1v1s, where each player plays each opposing player; after each round the losing team votes for the next game, and a 1/1/1 vote is redone. |
| M4A | **In progress.** Art lock and visual pass. The locked lobby portals, ARENA banquet hall, OBBY floor and lava, typography, and per-hour sky are in game. Still open: ROYALE, VFX, clock art, rendering style, and Style hats and shoes. See [Art direction](#art-direction-m4a). |
| M4B | **In progress.** Forge's art pipeline: turn the locked M4A direction into production-ready assets and a checked asset list, then hand finished assets to Brickbot to put in the game. The first asset list is drafted at `docs/art-direction/asset-list-m4a.md`. The first hero mesh, the IGNORANCE portal frame, is being modeled in Blender 5.3 and is not imported into Studio yet. |
| M4 | Replayability, cosmetics and Quickplay/Ranked: persistent player data, the Sins currency, quests, cosmetics, Repentance, and a ranked queue alongside Quickplay. Every player starts with all Styles and Weapons unlocked. |
| M5 | Competitive integrity and seasons. |
| M6 | Live operations, Hubris mode and other extra modes, and optional Robux cosmetics or passes only with Jon's explicit approval. Jon decided the Hubris Robux subscription pass does not clash with “never sell queue or ranked access”; the Hubris debuff, pass price and Sins access duration are still open. See [ROADMAP.md](ROADMAP.md) and the [monetization research](monetization-research-2026-12-17.md). |

### M1 rules to update

Francis answered both stage questions on Dec 17.

| Rule | Francis’s decision | Status |
| --- | --- | --- |
| ARENA trap door | The door spans 60% of the stage diameter. Its radius is 36 studs on a radius-60 stage, leaving a 24-stud-wide outer ring. | Answered and implemented in M1. |
| ROYALE ring-out respawn | Respawn at the edge of the remaining rings. The outer 60% of the diameter crumbles gradually, reducing the playable radius from 60 to 24 studs by round end. | Implemented in M2. Respawns skip a ring that is about to crumble. |

### M2 provisional defaults

These are named values in [Tuning](src/shared/Config/Tuning.luau), most marked `TODO(Francis)`, waiting for playtests or Francis’s answer.

| Question | Default |
| --- | --- |
| Cymbals wave angle | 90° full cone |
| Pride “cannot sprint” | Leader capped at 70% speed; rolling still allowed |
| Wrath positive score | +1 per second survived; the 1 s respawn freeze still counts, so a fall costs exactly 1 point |
| ROYALE crumble cadence | 6 rings; the first crumbles at 12 s, then one every 9 s, each after a 2 s flash |
| Cutscene | 1.5 s, outside the 60 s timer; rounds 2, 3, 5 and 6 show “ROUND n” |
| Forfeit timing | Offered between rounds only |
| AFK | No move, roll or jump input for the whole round |
| Gluttony fat stages | Speed ×0.95 / 0.90 / 0.85, hitbox ×1.25 / 1.5 / 1.75 |
| Wrath debuffs | Oil 3 s at 60% speed, Glue 3 s, Shocked 2.5 s; one bolt every 0.7 s |
| Picks and results | 8 s pick timer, 10 s result screen |

Lust’s final-stretch reset can repeat, so a Lust round has no fixed maximum length.

### Design doc rules (Dec 17)

The following sections describe Francis’s design, including features planned for M2 and later. The playable M2 rules are under [How to play](#how-to-play).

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
