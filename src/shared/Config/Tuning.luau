--!strict
-- The one place where the design doc's relative tiers (Low / Medium / High / Long) become numbers.
-- Styles, Weapons and Modes reference tiers; gameplay code reads the numbers from here.
-- All values are Milestone 1 starting defaults and are meant to be tuned during playtests.

export type SpeedTier = "Low" | "Medium" | "High"
export type RollTier = "Low" | "Medium" | "Long"
export type StaminaTier = "Low" | "Medium" | "High"
export type ReachTier = "Low" | "Medium" | "High"
export type ArcTier = "Slice" | "Narrow" | "Decent" | "Wide" | "Half"
export type WeightTier = "Low" | "Medium" | "High"
export type PowerTier = "Low" | "Medium" | "High"

local Tuning = {
	Movement = {
		-- Top speed in studs/s while sprinting with stamina.
		speed = table.freeze({ Low = 16, Medium = 20, High = 24 } :: { [SpeedTier]: number }),
		-- Out-of-stamina speed multiplier (doc: 70%).
		exhaustedSpeedMultiplier = 0.7,
		-- Acceleration / deceleration toward the target velocity, in studs/s^2 (juking feel).
		acceleration = 90,
		deceleration = 120,
		-- How fast the character turns to face its move direction, in degrees/s (turn inertia).
		turnSpeedDegrees = 540,
		-- A/B toggle for the juking feel. true = acceleration, deceleration and turn speed apply (the
		-- default). false = movement snaps instantly to the target velocity and facing. Flip it here, or
		-- at runtime with Workspace:SetAttribute("JukeInertia", false); the attribute is replicated, so
		-- the server and every client resolve the same value.
		jukeInertia = true,
		jukeInertiaAttribute = "JukeInertia",
		-- Turn rate used instead of turnSpeedDegrees while jukeInertia is off. Rigid facing does not use
		-- it, but the Character Controller Library does; at 60 Hz this turns 600 degrees per frame, so
		-- facing lands in a single step.
		snapTurnSpeedDegrees = 36000,
		-- Character Controller Library abilities SlothPVP does not use. Their default bindings collide with
		-- Roll and Attack (gamepad B Crouch / X Grab, keyboard Q Drop / LMB Trigger) and their hints cover
		-- the stamina bar, so they are removed from every character. Sprint is automatic.
		unusedAbilities = table.freeze({
			"Sprinting",
			"Crouching",
			"Grab",
			"TriggerHeld",
			"Throw",
			"OrientHeld",
			"PositionHeld",
			"Manipulate",
			"PlanGrab",
			"Hold",
		}),
	},

	Stamina = {
		max = 100,
		-- Stamina drained per second while moving. "High stamina" Styles drain slowest.
		drainPerSecond = table.freeze({ Low = 25, Medium = 17, High = 12 } :: { [StaminaTier]: number }),
		-- Every Style refills 0 -> 100 in the same time while standing still.
		refillDelaySeconds = 0.5,
		stillRefillSeconds = 1.0,
		-- Moving never refills stamina (auto-sprint). Reserved for later tuning.
		movingRefillPerSecond = 0,
	},

	Roll = {
		-- Distance covered by a roll, in studs.
		distance = table.freeze({ Low = 10, Medium = 16, Long = 24 } :: { [RollTier]: number }),
		-- Roll duration in seconds (distance / duration = roll speed).
		duration = table.freeze({ Low = 0.35, Medium = 0.45, Long = 0.7 } :: { [RollTier]: number }),
		cooldown = 0.6,
		wizardDuration = 0.32,
		wobble = 0.24,
		floatSpeed = 12,
	},

	Weapon = {
		-- Hitbox length in front of the attacker, in studs.
		reach = table.freeze({ Low = 5, Medium = 8, High = 12 } :: { [ReachTier]: number }),
		-- Full swing arc in degrees. Slice is the thin cut Scissors makes.
		arcDegrees = table.freeze({ Slice = 24, Narrow = 40, Decent = 80, Wide = 130, Half = 180 } :: {
			[ArcTier]: number,
		}),
		-- Seconds from swing start until the hitbox is checked (startup).
		startup = table.freeze({ Low = 0.12, Medium = 0.22, High = 0.35 } :: { [WeightTier]: number }),
		-- Seconds after a swing before the next one can start (recovery + cooldown).
		cooldown = table.freeze({ Low = 0.45, Medium = 0.75, High = 1.2 } :: { [WeightTier]: number }),
		-- Knockback: horizontal launch speed (studs/s) and upward boost (studs/s).
		knockbackSpeed = table.freeze({ Low = 30, Medium = 55, High = 85 } :: { [PowerTier]: number }),
		knockbackUp = table.freeze({ Low = 6, Medium = 12, High = 20 } :: { [PowerTier]: number }),
		-- How long the victim's movement controller blends toward the knockback velocity.
		knockbackDuration = 0.35,
		-- TODO(Francis): Confirm the full soundwave angle. The direct clap stays at 180 degrees.
		cymbalsConeDegrees = 90,
		carry = 0.18,
	},

	Match = {
		rounds = 6,
		intermission = 5,
		standSeconds = 1.5,
		padRadius = 6,
		snapshotSeconds = 0.1,
		loadoutCooldown = 0.25,
		lobby = Vector3.new(0, 7, 10),
		plazaHeight = 3,
		roundSeconds = 60,
		firstDemonTimeRound = 4,
		-- ClockTime per round: 6 PM Dusk, 7 PM, 8 PM, 9 PM (Demon time), 10 PM, 11 PM.
		clockTimes = table.freeze({ 18, 19, 20, 21, 22, 23 }),
		-- 12 AM. Only shown when the match is tied after six rounds and Sloth decides it; otherwise the
		-- clock stops at the final round's hour (11 PM).
		endClockTime = 0,
		atmosphereTweenSeconds = 4,
		-- Both timers start on respawn. Movement returns before protection ends.
		ringOutImmobileSeconds = 1,
		ringOutInvulnSeconds = 2,
		ringOutY = -20, -- root Y below this counts as a ring-out
		-- TODO(Francis): provisional. The grandfather-clock cutscene plays before each round, outside the
		-- 60 s round timer. Rounds 2, 3, 5 and 6 show "ROUND n" (the doc names only 1, 4 and Midnight).
		cutsceneSeconds = 1.5,
		-- Final result screen (and the Midnight cutscene before a Sloth result plays inside it).
		resultSeconds = 10,
	},

	-- Loser picks the next game between rounds.
	Pick = {
		seconds = 8,
		-- Server-side rate limit per player for PickGame requests.
		requestCooldown = 0.2,
	},

	-- TODO(Francis): provisional. Forfeit is offered between rounds only (never mid-round).
	Forfeit = {
		lossStreak = 3,
		requestCooldown = 0.5,
	},

	-- TODO(Francis): provisional. A round counts as idle when the player sent no move, roll or jump input.
	AFK = {
		idleRounds = 2,
		-- Termination at or before this round ends the match with no result; later it is an AFK loss.
		noResultThroughRound = 2,
		moveThreshold = 0.05,
	},

	Arena = {
		radius = 60,
		-- Keep the hole and outer fall clear of a template baseplate.
		center = Vector3.new(2048, 0, 0),
		edgeInset = 5,
		startOffset = 32,
		spawnHeight = 5,
		segments = 64,
		-- 60% of the stage diameter leaves a 24-stud-wide outer ring.
		trapDoorRadius = 36,
		-- Trap door cycle: telegraph warning, then open, then closed.
		trapDoorCycleSeconds = 12,
		trapDoorTelegraphSeconds = 2,
		trapDoorOpenSeconds = 3,
	},

	Bot = {
		style = "Hedgehog",
		weapon = "Cymbals",
		rollDistance = 24,
		clearance = 6,
		contestRadius = 14,
		recovery = 0.7,
		decisionInterval = 0.1,
		repathDistance = 5,
	},
	Greed = {
		dropHeight = 35,
		maxApples = 2,
		appleArmSeconds = 1, -- apple animates for 1s before it can be picked up
		appleSpawnInterval = 2,
		applePickupRadius = 4,
	},

	Lust = {
		-- No tag for this long and Lovestruck auto-swaps to the other player.
		autoSwapSeconds = 15,
		-- A tag in the final stretch resets the round clock independently of auto-swap.
		finalStretchSeconds = 10,
		finalResetSeconds = 18,
		-- The tagged player is blown to the edge and frozen for this long.
		tagImmobileSeconds = 2,
		-- Demon Time ENVY: Satisfied gives the opponent Enraged (double stamina regen), Lovestruck gives
		-- the opponent Spiteful (half weapon cooldown).
		enragedStaminaMultiplier = 2,
		spitefulCooldownMultiplier = 0.5,
		-- Root-to-root distance that counts as direct contact for a tag.
		tagRadius = 4.5,
	},

	-- Fat stages, in order. Per stage: slight speed loss, moderate hitbox (and collision body) growth.
	Gluttony = {
		applesPerStage = 2,
		stages = table.freeze({
			table.freeze({ speed = 0.95, hitbox = 1.25 }),
			table.freeze({ speed = 0.9, hitbox = 1.5 }),
			table.freeze({ speed = 0.85, hitbox = 1.75 }),
		}),
		-- Unscaled half-width and height of the collidable fat body welded around the root.
		bodyRadius = 1.5,
		bodyHeight = 2.4,
	},

	-- Jungle gym on the OBBY: data-driven pieces placed by angle (degrees) and distance from the centre.
	-- Keep every piece inside radius 48 so the edge stays clear for respawns and Lust blowback.
	Obby = {
		pieces = table.freeze({
			table.freeze({ kind = "Platform", angle = 0, distance = 0, size = Vector3.new(12, 3, 12) }),
			table.freeze({ kind = "Ramp", angle = 0, distance = 10, size = Vector3.new(8, 3, 8) }),
			table.freeze({ kind = "Ramp", angle = 180, distance = 10, size = Vector3.new(8, 3, 8) }),
			table.freeze({ kind = "Wall", angle = 45, distance = 22, size = Vector3.new(14, 8, 2) }),
			table.freeze({ kind = "Wall", angle = 135, distance = 22, size = Vector3.new(14, 8, 2) }),
			table.freeze({ kind = "Wall", angle = 225, distance = 22, size = Vector3.new(14, 8, 2) }),
			table.freeze({ kind = "Wall", angle = 315, distance = 22, size = Vector3.new(14, 8, 2) }),
			table.freeze({ kind = "Pillar", angle = 0, distance = 38, size = Vector3.new(4, 10, 4) }),
			table.freeze({ kind = "Pillar", angle = 30, distance = 42, size = Vector3.new(4, 10, 4) }),
			table.freeze({ kind = "Pillar", angle = 150, distance = 42, size = Vector3.new(4, 10, 4) }),
			table.freeze({ kind = "Pillar", angle = 180, distance = 38, size = Vector3.new(4, 10, 4) }),
			table.freeze({ kind = "Pillar", angle = 210, distance = 42, size = Vector3.new(4, 10, 4) }),
			table.freeze({ kind = "Pillar", angle = 330, distance = 42, size = Vector3.new(4, 10, 4) }),
			table.freeze({ kind = "Wall", angle = 0, distance = 30, size = Vector3.new(2, 3, 10) }),
			table.freeze({ kind = "Wall", angle = 180, distance = 30, size = Vector3.new(2, 3, 10) }),
		}),
	},

	-- TODO(Francis): provisional crumble cadence. The outer 60% of the diameter crumbles in rings, outside
	-- in, so the playable radius goes from 60 to 24 by round end. Ring i (1 = outermost) crumbles at
	-- firstCrumbleSeconds + (i - 1) * crumbleIntervalSeconds, after telegraphSeconds of warning.
	Royale = {
		endRadius = 24,
		ringCount = 6,
		firstCrumbleSeconds = 12,
		crumbleIntervalSeconds = 9,
		telegraphSeconds = 2,
	},

	Wrath = {
		-- TODO(Francis): provisional. The doc only gives -1 per ring-out; +1 per surviving second rewards dodging.
		scorePerSecond = 1,
		ringOutPenalty = 1,
		projectileInterval = 0.7,
		projectileSpeed = 30,
		projectileSize = 2,
		shockSpin = 1.5, -- turns per second the lightning bolt spins in flight; looks only
		projectileHeight = 3,
		projectileSpawnRadius = 66,
		projectileAimSpread = 18,
		hitRadius = 2.5,
		oilSeconds = 3,
		oilSpeedMultiplier = 0.6,
		glueSeconds = 3,
		shockSeconds = 2.5,
	},

	-- TODO(Francis): provisional. "Cannot sprint" caps the leader at 70% speed (the exhausted speed);
	-- the leader may still roll with stamina.
	Pride = {
		leadMargin = 2,
		noSprintSpeedMultiplier = 0.7,
	},
}

for _, section in Tuning do
	table.freeze(section)
end
return table.freeze(Tuning)
