# SlothPVP

**SlothPVP** is a movement-based, **knockback-only** PvP duel for Roblox, played **1v1** at first, with 2v2 and 3v3 later. There's **no health bar and nobody can be killed**: weapons only knock opponents around or off the stage. Winning comes from outmanoeuvring your opponent in each round's Sin mode.

It's built with [Rojo](https://rojo.space/docs/v7/) and [Rokit](https://github.com/rojo-rbx/rokit): Luau lives in files on disk and syncs into Roblox Studio.

The game design is by Jon's friend. The details below follow that design doc, plus the Milestone 1 brief in [`docs/m1-prompt.md`](docs/m1-prompt.md).

## The game

### Match loop: 6 PM dusk → 12 AM midnight

- A match is **always exactly six rounds** (no early clinch). Each round lasts **one minute**.
- Rounds 1–3 are played at dusk (6, 7 and 8 PM). **Rounds 4–6 are Demon Time** (9, 10 and 11 PM), overclocked versions of the modes. The match ends at **12 AM midnight**.
- **Art style: intentionally undecided.** The design doc doesn't define one, and the dusk-to-midnight color ramp in the M1 brief is only a placeholder. See the standing note in `docs/m1-prompt.md`.
- Round 1's mode is chosen at random. After that, **the loser of each round picks the next mode**, and a player can't pick the same mode as their most recent choice.
- **Falling off a stage isn't a KO.** You respawn at the polar opposite edge of the stage after **two seconds of immobility** (some modes also change your score, e.g. Wrath gives −1).
- **Sloth tiebreaker:** if the match is tied after six rounds, the winner is whoever used the **least effort**, measured over the whole match by three stats: distance travelled, weapon swings and rolls used. Best two out of three stats wins.

### Movement

Players can move, sprint, roll and attack. Moving auto-sprints while you have stamina, and stamina drains steadily while moving. At 0 stamina you move at **70% speed**. Standing still refills stamina much faster than moving drains it, and every Style refills at the same rate. **Rolling sets stamina to 0** wherever the bar was. Attacking doesn't use stamina.

### Movement Styles

A Style is worn on your own Roblox avatar and never replaces it.

| Style | Speed | Roll | Stamina | Roll flavour |
| --- | --- | --- | --- | --- |
| Unicycle | High | Low | Medium | Somehow does a barrel roll |
| Hedgehog | High | Medium | Low | A brown hedgehog with a Sonic-style roll |
| Astronaut | Low | Long | Medium | Low-gravity roll that covers a lot of distance, faster than it runs |
| Wizard | Medium | Long | Low | An arcane-shift teleport |
| Zombie | Low | Medium | High | Stumbles forward erratically in bloodthirst |
| Caveman | Medium | Low | High | Plain short roll |

### Weapons

Pressing attack swings the weapon in an arc in front of you, purely for knockback. Weapons trade off **reach** (hitbox length and swing arc), **weight** (swing speed and recovery) and **power** (knockback distance and extra effects).

The design doc lists six weapons. **Milestone 1 ships five of them and leaves out the Taser**, which the doc marks "???" and which is still undecided.

| Weapon | Reach | Weight | Power | Notes |
| --- | --- | --- | --- | --- |
| Stop Sign | High | High | Medium | Lengthy polearm with a tiny arc; rewards a precise hit with the tip to halt a rush |
| Feather Duster | High | Medium | Low | Slender polearm, barely any knockback; reduces the enemy's momentum while you run |
| Cymbals | Medium | Low | Low | 180° clap; a soundwave at the centre lingers as a disjointed hitbox for 0.5 s |
| Box Fan | Low | Medium | High | Short reach, made up for by high knockback with a gust of wind |
| Hose | Medium | High | High | Decent arc, fires all at once, but has a 1 s windup and a painfully slow reload |
| *Taser* | *Low* | *Low* | *Medium* | *Undecided ("???" in the design doc); not in M1* |

### Stages

All three stages are closed and circular.

| Stage | Modes | Gimmick |
| --- | --- | --- |
| **ARENA** | Greed / Gluttony | The huge centre panel is a trap door that opens on a telegraphed timer and closes quickly. Camp your territory, but don't die for it. |
| **OBBY** | Lust / Envy | Adds a jungle-gym of obstacles. Run through hell to shake off your pursuer. |
| **ROYALE** | Wrath / Pride | The outer edge becomes lethal and closes in. Taking centre stage is the best way to survive. |

