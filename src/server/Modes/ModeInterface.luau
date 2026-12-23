--!strict
-- Shared interface every Sin mode ModuleScript implements, so MatchManager can run any mode the same way.
-- The game id (and so the Demon Time variant) comes from Config.Modes; MatchManager never branches on it.

export type Fighter = Player | Model -- a player, or the practice bot's rig

-- What a stage builder returns. Stage.luau owns the lifecycle; modes and MatchManager only use this.
export type StageApi = {
	id: string,
	model: Model,
	center: Vector3,
	radius: number,
	obstacles: boolean, -- true when the bot needs pathfinding
	reset: () -> (), -- restore the stage between rounds
	tick: (elapsed: number) -> string, -- hazard state for the HUD: "CLOSED", "WARNING" or "OPEN"
	setHour: (index: number) -> (),
	spawn: (index: number) -> CFrame, -- round start pose for fighter 1 or 2
	edge: (dir: Vector3) -> CFrame, -- a safe pose on the edge in direction `dir`, facing the centre
	respawn: (from: Vector3) -> CFrame, -- ring-out respawn: the polar opposite edge
	isOut: (pos: Vector3) -> boolean, -- extra ring-out test beyond falling (crumbled rings)
	safeRadius: () -> number, -- radius the bot should stay inside
	blocked: (pos: Vector3) -> boolean, -- a hazard the bot should route around (open trap door)
}

-- Geometry helpers Stage.luau hands to each stage builder.
export type StageKit = {
	model: (name: string) -> Model,
	block: (parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, glow: boolean?) -> Part,
	disk: (parent: Instance, name: string, r: number, h: number, pos: Vector3, color: Color3, glow: boolean?) -> Part,
	-- One tangential plank of ring segment i between `inner` and `outer` radii.
	plank: (
		parent: Instance,
		name: string,
		i: number,
		inner: number,
		outer: number,
		top: number,
		h: number,
		color: Color3,
		glow: boolean?
	) -> Part,
	-- A copy of a hero mesh model from ServerStorage.HeroMeshes, its pivot placed at `cf`.
	hero: (name: string, parent: Instance, cf: CFrame) -> Model,
	-- An optional dressing model from ServerStorage.StageMeshes at `cf`, or nil while it is not imported.
	prop: (name: string, parent: Instance, cf: CFrame) -> Model?,
	-- A pose `distance` from the centre in direction `dir`, at spawn height, facing the centre.
	pose: (dir: Vector3, distance: number) -> CFrame,
	-- Sets a Theme material while keeping SmoothPlastic physics, so a reskin never changes movement feel.
	dress: (part: BasePart, material: Enum.Material) -> BasePart,
	-- Pure set dressing: no collision, queries or touches, so it never affects gameplay.
	decor: (part: BasePart) -> BasePart,
}

-- Hints for the practice bot. goal = move toward, flee = move away from, dodge = threats to sidestep.
export type BotHint = { goal: Vector3?, flee: Vector3?, dodge: { Vector3 }?, attack: boolean }

export type ModeContext = {
	isDemonTime: boolean,
	stage: StageApi,
	fighters: { Fighter },
	-- Move a fighter (respawn rules) and freeze it for `lock` seconds; used for Lust's tag blowback.
	place: (fighter: Fighter, pose: CFrame, lock: number) -> (),
	-- Set the round clock to `seconds` remaining (Lust's final-stretch reset).
	resetClock: (seconds: number) -> (),
	remaining: () -> number,
}

export type Mode = {
	id: string,
	Init: (self: Mode, context: ModeContext) -> (),
	Start: (self: Mode) -> (),
	Tick: (self: Mode, now: number) -> (),
	OnHit: (self: Mode, attacker: Fighter, target: Fighter) -> (),
	OnRingOut: (self: Mode, fighter: Fighter) -> (),
	GetScores: (self: Mode) -> { [Fighter]: number },
	Winner: (self: Mode) -> Fighter?, -- nil for a drawn round
	Advise: (self: Mode, fighter: Fighter) -> BotHint,
	End: (self: Mode) -> (), -- must disconnect every connection and destroy every instance the mode created
}

local Interface = {}

function Interface.root(f: Fighter): BasePart?
	local c = if f:IsA("Player") then f.Character else f
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Playing and not frozen (by a ring-out respawn or a tag).
function Interface.active(r: BasePart?, now: number): boolean
	return r ~= nil and r:GetAttribute("Playing") == true and now >= (r:GetAttribute("LockUntil") or 0)
end

function Interface.protected(r: BasePart, now: number): boolean
	return now < (r:GetAttribute("InvulnerableUntil") or 0)
end

-- Highest score wins; equal scores are a drawn round.
function Interface.highest(fighters: { Fighter }, scores: { [Fighter]: number }): Fighter?
	local a, b = fighters[1], fighters[2]
	if not a or not b or scores[a] == scores[b] then
		return nil
	end
	return if scores[a] > scores[b] then a else b
end

return Interface
