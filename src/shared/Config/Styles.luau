--!strict
-- Movement Styles. A Style is worn on the player's own Roblox avatar (props, animations, roll VFX),
-- never replacing the avatar. Tiers come from the design doc; numbers live in Config.Tuning.

local Tuning = require(script.Parent.Tuning)

export type StyleId = "Unicycle" | "Hedgehog" | "Astronaut" | "Wizard" | "Zombie" | "Caveman"

export type RollKind = "BarrelRoll" | "SpinDash" | "LowGravityRoll" | "ArcaneShift" | "ErraticLunge" | "ShortRoll"

export type StyleDefinition = {
	id: StyleId,
	displayName: string,
	speed: Tuning.SpeedTier,
	roll: Tuning.RollTier,
	stamina: Tuning.StaminaTier,
	rollKind: RollKind,
	rollDescription: string,
}

local Styles: { [StyleId]: StyleDefinition } = {
	Unicycle = {
		id = "Unicycle",
		displayName = "Unicycle",
		speed = "High",
		roll = "Low",
		stamina = "Medium",
		rollKind = "BarrelRoll",
		rollDescription = "Short barrel roll.",
	},
	Hedgehog = {
		id = "Hedgehog",
		displayName = "Hedgehog",
		speed = "High",
		roll = "Medium",
		stamina = "Low",
		rollKind = "SpinDash",
		rollDescription = "Sonic-style spin dash.",
	},
	Astronaut = {
		id = "Astronaut",
		displayName = "Astronaut",
		speed = "Low",
		roll = "Long",
		stamina = "Medium",
		rollKind = "LowGravityRoll",
		rollDescription = "Low-gravity roll that covers a lot of distance, faster than running.",
	},
	Wizard = {
		id = "Wizard",
		displayName = "Wizard",
		speed = "Medium",
		roll = "Long",
		stamina = "Low",
		rollKind = "ArcaneShift",
		rollDescription = "Arcane teleport-shift.",
	},
	Zombie = {
		id = "Zombie",
		displayName = "Zombie",
		speed = "Low",
		roll = "Medium",
		stamina = "High",
		rollKind = "ErraticLunge",
		rollDescription = "Stumbles forward erratically in bloodthirst.",
	},
	Caveman = {
		id = "Caveman",
		displayName = "Caveman",
		speed = "Medium",
		roll = "Low",
		stamina = "High",
		rollKind = "ShortRoll",
		rollDescription = "Short plain roll.",
	},
}

-- TODO: Style props/animations/roll VFX asset ids (cosmetic unlocks via Sin Tokens come in a later milestone).

return table.freeze(Styles)
