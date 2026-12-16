--!strict
-- The one place where the design doc's relative tiers (Low / Medium / High / Long) become numbers.
-- Styles, Weapons and Modes reference tiers; gameplay code reads the numbers from here.
-- All values are Milestone 1 starting defaults and are meant to be tuned during playtests.

export type SpeedTier = "Low" | "Medium" | "High"
export type RollTier = "Low" | "Medium" | "Long"
export type StaminaTier = "Low" | "Medium" | "High"
export type ReachTier = "Low" | "Medium" | "High"
export type ArcTier = "Narrow" | "Decent" | "Wide" | "Half"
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
	},

	Stamina = {
		max = 100,
		-- Stamina drained per second while moving. "High stamina" Styles drain slowest.
		drainPerSecond = table.freeze({ Low = 25, Medium = 17, High = 12 } :: { [StaminaTier]: number }),
		-- Every Style refills 0 -> 100 in the same time while standing still.
		stillRefillSeconds = 2.5,
		-- Moving never refills stamina (auto-sprint). Reserved for later tuning.
		movingRefillPerSecond = 0,
	},

	Roll = {
		-- Distance covered by a roll, in studs.
		distance = table.freeze({ Low = 10, Medium = 16, Long = 24 } :: { [RollTier]: number }),
		-- Roll duration in seconds (distance / duration = roll speed).
		duration = table.freeze({ Low = 0.35, Medium = 0.45, Long = 0.7 } :: { [RollTier]: number }),
		cooldown = 0.6,
	},

	Weapon = {
		-- Hitbox length in front of the attacker, in studs.
		reach = table.freeze({ Low = 5, Medium = 8, High = 12 } :: { [ReachTier]: number }),
		-- Full swing arc in degrees.
		arcDegrees = table.freeze({ Narrow = 40, Decent = 80, Wide = 130, Half = 180 } :: { [ArcTier]: number }),
		-- Seconds from swing start until the hitbox is checked (startup).
		startup = table.freeze({ Low = 0.12, Medium = 0.22, High = 0.35 } :: { [WeightTier]: number }),
		-- Seconds after a swing before the next one can start (recovery + cooldown).
		cooldown = table.freeze({ Low = 0.45, Medium = 0.75, High = 1.2 } :: { [WeightTier]: number }),
		-- Knockback: horizontal launch speed (studs/s) and upward boost (studs/s).
		knockbackSpeed = table.freeze({ Low = 30, Medium = 55, High = 85 } :: { [PowerTier]: number }),
		knockbackUp = table.freeze({ Low = 6, Medium = 12, High = 20 } :: { [PowerTier]: number }),
		-- How long the victim's movement controller blends toward the knockback velocity.
		knockbackDuration = 0.35,
	},

	Match = {
		rounds = 6,
		roundSeconds = 60,
		firstDemonTimeRound = 4,
		-- ClockTime per round: 6 PM, 7 PM, 8 PM, 9 PM (Demon Time), 10 PM, 11 PM; ends at 12 AM (midnight = 0).
		clockTimes = table.freeze({ 18, 19, 20, 21, 22, 23 }),
		endClockTime = 0,
		atmosphereTweenSeconds = 4,
		-- Ring-out: respawn at the opposite edge, immobile for this long.
		ringOutImmobileSeconds = 2,
		ringOutY = -20, -- root Y below this counts as a ring-out
	},

	Arena = {
		radius = 60,
		trapDoorRadius = 14,
		-- Trap door cycle: telegraph warning, then open, then closed.
		trapDoorCycleSeconds = 12,
		trapDoorTelegraphSeconds = 2,
		trapDoorOpenSeconds = 3,
	},

	Greed = {
		maxApples = 2,
		appleArmSeconds = 1, -- apple animates for 1s before it can be picked up
		appleSpawnInterval = 2,
		applePickupRadius = 4,
	},
}

-- TODO: tune these numbers from playtests; keep every tunable here rather than hard-coding in services.

return table.freeze(Tuning)
