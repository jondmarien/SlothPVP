--!strict
-- Weapons. Attacks only knock back; there is no health and nobody dies from a hit.
-- Tiers come from the design doc; numbers live in Config.Tuning.

local Tuning = require(script.Parent.Tuning)

-- Six Weapons from design doc v2. Reach sets hitbox length and arc width, weight sets swing timing,
-- power sets knockback. Scissors is the thin slice: medium reach, but a narrow arc.
export type WeaponId = "StopSign" | "FeatherDuster" | "Scissors" | "Cymbals" | "BoxFan" | "Hose"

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
	Scissors = {
		id = "Scissors",
		displayName = "Scissors",
		reach = "Medium",
		-- Passable length, but only a thin slice: the narrowest arc of any weapon.
		arc = "Slice",
		weight = "Low",
		power = "Low",
		description = "Giant two-handed scissors; passable length and a thin slice with low knockback.",
	},
	Cymbals = {
		id = "Cymbals",
		displayName = "Cymbals",
		reach = "Low",
		arc = "Half",
		weight = "Low",
		power = "Medium",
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
		description = "A decent cone that fires all at once, after a 1s windup and a painfully slow downtime.",
		windupSeconds = 1,
		reloadSeconds = 2.5,
	},
}

for _, definition in Weapons do
	table.freeze(definition)
end

return table.freeze(Weapons)
