--!strict
-- WRATH (Royale): survive a bullet hell on a crumbling stage. Bolts never kill; they apply debuffs:
-- Oil (slower), Glue (no jump), Shocked (no swing). Score is +1 per second survived (provisional) and -1
-- per ring-out (crumbled rings included). Highest score wins.
-- `pride` turns on PRIDE: whoever leads by Tuning.Pride.leadMargin or more cannot sprint.
-- Bolts are server-owned anchored parts checked by distance each tick, never .Touched.
local Types = require(script.Parent.ModeInterface)
local Props = require(script.Parent.Parent.Props)
local Modules = require(game.ReplicatedStorage.SlothModules)
local S, Rules, Sim = Modules.Config, Modules.MatchRules, Modules.Simulation
local W, A = S.Tuning.Wrath, S.Tuning.Arena
local rng = Random.new()
local KINDS = { "Oil", "Glue", "Shocked" }
local SECONDS = { Oil = W.oilSeconds, Glue = W.glueSeconds, Shocked = W.shockSeconds }
type Bolt = { model: Model, pos: Vector3, vel: Vector3, kind: string, roll: number }

-- The bolt mesh, nose toward -Z, or a neon ball until it is imported. Clients find it by tag for their effects.
local function make(kind: string): Model
	local name = kind .. "Bolt"
	local model = Props.model("ModeMeshes", name)
	if not model then
		local m = Instance.new("Model")
		local p = Instance.new("Part")
		p.Name = "Ball"
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * W.projectileSize
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Material = Enum.Material.Neon
		p.Color = S.Theme.status[kind]
		p.Parent = m
		m.PrimaryPart = p
		model = m
	end
	local bolt = model :: Model
	bolt.Name = name
	bolt:SetAttribute("Kind", kind)
	bolt:AddTag("VfxBolt")
	return bolt
end

local Wrath = {}
function Wrath.new(id: string?, pride: boolean?): Types.Mode
	local context: Types.ModeContext
	local alive: { [Types.Fighter]: number } = {}
	local ringOuts: { [Types.Fighter]: number } = {}
	local scores: { [Types.Fighter]: number } = {}
	local bolts: { Bolt } = {}
	local lastTick, nextBolt = 0, 0
	local function fire()
		local angle = rng:NextNumber() * math.pi * 2
		local up = Vector3.yAxis * W.projectileHeight
		local start = A.center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * W.projectileSpawnRadius + up
		local spread = math.sqrt(rng:NextNumber()) * W.projectileAimSpread
		local turn = rng:NextNumber() * math.pi * 2
		local aim = A.center + Vector3.new(math.cos(turn), 0, math.sin(turn)) * spread + up
		local kind = KINDS[rng:NextInteger(1, #KINDS)]
		local vel = (aim - start).Unit * W.projectileSpeed
		local model = make(kind)
		Props.move(model, CFrame.lookAt(start, start + vel))
		model.Parent = context.stage.model
		table.insert(bolts, { model = model, pos = start, vel = vel, kind = kind, roll = 0 })
	end
	local function other(f: Types.Fighter): Types.Fighter
		return if context.fighters[1] == f then context.fighters[2] else context.fighters[1]
	end
	return {
		id = id or "Wrath",
		Init = function(_, ctx)
			context = ctx
			for _, f in ctx.fighters do
				alive[f], ringOuts[f], scores[f] = 0, 0, 0
			end
		end,
		Start = function()
			lastTick, nextBolt = time(), time() + W.projectileInterval
		end,
		Tick = function(_, now)
			local dt = now - lastTick
			lastTick = now
			if now >= nextBolt then
				fire()
				nextBolt = now + W.projectileInterval
			end
			for i = #bolts, 1, -1 do
				local bolt = bolts[i]
				bolt.pos += bolt.vel * dt
				if bolt.kind == "Shocked" then
					-- Spins round its flight line. Hits only use `pos`, so this never changes one.
					bolt.roll = (bolt.roll + dt * W.shockSpin * 2 * math.pi) % (2 * math.pi)
				end
				Props.move(bolt.model, CFrame.lookAt(bolt.pos, bolt.pos + bolt.vel) * CFrame.Angles(0, 0, bolt.roll))
				local spent = Vector3.new(bolt.pos.X - A.center.X, 0, bolt.pos.Z - A.center.Z).Magnitude
					> W.projectileSpawnRadius + 1
				for _, f in context.fighters do
					local r = Types.root(f)
					if not spent and r and Types.active(r, now) and not Types.protected(r, now) then
						local d = r.Position - bolt.pos
						if Vector3.new(d.X, 0, d.Z).Magnitude <= W.hitRadius and math.abs(d.Y) <= W.hitRadius + 1 then
							Sim.effects(r):SetAttribute(bolt.kind .. "Until", now + SECONDS[bolt.kind])
							Sim.effects(r):SetAttribute("BoltAt", now)
							spent = true
						end
					end
				end
				if spent then
					bolt.model:Destroy()
					table.remove(bolts, i)
				end
			end
			for _, f in context.fighters do
				-- The respawn freeze still counts as survived, so a fall costs exactly ringOutPenalty (Jon).
				local r = Types.root(f)
				if r and r:GetAttribute("Playing") == true then
					alive[f] += dt
				end
				scores[f] = Rules.wrathScore(alive[f], ringOuts[f])
			end
			if pride then
				for _, f in context.fighters do
					local r = Types.root(f)
					if r then
						Sim.effects(r):SetAttribute("NoSprint", Rules.prideCapped(scores[f], scores[other(f)]))
					end
				end
			end
		end,
		OnHit = function() end,
		OnRingOut = function(_, f)
			ringOuts[f] = (ringOuts[f] or 0) + 1
			-- Score the penalty now, so a fall on the round's last step still counts.
			scores[f] = Rules.wrathScore(alive[f] or 0, ringOuts[f])
		end,
		GetScores = function()
			return scores
		end,
		Winner = function()
			return Types.highest(context.fighters, scores)
		end,
		Advise = function(_, f)
			local r = Types.root(f)
			local dodge = {}
			if r then
				for _, bolt in bolts do
					if (bolt.pos - r.Position).Magnitude < 14 and bolt.vel:Dot(r.Position - bolt.pos) > 0 then
						table.insert(dodge, bolt.pos)
					end
				end
			end
			local enemy = Types.root(other(f))
			return { goal = enemy and enemy.Position, dodge = dodge, attack = true }
		end,
		End = function()
			for _, bolt in bolts do
				bolt.model:Destroy()
			end
			table.clear(bolts)
			for _, f in context.fighters do
				local r = Types.root(f)
				if r then
					Sim.clearEffects(r)
				end
			end
		end,
	}
end
return Wrath
