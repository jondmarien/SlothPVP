--!strict
-- GLUTTONY (Arena, Demon Time Greed): every 2 apples adds a fat stage (slightly slower, moderately bigger
-- hitbox and collision body). Getting hit makes a fat player throw up: one stage less, no score penalty.
local Types = require(script.Parent.ModeInterface)
local Greed = require(script.Parent.GreedMode)
local Modules = require(game.ReplicatedStorage.SlothModules)
local S, Rules, Sim = Modules.Config, Modules.MatchRules, Modules.Simulation
local G = S.Tuning.Gluttony

local Gluttony = {}
function Gluttony.new(): Types.Mode
	local stage: { [Types.Fighter]: number } = {}
	local progress: { [Types.Fighter]: number } = {}
	local bodies: { [Types.Fighter]: Part } = {}
	local function setFat(f: Types.Fighter, value: number)
		stage[f] = value
		local old = bodies[f]
		if old then
			old:Destroy()
			bodies[f] = nil
		end
		local r = Types.root(f)
		if not r then
			return
		end
		Sim.effects(r):SetAttribute("FatStage", value)
		local fat = G.stages[value]
		if not fat or not r.Parent then
			return
		end
		-- The collidable body is what "use your weight to block" pushes against; CombatService pads its
		-- query by the same hitbox multiplier.
		local body = Instance.new("Part")
		body.Name = "FatBody"
		body.Shape = Enum.PartType.Cylinder
		local d = 2 * G.bodyRadius * fat.hitbox
		body.Size = Vector3.new(G.bodyHeight, d, d)
		body.CFrame = r.CFrame * CFrame.Angles(0, 0, math.pi / 2)
		body.Massless = true
		body.CanTouch = false
		body.Transparency = 0.55
		body.Color = S.Theme.status.Fat
		body.Material = Enum.Material.SmoothPlastic
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = r
		weld.Part1 = body
		weld.Parent = body
		body.Parent = r.Parent
		bodies[f] = body
	end
	local base = Greed.new("Gluttony", function(f)
		local s, p = Rules.fatAfterApple(stage[f] or 0, progress[f] or 0)
		progress[f] = p
		if s ~= stage[f] then
			setFat(f, s)
		end
	end)
	local mode = table.clone(base)
	mode.Init = function(self, ctx)
		base.Init(self, ctx)
		for _, f in ctx.fighters do
			stage[f], progress[f] = 0, 0
		end
	end
	mode.OnHit = function(_, _, target)
		local s = stage[target] or 0
		if s > 0 then
			setFat(target, s - 1)
			local r = Types.root(target)
			if r then
				Sim.effects(r):SetAttribute("ThrowUpAt", time())
			end
		end
	end
	mode.End = function(self)
		base.End(self)
		for f, body in bodies do
			body:Destroy()
			local r = Types.root(f)
			if r then
				Sim.clearEffects(r)
			end
		end
		table.clear(bodies)
		table.clear(stage)
		table.clear(progress)
	end
	return mode
end
return Gluttony