### Sin modes

| Mode | Stage | Rules |
| --- | --- | --- |
| **Greed** | ARENA | Collect the most apples that drop from the ceiling at random spots. An apple can be picked up 1 s after it drops, and at most 2 apples exist at once. Race to every apple, or protect your territory. |
| → **Gluttony** (Demon Time) | ARENA | Every two apples you eat make you one stage fatter (slower, bigger hitbox). Getting hit makes you throw up and lose one stage of fat, with no movement or score penalty. |
| **Lust** | OBBY | One random player starts **Lovestruck** and the other **Satisfied**. Lovestruck tags the opponent to swap statuses; the tagged player is blown to the edge with 2 s immobility. A tag in the final 10 s adds 15 s. Whoever was Satisfied the most wins; ties go to whoever held the buff at the end. |
| → **Envy** (Demon Time) | OBBY | When your opponent becomes Satisfied you become **Enraged** (infinite stamina); when your opponent is Lovestruck you become **Spiteful** (half weapon cooldown). |
| **Wrath** | ROYALE | Survive a bullet hell on a shrinking stage. Projectiles don't kill; they apply debuffs: **Oil** (slower), **Glue** (can't jump) and **Shocked** (can't swing). Falling off gives −1 point. Highest score wins. |
| → **Pride** (Demon Time) | ROYALE | If you lead by 2 or more points, you can't jump. |
| **Sloth** | — | The least-effort tiebreaker described above. |

## Tech

- **[Input Action System](https://create.roblox.com/docs/input/input-action-system)** for all gameplay input. `ReplicatedStorage.Inputs.PlayContext` (`InputContext`) holds:
  - **Roll**: Q (keyboard), ButtonB (gamepad), plus a touch binding.
  - **Attack**: left mouse button, ButtonX (gamepad), plus a touch binding.

  Code listens to the actions, not raw keys, so PC, console and mobile work from one handler. No `ContextActionService` (Roblox is phasing it out).
- **[Server Authority](https://create.roblox.com/docs/projects/server-authority)**, fully released on **Jul 9, 2026**. The server simulates gameplay while clients predict their own actions and roll back mispredictions. An **M1 checkpoint** (days 1–2) compares Server Authority with a client-owned fallback (validate-then-notify with `SwingRequest`/`RollRequest`/`KnockbackImpulse`) and records the decision in `docs/m1-netcode-decision.md`. Until then those remotes stay in the project as fallback-only.
- **[Character Controller Library](https://create.roblox.com/docs/characters/character-controller-library)**, fully released on **Apr 8, 2026**, is the preferred movement base (fallback: Humanoid + `LinearVelocity` + `AlignOrientation`). A native custom **Roll** ability would need the **Custom Ability API, which is still a Studio beta**, so unless that beta is opted into, Roll is a deterministic impulse/velocity override in a shared module. Whether the practice bot (an NPC rig) works with the library is still to be checked.
- **Hit detection** uses server-side spatial queries (`workspace:GetPartBoundsInBox` / `GetPartBoundsInRadius`) with `OverlapParams.IncludeInstances` / `ExcludeInstances`, which supersede `FilterDescendantsInstances`. Never `BasePart.Touched`.
- **No `Motor6D` `C0`/`C1` edits** when attaching Style props and weapons. R15 moves to new joints (`AnimationConstraint`) on Feb 18, 2027, so use welds or `RigidConstraint`.

## Project structure

```
SlothPVP/
├─ default.project.json          # Rojo project (servePort 34873), Inputs and Remotes
├─ rokit.toml                    # Pinned tools: Rojo 7.7.1, StyLua 2.7.0, Selene 0.33.0
├─ selene.toml, stylua.toml      # Linter / formatter config
├─ AGENTS.md                     # Rules for coding agents (Codex)
├─ docs/m1-prompt.md             # Milestone 1 brief
└─ src/
   ├─ shared/                    # -> ReplicatedStorage.Shared
   │  ├─ init.luau               # Re-exports the Config modules
   │  └─ Config/
   │     ├─ Tuning.luau          # Turns doc tiers (Low/Medium/High/Long) into numbers
   │     ├─ Styles.luau          # 6 Styles: tiers + roll kind
   │     ├─ Weapons.luau         # 5 Weapons: tiers + specials (Taser omitted)
   │     └─ Modes.luau           # Greed/Lust/Wrath -> stage + Demon Time variant
   ├─ server/                    # -> ServerScriptService.Server
   │  ├─ MatchManager.server.luau # Bootstrap + 6-round match loop
   │  ├─ CombatService.luau      # Server-side knockback combat and hitboxes
   │  ├─ BotService.luau         # Practice bot for the vs-Bot pad
   │  └─ Modes/
   │     ├─ ModeInterface.luau   # Shared interface every Sin mode implements
   │     ├─ GreedMode.luau
   │     ├─ LustMode.luau
   │     └─ WrathMode.luau
   └─ client/                    # -> StarterPlayer.StarterPlayerScripts.Client
      ├─ MovementController.client.luau # Movement, stamina, rolls
      ├─ CombatClient.client.luau       # Attack input and swing presentation
      └─ HUDController.client.luau      # HUD, round clock, Loadout UI
```

Everything under `src/` is currently a typed stub; Milestone 1 implementation hasn't started.

Declared in `default.project.json`:

| Location | Instances |
| --- | --- |
| `ReplicatedStorage.Inputs.PlayContext` | `Roll`, `Attack` (`InputAction`s with keyboard, gamepad and touch bindings) |
| `ReplicatedStorage.Remotes` | `SwingRequest`, `RollRequest`, `KnockbackImpulse` (fallback netcode only), `RoundState`, `VoteMode`, `LoadoutSelect` (`RemoteEvent`); `SyncStats` (`UnreliableRemoteEvent`) |

## Getting started

```powershell
git clone https://github.com/jondmarien/SlothPVP.git
cd SlothPVP
rokit install
```

Rokit **1.2.0** installs the pinned tools from `rokit.toml`.

> Rokit is installed on the E: drive (`ROKIT_ROOT=E:\DevTools\rokit`). Keep that user environment variable set, otherwise Rokit falls back to `%USERPROFILE%\.rokit` on C:.

### Live sync with Studio

1. In a terminal in the project folder, run:
   ```powershell
   rojo serve
   ```
   It listens on `localhost:34873` (`servePort` in `default.project.json`), so it can run next to RobloxVS on 34872.
2. Open the SlothPVP place in Roblox Studio.
3. Click the **Rojo** button in the **Plugins** tab, then **Connect** to `localhost:34873`.
4. Edit files on disk. Changes sync into Studio.

### Build a place file

```powershell
rojo build -o SlothPVP.rbxlx
```

### Lint and format

```powershell
selene src
stylua --check src   # check formatting
stylua src           # apply formatting
```

## Milestone status

**Current:** the Rojo scaffold is done, the Milestone 1 brief is written ([`docs/m1-prompt.md`](docs/m1-prompt.md)), input is set up for the Input Action System, and **Milestone 1 implementation hasn't started**.

| Milestone | Scope | Status |
| --- | --- | --- |
| Scaffold | Rojo project, stub hierarchy, typed Config | ✅ Done |
| M1 | Movement for 6 Styles, knockback combat with 5 weapons, vs-Bot opponent, ARENA with Greed, 6-round skeleton, Loadout UI, lobby pads (1v1 and vs-Bot) | 📝 Brief written, not started |
| M2 | Other stages (OBBY, ROYALE) and modes, Demon Time, loser-picks, Sloth tiebreaker | Planned |
| M3 | 2v2/3v3 pads, loadouts and matchmaking | Planned |
| M4 | Progression and cosmetics, Quickplay/Ranked (*Sin Tokens are a proposal; they aren't in the design doc*) | Planned |
| M5 | Competitive integrity and seasons | Planned |
| M6 | Live ops + optional Robux cosmetics (needs Jon's approval) | Planned |

## Code rules

- **Server-authoritative:** the server owns match state (rounds, timers, scores, mode rules, hits, ring-outs, loadouts). Clients handle input, movement feel, effects and UI.
- **Validate every client → server remote** on the server: types, ranges, cooldowns/rate limits, and whether the request is legal in the current state.
- **`--!strict` Luau** in every file. Use the `task` library instead of `wait`/`spawn`/`delay`.
- Clean teardown of every round and match.

See [`AGENTS.md`](AGENTS.md) for the full rules.
