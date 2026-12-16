# SlothPVP

A movement-based knockback PvP arena game for Roblox (1v1, later 2v2 and 3v3), built with [Rojo](https://rojo.space/docs/v7/) and [Rokit](https://github.com/rojo-rbx/rokit).

## The game

- **No health bars.** Attacks only knock opponents around or off the stage.
- **Movement Styles** (worn on your own avatar): Unicycle, Hedgehog, Astronaut, Wizard, Zombie, Caveman. Moving auto-sprints and drains stamina; at 0 stamina you move at 70% speed; rolling sets stamina to 0.
- **Weapons**: Stop Sign, Feather Duster, Cymbals, Box Fan, Hose, each trading reach, weight, and knockback power.
- **Matches** are 6 one-minute rounds from 6 PM dusk to 12 AM midnight; rounds 4-6 are **Demon Time**. The loser of each round picks the next mode.
- **Stages and modes**: Arena (Greed / Gluttony), Obby (Lust / Envy), Royale (Wrath / Pride). Falling off respawns you at the opposite edge with 2s immobility.
- **Sloth tiebreaker**: if tied after 6 rounds, whoever used the least effort (distance travelled, weapon swings, rolls) wins.
- Later: Dusk Plaza lobby pads, Sin Tokens, daily quests, and cosmetic-only unlocks.

Milestone 1 (see `docs/m1-prompt.md`): movement for all Styles, combat for all Weapons, a practice bot, the Arena with Greed, a basic 6-round loop, the Loadout UI, and a minimal lobby with the 1v1 Duel Pad and vs-Bot Pad.

## Layout

| Path | Roblox location | Contents |
| --- | --- | --- |
| `src/shared` | `ReplicatedStorage.Shared` | Shared modules; `Config/` holds Tuning, Styles, Weapons, Modes |
| *(project file)* | `ReplicatedStorage.Remotes` | SwingRequest, RollRequest, KnockbackImpulse, RoundState, VoteMode, LoadoutSelect (RemoteEvents), SyncStats (UnreliableRemoteEvent) |
| `src/server` | `ServerScriptService.Server` | `MatchManager.server.luau`, CombatService, BotService, `Modes/` (ModeInterface, Greed, Lust, Wrath) |
| `src/client` | `StarterPlayer.StarterPlayerScripts.Client` | MovementController, CombatClient, HUDController (LocalScripts) |

## Setup

Tool versions are pinned in `rokit.toml`. From the project folder:

```powershell
rokit install
```

> Rokit is installed on the E: drive (`ROKIT_ROOT=E:\DevTools\rokit`). Keep that user environment variable set, otherwise Rokit falls back to `%USERPROFILE%\.rokit` on C:.

## Live sync with Studio

1. In a terminal in this folder, run:
   ```powershell
   rojo serve
   ```
2. Open the SlothPVP place in Roblox Studio.
3. Click the **Rojo** button in the Plugins tab, then **Connect** to `localhost:34873` (RobloxVS uses 34872).
4. Edit files on disk; changes sync into Studio.

## Build a place file

```powershell
rojo build -o SlothPVP.rbxlx
```

## Lint and format

```powershell
selene src
stylua --check src   # or `stylua src` to format
```
