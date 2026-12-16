# SlothPVP: Milestone 1 brief (for Codex)

You are building **Milestone 1** of **SlothPVP**, a movement-based knockback PvP arena game for Roblox, in strict Luau (`--!strict`).
Project: `E:\Roblox Games\SlothPVP\` (Rojo project, branch `milestone-1`). The scaffold (stub hierarchy + typed Config) is already committed.

## Standing note: art style

**Art style is intentionally undecided.**

- The friend's design doc does not define an art style. Its Aesthetic section only has the timeline "6 PM Dusk / 7 / 8 / 9 PM Demon time / 10 / 11 / 12 PM Midnight" and the open question "Should the movement abilities come in the form of shoes? Suits? Characters?"
- The dusk-to-midnight color ramp in the M1 brief (warm orange and pink dusk for rounds 1-3, crimson at 9 PM (round 4), then deep blue and black at midnight) is only a placeholder.
- Codex should use any readable default for playtests, knowing that the real art direction will be swapped in later once Jon and his friend decide. Keep visuals data-driven and easy to swap (for example, a palette or theme config module) where that fits naturally.
- Every future milestone prompt (M2 and later) must carry this standing note forward unchanged.

## 0. Ground rules (read first)

1. **Read `AGENTS.md` first** and follow it.
2. **Write all code in files under `src/`** on disk. Rojo syncs them into Studio. Do not write scripts inside Studio.
3. **Use Studio MCP only for** building/inspecting geometry, checking the Explorer hierarchy, running playtests, and reading the Output console.
4. **Use the `rbx-docs-search` skill** (Studio's built-in rbx- skills) to verify any API, service, or property before using it. If something is deprecated, use the replacement and say so in your summary. For debugging/playtest runs, prefer the `rbx-debug` skill.
5. **Never write anything to C:**. Temp output goes to `E:\DevTools\tmp`.
6. **Before big live-Studio changes, ask Jon to save a Studio version first.**
7. Do **not** publish the place, change monetization, create GitHub repos, push, or **`git commit`**. Leave your changes uncommitted for review.
8. Do not touch `E:\Roblox Games\RobloxVS\` or its Rojo server (port 34872). SlothPVP's Rojo port is **34873**.
9. **The friend's design doc is the source of truth** for gameplay (Styles, Weapons, stages, modes, the 6-round match, ring-outs). This brief only fills gaps the doc leaves open (see section 5); if anything here conflicts with the doc, follow the doc and flag the conflict in your summary.

## 1. Scope

### In scope
- **Movement for all 6 Styles**: Unicycle, Hedgehog, Astronaut, Wizard, Zombie, Caveman (custom acceleration/turn inertia, auto-sprint stamina, rolls).
- **Knockback combat for all 6 Weapons**: Stop Sign, Feather Duster, Scissors, Cymbals, Box Fan, Hose.
- **Practice bot** (1v1 vs. Bot) that moves, rolls, chases objectives, and swings.
- **One stage**: the **ARENA** (closed circular stage with a telegraphed centre trap door), running **GREED**.
- **Basic 6-round match skeleton**: round timer, ClockTime/Atmosphere tween from 6 PM Dusk through 9 PM Demon time to 11 PM (reaching 12 AM midnight only when Sloth decides the match), ring-out respawn at the opposite edge with 2 s immobility, Demon Time flag (rounds 4-6), scoring, round wins, match end.
- **Loadout UI** that equips 1 Style + 1 Weapon onto the player's **own** avatar (never replaces it).
- **Minimal Dusk Plaza lobby** with just the **1v1 Duel Pad** and the **1v1 vs. Bot Pad**.

### Out of scope (do not build)
- Lust, Wrath, and the Demon Time variants (Gluttony, Envy, Pride). Only the **Demon Time flag** and the visual/audio shift are in scope; Greed plays the same in rounds 4-6.
- Other stages (Obby, Royale).
- Loser-picks mode vote UI (every round is Greed in M1).
- Sloth tiebreaker screen (you may track the stats; no screen).
- 2v2 / 3v3 and extra pads.
- Sin Tokens (**our proposal, not in the design doc**), daily quests, cosmetics shop, monetization of any kind.

## 2. Existing scaffold

| Disk | Roblox | Notes |
| --- | --- | --- |
| `src/shared/init.luau` | `ReplicatedStorage.Shared` (ModuleScript) | re-exports Tuning, Styles, Weapons, Modes |
| `src/shared/Config/Tuning.luau` | | all numeric tuning (tier -> number maps) |
| `src/shared/Config/Styles.luau` | | 6 Styles with tiers + roll kind |
| `src/shared/Config/Weapons.luau` | | 6 Weapons with tiers + special fields |
| `src/shared/Config/Modes.luau` | | Greed/Lust/Wrath -> stage + demon variant |
| (project file) | `ReplicatedStorage.Remotes` | SwingRequest, RollRequest, KnockbackImpulse, RoundState, VoteMode, LoadoutSelect (RemoteEvent); SyncStats (UnreliableRemoteEvent) |
| `src/server/MatchManager.server.luau` | `ServerScriptService.Server.MatchManager` | bootstrap + match loop |
| `src/server/CombatService.luau`, `BotService.luau` | | |
| `src/server/Modes/` | | `ModeInterface.luau`, `GreedMode.luau`, `LustMode.luau`, `WrathMode.luau` |
| `src/client/*.client.luau` | `StarterPlayer.StarterPlayerScripts.Client` | MovementController, CombatClient, HUDController |

You may add modules (e.g. `src/server/ArenaBuilder.luau`, `src/server/LobbyBuilder.luau`, `src/server/RemoteGuard.luau`, `src/client/LoadoutUI.luau`) as long as the split stays clean.
You may add remotes to `default.project.json` if needed (document why). `SyncStats` is intentionally an **UnreliableRemoteEvent** (frequent, loss-tolerant HUD/stat snapshots); everything that must arrive (hits, round state, loadout) stays a reliable RemoteEvent.

## 3. Docs-verified technical decisions

Checked against the live create.roblox.com docs on 2026-12-15 and updated the same evening against the Sloth PvP research report. Re-verify with `rbx-docs-search` while implementing.

**Release status (important):**
- **Server Authority is fully released** (Jul 9, 2026): [Full Release post](https://devforum.roblox.com/t/full-release-ship-fair-and-competitive-games-with-server-authority/4727993); Roblox's best-practices list marks it "stable" ([best-practices.json](https://create.roblox.com/docs/best-practices.json)).
- **The Character Controller Library (CCL) is fully released** (Apr 8, 2026): [Full Release post](https://devforum.roblox.com/t/full-release-the-future-of-character-movement-character-controller-library/4565267); best-practices.json marks it "stable".
- **The Input Action System (IAS) is fully released** (Jun 11, 2026): [Full Release post](https://devforum.roblox.com/t/full-release-input-action-system-ias-newly-converted-player-scripts/4678416).
- Some guide pages still say "beta": the [CCL guide](https://create.roblox.com/docs/characters/character-controller-library) and [custom abilities page](https://create.roblox.com/docs/characters/character-controller-library/custom-abilities) still say "The CCL is currently in beta", and the Apr 8 CCL post still calls Server Authority a beta. Treat the Full Release posts and best-practices.json as current. The **CCL Custom Ability API is still Studio beta**.

### 3.0 M1 checkpoint (days 1-2): Server Authority vs client-owned fallback
Before building the rest of M1, run a 1-2 day spike on a throwaway branch and record the decision in `docs/m1-netcode-decision.md`.

- **Option A: Server Authority (preferred if the spike passes).**
  - `Workspace.AuthorityMode = Server`, which automatically enables NextGenerationReplication, `PlayerScriptsUseInputActionSystem`, Deferred signal behaviour, fixed simulation and StreamingEnabled. Jon sets this in Studio Properties; **ask Jon to save a Studio version first**.
  - Combat lives in a `ReplicatedStorage` ModuleScript required by both a server Script and a client LocalScript, bound with `RunService:BindToSimulation()`. The **server computes hitboxes (`GetPartBoundsInBox`) and applies knockback (`ApplyImpulse` / `AssemblyLinearVelocity`)** inside the simulation; the attacker's client predicts its own swing and rolls back on misprediction.
  - **Input comes from InputActions** (`InputAction:GetState()`, `Pressed`) read inside the simulation, instead of `SwingRequest` / `RollRequest`. There is **no `KnockbackImpulse` remote**.
  - Keep simulation state (stamina, cooldowns, immobility timers) in attributes on predicted instances, written only inside bound functions. Don't `Destroy` instances inside bound functions; clean up in `PostSimulation`. Use `time()` in simulation code.
  - Weapons are welded Models, not Tools (the Server Authority guide still says Tools "aren't fully supported", while the Jul 9 post says they are; welded models work either way).
  - Spike checks at **150 ms simulated latency** (Studio network simulation): swing -> knockback feels instant for the attacker; the victim sees a readable hit; a client that ignores knockback or edits speed gains nothing; rolls feel responsive.
- **Option B: client-owned characters, validate-then-notify (fallback).** The previous M1 plan, kept in 3.3. Use it only if Option A fails the spike (e.g. unacceptable misprediction feel, CCL/bot incompatibility, or Studio issues). Record why.
- Report the decision to Jon before continuing. Don't change `default.project.json` remotes until the decision is made (`SwingRequest`, `RollRequest`, `KnockbackImpulse` stay for Option B).

### 3.1 Movement: Character Controller Library (preferred) vs Humanoid + LinearVelocity (fallback)
- **Preferred: the Character Controller Library** (AvatarAbilities on `ControllerManager`), now full release and recommended by Roblox for new projects. Tune speed, acceleration and turn feel per Style through ability attributes (`AvatarAbilities.getAbilityConfigurationForCharacter()`) and controller properties (`GroundController.AccelerationTime` / `DecelerationTime` / `TurnSpeedFactor`, `ControllerManager.BaseMoveSpeed` / `BaseTurnSpeed`). It works with Server Authority (ability state is restored on rollback).
  - Enabling it is a Studio setting Jon does himself: save the place, then Avatar Settings > Movement > Character Controller Library. Ask Jon before relying on it.
  - Expect different feel from Humanoid (air momentum, ground friction); legacy feel is configurable.
  - **Caveat:** a native custom **Roll** ability needs the **Custom Ability API, which is still Studio beta**. Unless Jon opts into that beta, implement Roll as a deterministic impulse/velocity override in a shared module (bound with `BindToSimulation` under Server Authority), not as a CCL custom ability.
  - **Caveat:** check that the practice **bot** (an NPC rig) works with the CCL; the Apr 8 post listed NPC support as "coming soon". If it doesn't, drive the bot with Humanoid.
- **Fallback: keep Humanoid + `LinearVelocity` (Plane) + `AlignOrientation`.** Keep the default **Humanoid** character (players keep their own avatar, animations, and jump), and drive horizontal motion with a client-created **`LinearVelocity`** in **`Enum.VelocityConstraintMode.Plane`** (controls the horizontal plane and leaves vertical velocity to gravity/jump), plus an **`AlignOrientation`** (OneAttachment mode) for facing, with limited turn rate for turn inertia. Set `Humanoid.AutoRotate = false` while the controller owns facing. Humanoid is not deprecated.
- Decide CCL vs fallback in the 3.0 checkpoint and record it.
- **Why not raw Humanoid movement:** the default Humanoid snaps to speed, which kills juking feel.
- Tune acceleration (`Tuning.Movement.acceleration`), deceleration, and `turnSpeedDegrees` from Config. Ramp current velocity toward the input direction's target velocity each frame, rather than setting it instantly.
- In the fallback, constraints run on the client because **each player's client owns its character's physics** (see 3.3).
- Do **not** use the deprecated **BodyVelocity / BodyGyro / BodyPosition / BodyForce** body movers.
- Docs: [LinearVelocity](https://create.roblox.com/docs/reference/engine/classes/LinearVelocity), [AlignOrientation](https://create.roblox.com/docs/reference/engine/classes/AlignOrientation), [Mover constraints](https://create.roblox.com/docs/physics/mover-constraints), [ControllerManager](https://create.roblox.com/docs/reference/engine/classes/ControllerManager), [GroundController](https://create.roblox.com/docs/reference/engine/classes/GroundController), [CCL](https://create.roblox.com/docs/characters/character-controller-library).

### 3.2 Melee hitboxes: spatial queries, never `.Touched`
- Use `workspace:GetPartBoundsInBox(cframe, size, overlapParams)` for swing boxes and `workspace:GetPartBoundsInRadius(position, radius, overlapParams)` for the Cymbals lingering soundwave, with an **`OverlapParams`** whose **`IncludeInstances`** (e.g. the fighters' characters / a Fighters folder) and **`ExcludeInstances`** (the attacker, the arena) limit results to fighter characters. `FilterDescendantsInstances`, `FilterType` and `AddToFilter` are **superseded** by `ExcludeInstances`/`IncludeInstances`; don't use them. Reuse one `OverlapParams` per weapon. Note these queries test parts' **bounding boxes**, so refine candidates with a distance + angle (arc) check against the attacker's facing, de-duplicate by character, and allow one hit per victim per swing.
- **Never use `BasePart.Touched` for attacks.** The network-ownership docs warn that Touched events are tied to network ownership and a client can fire them for parts it owns.
- Docs: [WorldRoot](https://create.roblox.com/docs/reference/engine/classes/WorldRoot), [OverlapParams](https://create.roblox.com/docs/reference/engine/datatypes/OverlapParams), [Network ownership](https://create.roblox.com/docs/physics/network-ownership).

### 3.3 Knockback: Server Authority (Option A) or fallback validate-then-notify (Option B)
- **Option A (Server Authority):** see 3.0. The server decides hits and applies knockback inside `BindToSimulation`; clients predict and reconcile. No `SwingRequest`, `RollRequest` or `KnockbackImpulse`.
- **Option B (fallback):** player characters are simulated by their owning client, so a server-applied impulse arrives late and fights client physics.
- Fallback flow:
  1. Client plays the swing locally and fires `SwingRequest` (no hit data; at most the aim direction).
  2. **Server validates**: player is in an active round, not immobilised, not mid-cooldown/reload; weapon matches the server-side loadout; rate limit.
  3. After the weapon's startup/windup, the **server** runs the spatial query at the attacker's **server-seen** position/facing, applies the arc test, and decides hits. (Accept ~0.2-0.3 s of latency tolerance on distance; tune it.)
  4. Server computes the knockback vector from `Tuning.Weapon` power tiers and fires `KnockbackImpulse` to the victim (player) with vector + duration. The victim's client applies it immediately through its movement controller.
  5. For the **bot**, the server applies knockback directly (server owns the bot).
- **Anti-exploit (fallback):** the server periodically sanity-checks each character's speed and displacement against the max legal speed for its Style (including roll and knockback windows), e.g. with a leaky-bucket accumulator on the XZ plane, and logs/rubber-bands outliers. Rolling is client-predicted; the server checks `RollRequest` cooldown and marks the roll window. Weakness: a cheating victim can ignore knockback, which Option A fixes. With Server Authority these speed checks are unnecessary for default characters.
- Docs: [Network ownership](https://create.roblox.com/docs/physics/network-ownership), [Server authority model](https://create.roblox.com/docs/projects/server-authority), [Server authority techniques](https://create.roblox.com/docs/projects/server-authority/techniques).

### 3.4 Day/night: Lighting.ClockTime + Atmosphere
- Tween `Lighting.ClockTime` and `Atmosphere` (`Color`, `Decay`, `Haze`, `Density`) with `TweenService` over `Tuning.Match.atmosphereTweenSeconds`. An `Atmosphere` already exists under Lighting.
- Round start clocks: R1 18, R2 19, R3 20, R4 21 (Demon Time), R5 22, R6 23; at match end tween to **0 (12 AM midnight)**. ClockTime wraps 24 -> 0, so tween 23 -> 24 for midnight.
- Palette (placeholder only; art style is intentionally undecided, see the standing note at the top): warm orange/pink dusk (R1-R3) -> crimson at 9 PM (R4) -> deep blue/black midnight. Add a short camera/audio sting when Demon Time begins (R4).
- Deprecated, do not use: `Lighting.Technology`, `Lighting.Outlines`, `Lighting.ShadowColor`, `Lighting:setMinutesAfterMidnight()`.
- Docs: [Lighting](https://create.roblox.com/docs/reference/engine/classes/Lighting), [Atmosphere](https://create.roblox.com/docs/reference/engine/classes/Atmosphere).

### 3.5 UnreliableRemoteEvent
- Use `SyncStats` (UnreliableRemoteEvent) for frequent, loss-tolerant updates (stamina/stat snapshots for HUD). Payloads are capped at 1000 bytes, delivery and order are not guaranteed, so never send one-shot gameplay events on it.
- Docs: [UnreliableRemoteEvent](https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent).

### 3.6 Scheduling
- Use the `task` library (`task.wait`, `task.spawn`, `task.delay`, `task.defer`, `task.cancel`). The globals `wait`, `spawn`, `delay` are deprecated. Keep round timers on `workspace:GetServerTimeNow()` or an accumulated `dt`, not frame counts.
- Docs: [task](https://create.roblox.com/docs/reference/engine/libraries/task).

### 3.7 Practice bot: PathfindingService
- Build paths with `PathfindingService:CreatePath(agentParams)`, follow waypoints, and recompute when the target moves or `Path.Blocked` fires. Straight-line steering is fine on the open Arena when there's line of sight; the trap door opening should be treated as a hazard (pathfinding modifier or avoidance).
- Docs: [Pathfinding](https://create.roblox.com/docs/characters/pathfinding), [PathfindingService](https://create.roblox.com/docs/reference/engine/classes/PathfindingService).

### 3.8 Input: Input Action System
- Use the **Input Action System** (full release Jun 11, 2026). `ContextActionService` is being sunset; don't use it, and don't use `UserInputService.InputBegan` for gameplay actions.
- The scaffold already defines `ReplicatedStorage.Inputs.PlayContext` (`InputContext`) with:
  - `Roll` (`InputAction`, Type Bool): `KeyboardBinding` = Q, `GamepadBinding` = ButtonB, `TouchBinding` (set `UIButton` to the HUD Roll button at runtime).
  - `Attack` (`InputAction`, Type Bool): `KeyboardBinding` = MouseLeftButton, `GamepadBinding` = ButtonX, `TouchBinding` (set `UIButton` to the HUD Attack button at runtime).
  - Bindings are defaults; change them in `default.project.json` if playtests suggest better keys.
- Handle `Pressed` on the client for local feedback; under Server Authority read the actions inside the simulation (the engine clones input contexts under each Player).
- `InputAction:Fire()` is **deprecated**; use `InputBinding:Fire()` with a binding whose `Type` is `Enum.InputBindingType.Scriptable` if a script must trigger an action.
- Movement uses the default controls. `Workspace.PlayerScriptsUseInputActionSystem` switches the default player scripts to IAS (Server Authority turns it on automatically); it's a Studio property scripts can't set, so ask Jon if it needs changing.
- `InputActionLabel` (automatic binding prompts) is still beta.
- Docs: [Input Action System](https://create.roblox.com/docs/input/input-action-system), [InputContext](https://create.roblox.com/docs/reference/engine/classes/InputContext), [InputAction](https://create.roblox.com/docs/reference/engine/classes/InputAction), [InputBinding](https://create.roblox.com/docs/reference/engine/classes/InputBinding).

### 3.9 Avatar-attached Styles and Weapons
- Attach Style props and Weapon models to the player's own avatar with welds or `RigidConstraint` to body parts.
- **Don't edit `Motor6D` `C0`/`C1`** for Style visuals or poses: the Avatar Joint Upgrade replaces R15 avatar joints with `AnimationConstraint` (plus `BallSocketConstraint`/`RigidConstraint`) and becomes mandatory for all R15 games on **Feb 18, 2027**. Select joints by class if you must inspect them.
- Docs: [Avatar Joint Upgrade on February 18](https://devforum.roblox.com/t/action-required-avatar-joint-upgrade-on-february-18/5011479), [AnimationConstraint](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint).

## 4. Feature specs and defaults

All numbers come from `src/shared/Config/Tuning.luau` (defaults below). Change tuning there, not in services.

### 4.1 Stamina and movement
- Moving auto-sprints and drains stamina at the Style's drain rate. At 0 stamina, speed = Style speed x **0.7**.
- Standing still refills 0 -> 100 in **2.5 s** for every Style.
- Speed (studs/s): Low **16**, Medium **20**, High **24**.
- Drain per second: Low stamina **25**, Medium **17**, High **12**.
- Acceleration **90** studs/s^2, deceleration **120** studs/s^2, turn **540** deg/s.
- Attacking does **not** consume stamina.
- **Movement feel A/B toggle:** the acceleration, deceleration and turn-speed values sit behind the flag `Movement.jukeInertia` in `src/shared/Config/Tuning.luau`, **on by default**. With it on, velocity ramps toward the target at the rates above and facing turns at 540 deg/s. With it off, movement snaps instantly to the target velocity and facing (CCL ramp times go to zero and the facing constraint becomes rigid). Flip it in `Tuning`, or at runtime from Studio with `workspace:SetAttribute("JukeInertia", false)`; the attribute replicates and the server is authoritative, so the server and every client read the same value. Delete the attribute to fall back to the config default.

| Style | Speed | Roll | Stamina | Roll behaviour (M1) |
| --- | --- | --- | --- | --- |
| Unicycle | High | Low | Medium | barrel roll, short |
| Hedgehog | High | Medium | Low | spin dash |
| Astronaut | Low | Long | Medium | low-gravity roll, long and floaty, faster than its run |
| Wizard | Medium | Long | Low | arcane shift: quick dash with a short fade, same distance as Long |
| Zombie | Low | Medium | High | erratic lunge: medium distance with a small random sideways wobble |
| Caveman | Medium | Low | High | short plain roll |

- Roll distance: Low **10**, Medium **16**, Long **24** studs. Roll duration: Low **0.35**, Medium **0.45**, Long **0.7** s. Roll cooldown **0.6** s.
- **Roll sets stamina to 0** regardless of the current bar. Rolls are allowed at 0 stamina (default), with a **0.6 s** cooldown.
- Rolls give **no invulnerability** in M1.

### 4.2 Weapons (knockback only, no health)
Reach: Low **5**, Medium **8**, High **12** studs. Arc: Narrow **40**, Decent **80**, Wide **130**, Half **180** degrees.
Weight -> startup / cooldown: Low **0.12 / 0.45**, Medium **0.22 / 0.75**, High **0.35 / 1.2** s.
Power -> knockback speed / up: Low **30 / 6**, Medium **55 / 12**, High **85 / 20** studs/s. Knockback blend **0.35** s.

| Weapon | Reach | Arc | Weight | Power | Special |
| --- | --- | --- | --- | --- | --- |
| Stop Sign | High | Narrow | High | Medium | tip hits use full reach |
| Feather Duster | High | Narrow | Medium | Low | **kills momentum**: victim's horizontal velocity is zeroed before a small push |
| Scissors | Medium | Slice (24°) | Low | Low | thin slice: the narrowest arc in the game, with low knockback |
| Cymbals | Low | 180 | Low | Medium | soundwave hitbox at the centre (radius ~4) lingers **0.5 s**, re-checked every ~0.1 s on the server; each victim hit once per swing |
| Box Fan | Low | Wide | Medium | High | gust VFX |
| Hose | Medium | Decent | High | High | **1 s windup** before firing, **downtime** **2.5 s** |

### 4.3 Arena + Greed
- Closed circular stage, radius **60**, with a low rim/edge so falling off is possible (no walls).
- Centre trap door radius **14**: cycle **12 s**; telegraph (colour/flash + sound) for **2 s**, open for **3 s**, closed otherwise. Falling through = ring-out.
- **Greed:** apples drop from the ceiling at random positions on the stage (not over the open trap door). An apple arms after **1 s** (animation), then can be picked up by touch/proximity (server checks distance, radius **4**). At most **2** apples exist at once. Score = apples collected. Highest score wins the round.

### 4.4 Match skeleton
- **6 rounds x 60 s.** Rounds 4-6 set `isDemonTime = true` (flag + visuals only in M1). Every round is Greed on the Arena in M1.
- Between rounds: short intermission (~5 s) showing the round result, reset positions, stamina, and mode state; **clean up** everything the round created.
- **Ring-out:** root Y < **-20** (tune) = ring-out. Respawn at the **polar opposite edge** (negate the horizontal offset from stage centre, placed just inside the rim), immobile for **2 s**.
- After round 6: show match result (round wins; tie = draw in M1, no Sloth screen). Track DistanceTravelled, WeaponSwings, RollsUsed per fighter for the future Sloth tiebreaker.
- Return players to the lobby after the match.

### 4.5 Lobby and pads
- Minimal **Dusk Plaza**: a flat plaza at dusk lighting, separate from the Arena (e.g. Arena placed far away or built per match).
- **1v1 Duel Pad:** starts a match when 2 players stand on it.
- **1v1 vs. Bot Pad:** one player standing on it starts a match against the practice bot.
- Pads need a short stand time (~1.5 s) and can't start while a match is running (M1: one match at a time).

### 4.6 Practice bot
- Server-owned Humanoid rig (simple avatar). Uses the same Style/Weapon rules, stamina and cooldowns as players.
- Behaviour: go for the nearest armed apple, avoid the open/telegraphed trap door, swing when the opponent is in range and contesting an apple, roll to dodge an incoming swing or to cross distance, and recover toward the centre after knockback.
- Must be fully cleaned up at match end.

### 4.7 Loadout UI
- Opens in the lobby (button on screen). Pick 1 Style + 1 Weapon; send `LoadoutSelect`.
- Server validates the ids against Config, only allows changes in the lobby, stores them, and attaches the Style prop(s) and Weapon model to the player's **own** avatar (welded accessories/models). Default loadout: Caveman + Stop Sign.
- UI must scale for mobile, console, and PC.

### 4.8 Remote validation (server)
- `SwingRequest`, `RollRequest`, `LoadoutSelect`: validate types, ranges, rate limits, cooldowns, and state (lobby vs round, immobilised, alive).
- `VoteMode`: unused in M1; ignore/reject.
- `KnockbackImpulse`, `RoundState`, `SyncStats`: server -> client only.

## 5. Resolved doc gaps (defaults)
- **Midnight**: the doc says "12 PM Midnight"; it means **12 AM** (ClockTime 0). Design doc v2 reserves midnight for when Sloth decides the match, so the clock only reaches it on a tie; otherwise it stops at 11 PM.
- **Roll at 0 stamina**: allowed (cooldown 0.6 s).
- **Tie after round 6**: Sloth decides it (least effort across distance, swings and rolls, best two of three).
- **Numeric tiers**: see Tuning defaults above; adjust after playtesting.

## 6. Verification (required)
1. `rojo build -o E:\DevTools\tmp\slothpvp-check.rbxl`, then delete it. `selene src` must be clean (0 errors, 0 warnings). `stylua --check src` must pass.
2. Inspect the **Explorer** via Studio MCP: all Remotes, `Shared.Config` modules, server/client scripts, lobby pads, and the Arena exist.
3. Run a **Studio playtest**, step onto the **1v1 vs. Bot Pad**, play through rounds (or at least into round 4 for Demon Time visuals), and confirm **zero errors/warnings from our scripts** in the Output console.
4. Save a playtest screenshot to `docs/m1-playtest.png` if possible.
5. **Do not git commit.** Summarise what you built, any deviations, and anything unverified.

## 7. Acceptance criteria
- [ ] All 6 Styles selectable; each has its doc speed/roll/stamina tiers and a visibly distinct roll.
- [ ] Movement has acceleration and turn inertia (no instant snapping); juking feels responsive.
- [ ] Auto-sprint drains stamina while moving; at 0 stamina speed is 70%; standing still refills 0 -> 100 in ~2.5 s for every Style.
- [ ] Rolling sets stamina to 0; attacking doesn't use stamina.
- [ ] All 6 Weapons work with their reach/arc/weight/power and specials (Duster momentum kill, Scissors thin slice, Cymbals 0.5 s lingering soundwave, Hose 1 s windup + slow downtime).
- [ ] The movement A/B toggle (`Movement.jukeInertia`, on by default) switches acceleration, deceleration and turn speed on and off, and `Workspace:SetAttribute("JukeInertia", false)` flips it at runtime.
- [ ] Hit detection uses OverlapParams spatial queries on the server; no `.Touched` attack code anywhere.
- [ ] Every client -> server remote is validated (types, rate limit, cooldown, state).
- [ ] Knockback feels instant on the victim; server decides hits.
- [ ] ARENA with telegraphed trap door; Greed apples arm after 1 s, max 2 at once, scoring works.
- [ ] 6 rounds x 60 s; ClockTime/Atmosphere tween 6 PM -> 11 PM and to 12 AM at the end; Demon Time flag + sting on round 4.
- [ ] Ring-out respawns at the opposite edge with 2 s immobility.
- [ ] vs-Bot Pad starts a solo match; the bot moves, rolls, chases apples, and swings.
- [ ] Duel Pad starts a match when 2 players stand on it (test with a second client if possible).
- [ ] Loadout UI equips Style + Weapon on the player's own avatar.
- [ ] Clean teardown between rounds and matches (no leftover apples, connections, bots, or UI).
- [ ] Selene clean, StyLua clean, build succeeds, zero Output errors in the vs-Bot playtest.
- [ ] Nothing committed, published, or monetized.
