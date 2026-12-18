--!strict
-- The six Sin games, the stage each is played on, and the base <-> Demon Time pairing.
-- Rounds 1-3 play a base game; rounds 4-6 (Demon Time) play the paired variant on the same stage.

export type BaseId = "Greed" | "Lust" | "Wrath"
export type VariantId = "Gluttony" | "Envy" | "Pride"
export type GameId = BaseId | VariantId
export type StageId = "Arena" | "Obby" | "Royale"

export type GameDefinition = {
	id: GameId,
	base: BaseId,
	variant: VariantId,
	demonTime: boolean,
	displayName: string,
	stage: StageId,
	description: string,
}

local function define(id: GameId, base: BaseId, variant: VariantId, stage: StageId, description: string): GameDefinition
	return table.freeze({
		id = id,
		base = base,
		variant = variant,
		demonTime = id == variant,
		displayName = string.upper(id),
		stage = stage,
		description = description,
	})
end

local games: { [GameId]: GameDefinition } = {
	Greed = define(
		"Greed",
		"Greed",
		"Gluttony",
		"Arena",
		"Collect the most apples. Apples drop for 1 s, then stay until eaten; at most 2 on stage."
	),
	Gluttony = define(
		"Gluttony",
		"Greed",
		"Gluttony",
		"Arena",
		"Greed, but every 2 apples makes you fatter: slightly slower, a bigger hitbox. A hit makes you throw up."
	),
	Lust = define("Lust", "Lust", "Envy", "Obby", "Lovestruck tags Satisfied to swap roles. Most time Satisfied wins."),
	Envy = define(
		"Envy",
		"Lust",
		"Envy",
		"Obby",
		"Lust, plus auras: Enraged (double stamina regen) and Spiteful (half swing cooldown)."
	),
	Wrath = define(
		"Wrath",
		"Wrath",
		"Pride",
		"Royale",
		"Dodge Oil, Glue and Shock bolts on a crumbling stage. Falling off costs a point."
	),
	Pride = define("Pride", "Wrath", "Pride", "Royale", "Wrath, but whoever leads by 2+ points cannot sprint."),
}

return table.freeze({
	games = table.freeze(games),
	-- Base games in a fixed order, so random picks and pick menus are deterministic for a given seed.
	bases = table.freeze({ "Greed", "Lust", "Wrath" } :: { BaseId }),
})
