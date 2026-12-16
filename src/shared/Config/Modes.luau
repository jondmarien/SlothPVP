--!strict
-- Sin modes, the stage each is played on, and match format data.
-- Milestone 1 only plays Greed on the Arena; the rest are listed for later milestones.

export type ModeId = "Greed" | "Lust" | "Wrath"
export type DemonVariantId = "Gluttony" | "Envy" | "Pride"
export type StageId = "Arena" | "Obby" | "Royale"

export type ModeDefinition = {
	id: ModeId,
	displayName: string,
	demonVariant: DemonVariantId,
	stage: StageId,
	description: string,
}

local Modes = {
	Greed = {
		id = "Greed",
		displayName = "Greed",
		demonVariant = "Gluttony",
		stage = "Arena",
		description = "Collect the most apples. Apples arm 1s after dropping; at most 2 on screen.",
	} :: ModeDefinition,
	Lust = {
		id = "Lust",
		displayName = "Lust",
		demonVariant = "Envy",
		stage = "Obby",
		description = "Lovestruck tags Satisfied to swap roles. (Later milestone.)",
	} :: ModeDefinition,
	Wrath = {
		id = "Wrath",
		displayName = "Wrath",
		demonVariant = "Pride",
		stage = "Royale",
		description = "Survive bullet-hell debuffs on a shrinking stage. (Later milestone.)",
	} :: ModeDefinition,
}

-- TODO: round-1 random mode and loser-picks selection rules (Milestone 2).

return table.freeze(Modes)
