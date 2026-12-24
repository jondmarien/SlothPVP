--!strict
-- GREED (Arena): apples drop for 1 s, then stay until eaten; at most 2 on stage. Most apples wins.
-- `onEat` lets GLUTTONY build on these exact rules.
local Types = require(script.Parent.ModeInterface)
local Props = require(script.Parent.Parent.Props)
local S = require(game.ReplicatedStorage.SlothModules).Config
local T = S.Tuning
local G, A = T.Greed, T.Arena
local rng = Random.new()
type Apple = { model: Model, position: Vector3, born: number }

-- The apple mesh, or a red ball and leaf until it is imported. Clients find it by tag for their effects.
local function make(): Model
	local model = Props.model("ModeMeshes", "Apple")
	if not model then
		local m = Instance.new("Model")
		local p = Instance.new("Part")
		p.Name = "Apple_Body"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(2.25, 2.05, 2.25)
		p.Color = S.Theme.coral
		p.Parent = m
		local leaf = p:Clone()
		leaf.Name = "Apple_Leaf"
		leaf.Anchored = false
		leaf.Massless = true
		leaf.Color = S.Theme.mint
		leaf.Size = Vector3.new(1.3, 0.52, 0.6)
		leaf.CFrame = CFrame.new(0.34, 1.14, 0) * CFrame.Angles(0, 0, 0.55)
		leaf.Parent = m
		Props.weld(p, leaf)
		m.PrimaryPart = p
		model = m
	end
	local apple = model :: Model
	apple.Name = "Apple"
	apple:SetAttribute("Armed", false)
	apple:AddTag("VfxApple")
	return apple
end
-- Falling apples are crimson; one you can pick up is gold (the armed skin, or Neon on the stand-in).
local function show(apple: Model, armed: boolean)
	local gilded = apple:FindFirstChild("Apple_BodyArmed") :: BasePart?
	local body = apple:FindFirstChild("Apple_Body") :: BasePart
	if gilded then
		gilded.Transparency = if armed then 0 else 1
		body.Transparency = if armed then 1 else 0
	elseif armed then
		body.Material = Enum.Material.Neon
	end
	apple:SetAttribute("Armed", armed)
end

local Greed = {}
function Greed.new(id: string?, onEat: ((Types.Fighter) -> ())?): Types.Mode
	local context: Types.ModeContext
	local scores: { [Types.Fighter]: number } = {}
	local apples: { Apple } = {}
	local nextDrop = 0
	local function drop(now: number)
		local angle = rng:NextNumber() * math.pi * 2
		local radius =
			math.sqrt(rng:NextNumber((A.trapDoorRadius + G.applePickupRadius) ^ 2, (A.radius - A.edgeInset) ^ 2))
		local pos = A.center + Vector3.new(math.cos(angle) * radius, 1.65, math.sin(angle) * radius)
		local model = make()
		show(model, false)
		Props.move(model, CFrame.new(pos + Vector3.yAxis * G.dropHeight) * CFrame.Angles(0, angle, 0))
		model.Parent = context.stage.model
		table.insert(apples, { model = model, position = pos, born = now })
	end
	local function tickRound(_: Types.Mode, now: number)
		if #apples < G.maxApples and now >= nextDrop then
			drop(now)
			nextDrop = now + G.appleSpawnInterval
		end
		for i = #apples, 1, -1 do
			local a = apples[i]
			local t = math.min((now - a.born) / G.appleArmSeconds, 1)
			local armed = a.model:GetAttribute("Armed") == true
			if not armed then
				local turn = (a.model.PrimaryPart :: BasePart).CFrame.Rotation
				Props.move(a.model, CFrame.new(a.position + Vector3.yAxis * ((1 - t * t) * G.dropHeight)) * turn)
			end
			if t < 1 then
				continue
			end
			if not armed then
				show(a.model, true)
			end
			local best = G.applePickupRadius
			local winner: Types.Fighter? = nil
			for _, f in context.fighters do
				local r = Types.root(f)
				if not r or not Types.active(r, now) then
					continue
				end
				local d = (r.Position - a.position).Magnitude
				if d < best then
					best = d
					winner = f
				end
			end
			if winner then
				scores[winner] += 1
				a.model:Destroy()
				table.remove(apples, i)
				if onEat then
					onEat(winner)
				end
			end
		end
	end
	return {
		id = id or "Greed",
		Init = function(_, ctx)
			context = ctx
			for _, f in ctx.fighters do
				scores[f] = 0
			end
		end,
		Start = function()
			nextDrop = time()
		end,
		Tick = tickRound,
		OnHit = function() end,
		OnRingOut = function() end,
		GetScores = function()
			return scores
		end,
		Winner = function()
			return Types.highest(context.fighters, scores)
		end,
		Advise = function(_, f)
			local r = Types.root(f)
			local best, nearest = math.huge, nil :: Vector3?
			for _, a in apples do
				local d = if r then (r.Position - a.position).Magnitude else 0
				if time() - a.born >= G.appleArmSeconds and d < best then
					best = d
					nearest = a.position
				end
			end
			return { goal = nearest, attack = true }
		end,
		End = function()
			for _, a in apples do
				a.model:Destroy()
			end
			table.clear(apples)
		end,
	}
end
return Greed
