# AGENTS.md: SlothPVP

Rules for Codex (and any other coding agent) working on this Roblox project for Jon.

SlothPVP is a movement-based knockback PvP arena game: 6 Movement Styles, 6 Weapons, Sin modes on circular stages,
6 one-minute rounds from 6 PM dusk to 12 AM midnight (rounds 4-6 are Demon Time). Milestone briefs live in `docs/`.

## Standing note: art style (applies to every milestone brief and prompt)

**Art style is intentionally undecided.**

- The friend's design doc does not define an art style. Its Aesthetic section only has the timeline "6 PM Dusk / 7 / 8 / 9 PM Demon time / 10 / 11 / 12 PM Midnight" and the open question "Should the movement abilities come in the form of shoes? Suits? Characters?"
- The dusk-to-midnight color ramp in the M1 brief (warm orange and pink dusk for rounds 1-3, crimson at 9 PM (round 4), then deep blue and black at midnight) is only a placeholder.
- Codex should use any readable default for playtests, knowing that the real art direction will be swapped in later once Jon and his friend decide. Keep visuals data-driven and easy to swap (for example, a palette or theme config module) where that fits naturally.
- Every future milestone prompt (M2 and later) must carry this standing note forward unchanged.

## Toolchain

- Rojo project: `default.project.json` maps `src/` into the DataModel. Edit Luau on disk under `src/`, not in Studio; Rojo syncs it.
- `rojo serve` for this project listens on port **34873** (`servePort` in `default.project.json`), so it can run next to RobloxVS on 34872.
- Tool versions are pinned by Rokit (`rokit.toml`): `rojo`, `stylua`, `selene`. Run `rokit install` after cloning.
- Rokit lives on E: (`ROKIT_ROOT=E:\DevTools\rokit`). **Never install tools, caches, projects, or temp files on C:.** Use `E:\DevTools\tmp` for temp output.
- Live Studio work goes through Studio's MCP server (Roblox Studio plugin in Codex). Use it for geometry, inspection, and playtests.
- Before big live-Studio changes, ask Jon to save a Studio version first.

## Code rules

- Every Luau file starts with `--!strict`.
- **Server-authoritative**: the server owns match state (rounds, timers, scores, mode rules, hits, ring-outs, loadouts, apples). The client handles responsive movement, input, effects, and UI, and sends requests.
- **Validate every RemoteEvent on the server**: check argument types, ranges, cooldowns/rate limits, and that the request is legal for that player's current state. Never trust the client.
- **Melee hitboxes use spatial queries**: `workspace:GetPartBoundsInBox` / `GetPartBoundsInRadius` with `OverlapParams`. **Never use `BasePart.Touched` for attacks.**
- Use the `task` library (`task.wait`, `task.spawn`, `task.delay`, `task.defer`). Do not use `wait`, `spawn`, or `delay`.
- Use ModuleScripts with a clear split: `src/server` (services, `Modes/`), `src/client` (controllers), `src/shared` (shared modules and `Config/` data).
- Tuning data (Styles, Weapons, Modes, numbers) lives in `src/shared/Config`, typed and frozen. Numbers live in `Config/Tuning.luau`.
- Each Sin mode is a ModuleScript implementing the shared interface in `src/server/Modes/ModeInterface.luau`.
- **Clean teardown**: every connection, thread, instance, and bot created for a round or match is disconnected/destroyed at round/match end. No leaks between rounds.
- Styles and Weapons attach to the player's own Roblox avatar; never replace the avatar.
- DataStores (later milestones): write with `UpdateAsync`, retry with backoff, and use session locking. Handle `BindToClose`.
- Write StreamingEnabled-aware code: instances in Workspace may stream in/out on the client.
- Support PC, mobile, and console input and UI.
- **Input: use the Input Action System** (`InputContext` > `InputAction` > `InputBinding` in `ReplicatedStorage.Inputs`, one binding each for keyboard/mouse, gamepad and touch). Do not use `ContextActionService` (being sunset) or `UserInputService.InputBegan` for gameplay actions. `InputAction:Fire()` is deprecated; use `InputBinding:Fire()` on a `Scriptable` binding instead.
- Attach Style props and Weapon models to the avatar with welds/`RigidConstraint`; **do not edit `Motor6D` `C0`/`C1`** (R15 moves to `AnimationConstraint` joints on Feb 18, 2027).
- Rojo file naming: `*.server.luau` = Script, `*.client.luau` = LocalScript, other `*.luau` = ModuleScript; `init*.luau` turns its folder into that script.

## Docs

- Check the live official Roblox docs (https://create.roblox.com/docs, Engine API reference) and recent DevForum announcements before using an API, service, or feature. Don't rely on memory. Use replacements for deprecated APIs.

## Checks before finishing

```powershell
rojo build -o E:\DevTools\tmp\slothpvp-check.rbxl   # then delete it
selene src
stylua --check src
```

- Do not `git commit` unless Jon asks.

## Never without Jon's explicit OK

- Publishing a place or uploading to Roblox.
- Changing monetization (game passes, developer products, prices) or spending Robux.
- Open Cloud writes.
- Creating GitHub repos, pushing, or merging pull requests (Jon merges).
