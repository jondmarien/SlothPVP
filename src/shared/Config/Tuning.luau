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
		waveInterval = 0.1,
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
	},

	Arena = {
		radius = 60,
		-- Keep the hole and outer fall clear of a template baseplate.
		center = Vector3.new(2048, 0, 0),
		edgeInset = 5,
		startOffset = 32,
		spawnHeight = 5,
		segments = 64,
		-- TODO(Francis): Does 60% mean width (radius 36) or area (radius ~46.5)? Keep 14 for now.
		trapDoorRadius = 14,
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
	},
}

for _, section in Tuning do
	table.freeze(section)
end
return table.freeze(Tuning)
