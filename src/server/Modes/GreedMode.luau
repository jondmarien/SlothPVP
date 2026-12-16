--!strict
local Types = require(script.Parent.ModeInterface)
local S = require(game.ReplicatedStorage.SlothModules).Config
local T = S.Tuning
local G, A = T.Greed, T.Arena
local rng = Random.new()
type Apple = { part: Part, leaf: Part, position: Vector3, born: number }
local Greed = {}
function Greed.new(): Types.Mode
	local context: Types.ModeContext
	local scores: { [Types.Fighter]: number } = {}
	local apples: { Apple } = {}
	local nextDrop = 0
	local function drop(now: number)
		local angle = rng:NextNumber() * math.pi * 2
		local radius =
			math.sqrt(rng:NextNumber((A.trapDoorRadius + G.applePickupRadius) ^ 2, (A.radius - A.edgeInset) ^ 2))
		local pos = A.center + Vector3.new(math.cos(angle) * radius, 1.65, math.sin(angle) * radius)
		local p = Instance.new("Part")
		p.Name = "Apple"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(2.25, 2.05, 2.25)
		p.Position = pos + Vector3.yAxis * G.dropHeight
		p.Color = S.Theme.coral
		p.Parent = context.stage
		local leaf = p:Clone()
		leaf.Name = "Leaf"
		leaf.Color = S.Theme.mint
		leaf.Size = Vector3.new(1.3, 0.52, 0.6)
		leaf.Parent = p
		table.insert(apples, { part = p, leaf = leaf, position = pos, born = now })
	end
	local function tickRound(_: Types.Mode, now: number)
		if #apples < G.maxApples and now >= nextDrop then
			drop(now)
			nextDrop = now + G.appleSpawnInterval
		end
		for i = #apples, 1, -1 do
			local a = apples[i]
			local t = math.min((now - a.born) / G.appleArmSeconds, 1)
			a.part.Position = a.position + Vector3.yAxis * ((1 - t * t) * G.dropHeight)
			a.leaf.CFrame = CFrame.new(a.part.Position + Vector3.new(0.34, 1.14, 0)) * CFrame.Angles(0, 0, 0.55)
			if t < 1 then
				continue
			end
			a.part.Material = Enum.Material.Neon
			local best = G.applePickupRadius
			local winner: Types.Fighter? = nil
			for _, f in context.fighters do
				local c = if f:IsA("Player") then f.Character else f
				local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not r or not r:GetAttribute("Playing") or now < r:GetAttribute("LockUntil") then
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
				a.part:Destroy()
				table.remove(apples, i)
			end
		end
	end
	return {
		id = "Greed",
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
		Nearest = function(_, pos)
			local best, nearest = math.huge, nil :: Vector3?
			for _, a in apples do
				local d = (pos - a.position).Magnitude
				if time() - a.born >= G.appleArmSeconds and d < best then
					best = d
					nearest = a.position
				end
			end
			return nearest
		end,
		OnHit = function() end,
		OnRingOut = function() end,
		GetScores = function()
			return scores
		end,
		End = function()
			for _, a in apples do
				a.part:Destroy()
			end
			table.clear(apples)
		end,
	}
end
return Greed
