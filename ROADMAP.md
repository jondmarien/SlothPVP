# SlothPVP — Project Roadmap

*Project-level milestone overview (M1–M6). Last updated Dec 18, 2026. Detailed rules live in `README.md` and Francis's design doc.*

## Milestones

| Milestone | Status | Scope |
| --- | --- | --- |
| **M1** | **Done** (merged in PR #5, plus PR #6 HUD fixes) | One ARENA stage, Greed, six rounds, practice bot, six Styles and six Weapons, movement A/B toggle, Dusk Plaza lobby. |
| **M2** | **Done** (PR #7, merged) | OBBY and ROYALE stages, Lust, Wrath and the Demon Time variants (Gluttony, Envy, Pride), loser-picks, the Sloth results screen, grandfather-clock cutscenes and title cards, forfeit and AFK handling. 1v1 only. |
| **M3** | **Next** | 1v1 matchmaking (queues, skill buckets, backfill), AFK queue lock-out. 2v2 is dropped; a later 3v3 would be nine staggered 1v1 rounds with losing-team voting. |
| **M4A - Art Lock & Visual Pass** | **In progress.** Locked items in game: lobby portals, OBBY, ARENA, typography, per-hour sky. Drafts waiting for a Studio pass: Style hats, gear and boots, Greed apple, Wrath bolts, VFX, procedural animation (see `docs/m4b/import-guide.md`). Open: ROYALE, clock art | Lock the art direction (see *Art & Visual Direction*), then apply it to stages, Dusk Plaza lobby, fighters/Styles, weapons, VFX, HUD and cutscenes through `src/shared/Config/Theme.luau`. Comes before or alongside M4, because M4 reskins need a locked base style first. Can run in parallel with M3 matchmaking, since it is client-side presentation via `Config/Theme.luau`. |
| **M4B - Art Pipeline** | **In progress.** Forge drafted the per-scene asset list and started the IGNORANCE portal frame hero mesh in Blender 5.3.1 | Forge turns the locked M4A direction into production-ready assets and a checked asset list, then hands finished assets to Brickbot, who puts them in the game. About 90% of the world stays Roblox parts and shared materials. Custom meshes are for a few hero pieces: the IGNORANCE and HUBRIS portal frames, the dinner-plate trap door, and later the provisional hats, shoes, and cute weapons. Free sources first: ambientCG, Poly Haven, Studio's built-in generators, and Blender 5.3. Do not import into Studio, publish, or upload without Jon's OK. Open art decisions stay open. |
| **M4** | Planned | Replayability: persistent player data (DataStores), the Sins currency, quests, cosmetics, Repentance, Quickplay and Ranked. Every player starts with all Styles and Weapons unlocked. |
| **M5** | Planned | Competitive integrity and seasons. |
| **M6** | Planned | Live operations, **Hubris mode** and other extra modes, and optional Robux cosmetics or passes **only with Jon's explicit approval**. |

## Decisions

- **Francis (Dec 17, 2026):** ARENA trap door spans 60% of the stage diameter (radius 36 on the radius-60 stage). ROYALE: ring-outs respawn on the edge of what remains; the outer 60% of the diameter crumbles, shrinking the playable radius from 60 to 24. Both provisional until playtesting.
- **Francis (Dec 17, 2026), loser-picks:** games can be played more than once. A player just can't pick the same game as their own most recent pick: if Player A picks Greed, Player B can pick Greed next round. Implemented in M2 (a pick is a base game, so Wrath and its Demon variant Pride count as the same pick).
- **Jon (Dec 24, 2026):** the sixth Style is now **Robot**, replacing the one in Francis's spec below. Same stats; its roll uses boot thrusters like Astroboy.
- **Hubris mode Robux subscription pass — Decided (Jon, 2026-12-17):** the Robux subscription pass for Hubris mode does **not** clash with the "never sell queue or ranked access" guardrail.
  - **Still to decide for Hubris:** the Hubris **debuff design**, the **pass price**, and the **Sins access duration**.

## Monetization research — Jon's stance (2026-12-17)

- Jon is **not against pay-to-win in principle** if it's what makes money on Roblox, but he does **not** want the game to feel **purely pay-to-win**.
- **When M6 work starts**, the agent should research current Roblox best practices: which subscription and monetization models are most popular right now, which bring the most players and revenue, and how to get the most out of the Roblox subscription system. Starting point: `monetization-research-2026-12-17.md`.
- **Whether to lean pay-to-win is something Jon will discuss with Francis before any implementation.**
- **Research and notes only — do not implement anything**, change monetization settings, or spend Robux without Jon's explicit OK.

## Art & Visual Direction

*Status: Dec 17 locks (R15, typography, two lobby portals, OBBY solid floor with surrounding lava, ARENA banquet hall with a dinner-plate trap door) are in game; see the README's Art direction section. Jon chose per-hour gradient skyboxes on Dec 17; after any sky color change, re-run `tools/sky.py`, re-upload the faces and update the ids in Theme. The rendering style (Option A), ROYALE, VFX, clock art and Style hats and shoes are still open.*

### What Francis specified (design doc, Aesthetic section, Dec 17)

- Each round opens with a very short **grandfather-clock cutscene** showing the time.
- Title-card color progression:
  - Round 1 (6 PM): **DUSK**, Yellow text
  - Round 2 (7 PM): Orange text
  - Round 3 (8 PM): Deep orange text
  - Round 4 (9 PM): **DEMON TIME**, Red text
  - Round 5 (10 PM): Deep red text
  - Round 6 (11 PM): Crimson text
  - Sloth (12 AM): **MIDNIGHT**, Black text with crimson aura, only when Sloth decides the match, before the winner and both players' stats.
- "The colour palette takes inspiration from **sunsets, blood moons, and lunar eclipses**."
- Flavor cues:
  - Style rolls: Unicycle barrel roll, Hedgehog Sonic-style roll ("a brown hedgehog"), Astronaut low-gravity roll, Wizard arcane-shift teleport, Zombie erratic bloodthirsty stumble, Caveman chimp-style skip on all fours.
  - Weapon and debuff VFX: Cymbals conical soundwave, Box Fan gust of wind, Hose one-second windup, Greed apple one-second spawn animation, Gluttony fat stages and throw-up.
  - OBBY: "Run through hell to shake off your pursuer."
- Cosmetics planned for M4: character, weapon and stage reskins.

### Current implementation (placeholder)

- `src/shared/Config/Theme.luau`: clock ramp, title-card colors, clock face, per-stage palettes (Arena/Obby/Royale), game and status colors, sky/atmosphere per hour. Marked "Placeholder stage palettes; swap freely once the art style is decided."
- `src/client/Presentation.luau`: placeholder grandfather-clock cutscene, lighting/atmosphere tween per round, Demon Time camera and sound sting.
- Style props and weapons are simple SmoothPlastic parts attached to the player's own avatar.

### Open art decisions (research, then Jon + Francis discussion)

1. Overall rendering/mesh style (low-poly, stylized, realistic) and materials.
2. Movement Styles: "Should the movement abilities come in the form of shoes? Suits? Characters?" (doc).
3. Character/avatar rigs: R6 vs R15, and whether to restyle avatars or keep them as-is (today Styles and Weapons attach to the player's own avatar).
4. Stage themes for ARENA, OBBY and ROYALE, plus the Dusk Plaza lobby.
5. UI/HUD look, fonts, and the grandfather-clock art.
6. VFX and animation direction for rolls, swings, debuffs, ring-outs, the trap door and ROYALE crumble.
7. Mood boards and reference games (none in the doc yet; the only image is an M1 playtest screenshot).

### Decoupling rule

Until the direction is locked, all colors, materials and visual assets stay data-driven in `src/shared/Config/Theme.luau` (and asset ids in config), so the art pass swaps looks without touching gameplay code.
