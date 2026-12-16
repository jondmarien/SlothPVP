# M1 networking checkpoint

Use Server Authority. Keep the original avatar. Classic Movement (CCL) is the player target. Studio can opt into High-Fidelity separately. Leave this choice in Avatar Settings. The generated local file requested LuaCharacterController but Studio did not provision a ControllerManager. For standalone testing and the NPC, the same shared simulation can drive planar constraints without a controller. No script selects Legacy Humanoid. No custom ability beta is required.

On the disposable codex/m1-authority-spike branch I built a separate place with server authority and its prerequisites enabled. A shared 60 Hz simulation cloned the scaffold input context per player, read actions and ran a box query and impulse against the test character. With 75 ms network delay in each direction, Studio reported 152–155 ms RTT. Client and server agreed on the Q timestamp, the primary mouse action found 20 character parts, and a client-only WalkSpeed of 99 and X velocity of 120 reverted to 16 and the server position. Network simulation was restored to zero. The generated character had no ControllerManager.

This was a short solo feasibility test. A second human victim, deliberate suppression of a received hit, sustained misprediction behaviour and High-Fidelity feel remain separate checks. The isolated place emitted an unrelated avatar asset warning for 203785492 before gameplay was installed.

Use the engine's player input stream instead of SwingRequest, RollRequest and KnockbackImpulse. Keep LoadoutSelect as the only client request. RoundState is reliable. SyncStats carries expendable HUD snapshots. VoteMode has no listener. Simulation writes gameplay attributes on the root and uses time() for cooldowns. PostSimulation owns presentation, lifecycle and cleanup.

For Studio sync, save a backup first, set Workspace AuthorityMode to Server, and select Avatar Settings → Movement → Motion System → Classic Movement. Only connect this project on port 34873. Check that the sync preview is for SlothPVP before accepting.

References
- [Server authority](https://create.roblox.com/docs/projects/server-authority)
- [Character controllers](https://create.roblox.com/docs/characters/character-controller-library/quick-start)
- [Input Action System](https://create.roblox.com/docs/input/input-action-system)

## M1 verification

- The isolated build completed six 60-second rounds against the practice bot. The lobby clock returned to 18, the trap closed, and no bot or apple remained. The final result and exact midnight frame were not sampled.
- In the synced experience, Studio provided a ControllerManager with the legacy state machine off. Caveman reached 20 studs/s and exhausted speed was 14. Round four showed Demon Time at 21. The [screenshot](m1-playtest.png) was taken during the transition. A follow-up test measured a stationary Q roll at 10.06 studs. Shift no longer stacks another sprint multiplier.
- The local test place accepted every style and weapon, rejected bad IDs, wrong types and mid-round requests, and respawned the player across the arena after falling through the open trap. The separate simulation test checks stamina, controller handoff, attack timing, reach, rear misses, impulse and wave deduplication.
- Studio logged an asset type mismatch for 203785492 in the spike and both playtest environments. No M1 script warnings or errors appeared in the final runs. The synced place has an additional Shared folder and extra remotes. SlothModules resolves the ModuleScript by class and leaves those instances intact.
- A two-client duel at latency, gamepad and touch layouts, and subjective audio and movement feel still need testing. High-Fidelity is optional and untested.
