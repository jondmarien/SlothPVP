--!strict
-- Client-side movement for the local player: custom acceleration and turn inertia for crisp juking
-- (not raw Humanoid.WalkSpeed snapping), auto-sprint stamina drain, 70% speed at 0 stamina,
-- faster refill while standing still, and Style-specific rolls that set stamina to 0.
-- Sends roll requests through Remotes.RollRequest; receives knockback through Remotes.KnockbackImpulse.

-- TODO: read input from the default controls (PC, mobile thumbstick, console) and drive acceleration/turn inertia.
-- TODO: stamina model from Shared.Config.Styles + Shared.Config.Tuning (server sanity-checks speed).
-- TODO: the 6 Style rolls (barrel roll, spin dash, low-gravity roll, arcane shift, erratic lunge, short roll).
-- TODO: apply KnockbackImpulse instantly on this client (this client owns its character's physics).
