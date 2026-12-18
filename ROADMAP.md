# SlothPVP — Project Roadmap

*Project-level milestone overview (M1–M6). Last updated Dec 17, 2026. Detailed rules live in `README.md` and Francis's design doc.*

## Milestones

| Milestone | Status | Scope |
| --- | --- | --- |
| **M1** | **Done** (merged in PR #5, plus PR #6 HUD fixes) | One ARENA stage, Greed, six rounds, practice bot, six Styles and six Weapons, movement A/B toggle, Dusk Plaza lobby. |
| **M2** | **Built on `feat/m2-modes-stages`**, PR to `main` open for review | OBBY and ROYALE stages, Lust, Wrath and the Demon Time variants (Gluttony, Envy, Pride), loser-picks, the Sloth results screen, grandfather-clock cutscenes and title cards, forfeit and AFK handling. 1v1 only. |
| **M3** | **Next** | 1v1 matchmaking (queues, skill buckets, backfill), AFK queue lock-out. 2v2 is dropped; a later 3v3 would be nine staggered 1v1 rounds with losing-team voting. |
| **M4** | Planned | Replayability: persistent player data (DataStores), the Sins currency, quests, cosmetics, Repentance, Quickplay and Ranked. Every player starts with all Styles and Weapons unlocked. |
| **M5** | Planned | Competitive integrity and seasons. |
| **M6** | Planned | Live operations, **Hubris mode** and other extra modes, and optional Robux cosmetics or passes **only with Jon's explicit approval**. |

## Decisions

- **Francis (Dec 17, 2026):** ARENA trap door spans 60% of the stage diameter (radius 36 on the radius-60 stage). ROYALE: ring-outs respawn on the edge of what remains; the outer 60% of the diameter crumbles, shrinking the playable radius from 60 to 24. Both provisional until playtesting.
- **Hubris mode Robux subscription pass — Decided (Jon, 2026-12-17):** the Robux subscription pass for Hubris mode does **not** clash with the "never sell queue or ranked access" guardrail.
  - **Still to decide for Hubris:** the Hubris **debuff design**, the **pass price**, and the **Sins access duration**.

## Monetization research — Jon's stance (2026-12-17)

- Jon is **not against pay-to-win in principle** if it's what makes money on Roblox, but he does **not** want the game to feel **purely pay-to-win**.
- **When M6 work starts**, the agent should research current Roblox best practices: which subscription and monetization models are most popular right now, which bring the most players and revenue, and how to get the most out of the Roblox subscription system. Starting point: `monetization-research-2026-12-17.md`.
- **Whether to lean pay-to-win is something Jon will discuss with Francis before any implementation.**
- **Research and notes only — do not implement anything**, change monetization settings, or spend Robux without Jon's explicit OK.
