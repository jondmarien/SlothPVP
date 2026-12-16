--!strict
-- Shared interface every Sin mode ModuleScript implements, so MatchManager can run any mode the same way.
-- isDemonTime switches a mode to its overclocked Demon Time variant (Greed -> Gluttony, Lust -> Envy, Wrath -> Pride).

export type Fighter = Player | Model -- a player, or the practice bot's rig

export type ModeContext = {
	isDemonTime: boolean,
	stage: Model,
	fighters: { Fighter },
}

export type Mode = {
	id: string,
	Init: (self: Mode, context: ModeContext) -> (),
	Start: (self: Mode) -> (),
	Tick: (self: Mode, now: number) -> (),
	Nearest: (self: Mode, pos: Vector3) -> Vector3?,
	OnHit: (self: Mode, attacker: Fighter, target: Fighter) -> (),
	OnRingOut: (self: Mode, fighter: Fighter) -> (),
	GetScores: (self: Mode) -> { [Fighter]: number },
	End: (self: Mode) -> (), -- must disconnect every connection and destroy every instance the mode created
}

return {}
