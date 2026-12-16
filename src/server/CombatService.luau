--!strict
-- Server-authoritative knockback combat. Validates Remotes.SwingRequest (weapon, cooldown, round state),
-- checks melee hitboxes with workspace:GetPartBoundsInBox / GetPartBoundsInRadius + OverlapParams
-- (never BasePart.Touched), and sends validated knockback to the victim through Remotes.KnockbackImpulse.

local CombatService = {}

function CombatService.init()
	-- TODO: validate swing requests (types, rate limit, cooldown from Config.Weapons weight, alive/round state).
	-- TODO: resolve arc hitboxes per weapon (Cymbals lingering 0.5s soundwave, Hose 1s windup) with OverlapParams.
	-- TODO: compute knockback from Config.Tuning.Weapon power tiers and notify the victim client.
	-- TODO: anti-exploit checks: server-side speed/teleport sanity checks on player characters.
end

return CombatService
