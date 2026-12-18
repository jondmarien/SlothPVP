--!strict
-- LUST (Obby): a random player starts Lovestruck, the other Satisfied. Lovestruck tags by direct contact,
-- which swaps roles; the tagged player is blown to the stage edge and frozen for 2 s. 15 s without a tag
-- auto-swaps Lovestruck. A tag in the final 10 s resets the round clock to 18 s. Most time Satisfied
-- wins; a tie goes to whoever holds Satisfied at the end.
-- `auras` turns on ENVY: opponent Satisfied -> you are Enraged; opponent Lovestruck -> you are Spiteful.
local Types = require(script.Parent.ModeInterface)
local Modules = require(game.ReplicatedStorage.SlothModules)
local S, Rules, Sim = Modules.Config, Modules.MatchRules, Modules.Simulation
local L = S.Tuning.Lust
local rng = Random.new()

local Lust = {}
function Lust.new(id: string?, auras: boolean?): Types.Mode
	local context: Types.ModeContext
	local roles: { [Types.Fighter]: string } = {}
	local satisfied: { [Types.Fighter]: number } = {}
	local scores: { [Types.Fighter]: number } = {}
	local lastChange, lastTick = 0, 0
	-- Contact must be direct: a wall or pillar between the fighters blocks the tag.
	local walls = RaycastParams.new()
	local function reachable(a: BasePart, b: BasePart): boolean
		return workspace:Raycast(a.Position, b.Position - a.Position, walls) == nil
	end
	local function other(f: Types.Fighter): Types.Fighter
		return if context.fighters[1] == f then context.fighters[2] else context.fighters[1]
	end
	local function setRole(f: Types.Fighter, role: string)
		roles[f] = role
		local r = Types.root(f)
		if r then
			Sim.effects(r):SetAttribute("Role", role)
		end
	end
	local function swap(lover: Types.Fighter)
		setRole(lover, "Satisfied")
		setRole(other(lover), "Lovestruck")
	end
	local function lovestruck(): Types.Fighter?
		for _, f in context.fighters do
			if roles[f] == "Lovestruck" then
				return f
			end
		end
		return nil
	end
	return {
		id = id or "Lust",
		Init = function(_, ctx)
			context = ctx
			walls.IncludeInstances = { ctx.stage.model }
			local first = ctx.fighters[rng:NextInteger(1, #ctx.fighters)]
			for _, f in ctx.fighters do
				satisfied[f], scores[f] = 0, 0
				setRole(f, if f == first then "Lovestruck" else "Satisfied")
			end
		end,
		Start = function()
			lastChange, lastTick = time(), time()
		end,
		Tick = function(_, now)
			local dt = now - lastTick
			lastTick = now
			for _, f in context.fighters do
				if roles[f] == "Satisfied" then
					satisfied[f] += dt
				end
				scores[f] = math.floor(satisfied[f])
			end
			local lover = lovestruck()
			if lover then
				local target = other(lover)
				local a, b = Types.root(lover), Types.root(target)
				if
					a
					and b
					and Types.active(a, now)
					and Types.active(b, now)
					and not Types.protected(b, now)
					and (a.Position - b.Position).Magnitude <= L.tagRadius
					and reachable(a, b)
				then
					swap(lover)
					-- Blow the tagged player to the edge, away from the tagger.
					local away = b.Position - a.Position
					context.place(target, context.stage.edge(away), L.tagImmobileSeconds)
					Sim.effects(b):SetAttribute("TagAt", now)
					lastChange = now
					local reset = Rules.lustTagClock(context.remaining())
					if reset then
						context.resetClock(reset)
					end
				elseif Rules.lustAutoSwap(now, lastChange) then
					swap(lover)
					lastChange = now
				end
			end
			if auras then
				for _, f in context.fighters do
					local r = Types.root(f)
					if r then
						Sim.effects(r)
							:SetAttribute("Aura", if roles[other(f)] == "Satisfied" then "Enraged" else "Spiteful")
					end
				end
			end
		end,
		OnHit = function() end,
		OnRingOut = function() end,
		GetScores = function()
			return scores
		end,
		Winner = function()
			local a, b = context.fighters[1], context.fighters[2]
			local holder = if roles[a] == "Satisfied" then 1 else 2
			return if Rules.lustWinner(satisfied[a], satisfied[b], holder) == 1 then a else b
		end,
		Advise = function(_, f)
			local r = Types.root(other(f))
			local pos = r and r.Position
			if roles[f] == "Lovestruck" then
				return { goal = pos, attack = false }
			end
			return { flee = pos, attack = true }
		end,
		End = function()
			for _, f in context.fighters do
				local r = Types.root(f)
				if r then
					Sim.clearEffects(r)
				end
			end
			table.clear(roles)
		end,
	}
end
return Lust
