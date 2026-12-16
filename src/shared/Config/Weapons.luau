--!strict
-- Weapons. Attacks only knock back; there is no health and nobody dies from a hit.
-- Tiers come from the design doc; numbers live in Config.Tuning.

local Tuning = require(script.Parent.Tuning)

-- The undefined "Taser" from the design doc is intentionally omitted for Milestone 1.
export type WeaponId = "StopSign" | "FeatherDuster" | "Cymbals" | "BoxFan" | "Hose"

export type WeaponDefinition = {
	id: WeaponId,
	displayName: string,
	reach: Tuning.ReachTier,
	arc: Tuning.ArcTier,
	weight: Tuning.WeightTier,
	power: Tuning.PowerTier,
	description: string,
	-- Weapon-specific overrides (nil = use the Weight tier defaults from Tuning.Weapon).
	windupSeconds: number?,
	reloadSeconds: number?,
	lingerSeconds: number?,
	killsMomentum: boolean?,
}

local Weapons: { [WeaponId]: WeaponDefinition } = {
	StopSign = {
		id = "StopSign",
		displayName = "Stop Sign",
		reach = "High",
		arc = "Narrow",
		weight = "High",
		power = "Medium",
		description = "Lengthy polearm with a tiny arc; rewards landing a precise hit with the tip.",
	},
	FeatherDuster = {
		id = "FeatherDuster",
		displayName = "Feather Duster",
		reach = "High",
		arc = "Narrow",
		weight = "Medium",
		power = "Low",
		description = "Slender polearm with barely any knockback; reduces the enemy's momentum.",
		killsMomentum = true,
	},
	Cymbals = {
		id = "Cymbals",
		displayName = "Cymbals",
		reach = "Medium",
		arc = "Half",
		weight = "Low",
		power = "Low",
		description = "180-degree clap; a soundwave at the centre lingers as a disjointed hitbox.",
		lingerSeconds = 0.5,
	},
	BoxFan = {
		id = "BoxFan",
		displayName = "Box Fan",
		reach = "Low",
		arc = "Wide",
		weight = "Medium",
		power = "High",
		description = "Short reach compensated by a high-knockback gust of wind.",
	},
	Hose = {
		id = "Hose",
		displayName = "Hose",
		reach = "Medium",
		arc = "Decent",
		weight = "High",
		power = "High",
		description = "Fires all at once after a 1s windup, then a painfully slow reload.",
		windupSeconds = 1,
		reloadSeconds = 2.5,
	},
}

-- TODO: weapon models welded to the avatar and swing animations.

return table.freeze(Weapons)
