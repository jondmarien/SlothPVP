--!strict
-- ARENA (Greed / Gluttony): radius-60 deck around a telegraphed trap door. Same look and timing as M1.
local shared = require(game.ReplicatedStorage.SlothModules).Config
local Types = require(script.Parent.Modes.ModeInterface)
local T, C = shared.Tuning, shared.Theme
local A, B = T.Arena, T.Bot

local Arena = {}
function Arena.build(kit: Types.StageKit, spawn: (number) -> CFrame): Types.StageApi
	local arena = kit.model("ARENA")
	local palette = C.stages.Arena
	for i = 1, A.segments do
		kit.plank(arena, "Deck", i, A.trapDoorRadius, A.radius, 0, 2, palette.floor)
		kit.plank(
			arena,
			"Rim",
			i,
			A.radius - 1,
			A.radius,
			0.12,
			0.55,
			if i % 8 == 0 then C.cream else palette.accent,
			true
		)
		kit.plank(arena, "Track", i, 40, 40.28, 0.02, 0.15, C.panel)
		kit.plank(arena, "Lip", i, A.trapDoorRadius, A.trapDoorRadius + 0.65, 0.04, 0.4, C.mint, true)
		if i % 4 == 0 then
			kit.plank(arena, "Mark", i, 52, 57, 0.03, 0.12, C.cream).Size = Vector3.new(0.38, 0.12, 5)
			local h = if i % 8 == 0 then 28 else 14
			local base = CFrame.new(A.center)
				* CFrame.Angles(0, 2 * math.pi / A.segments * i, 0)
				* CFrame.new(0, -5, 86)
			kit.block(arena, "Monolith", Vector3.new(6, h, 6), base, C.panel)
			kit.block(arena, "Beacon", Vector3.new(6.1, 0.5, 6.1), base * CFrame.new(0, h / 2, 0), palette.accent, true)
		end
	end
	local door = kit.disk(arena, "Trap Door", A.trapDoorRadius + 0.08, 1, A.center - Vector3.yAxis * 0.49, C.panel)
	local state = "CLOSED"
	local function trap(elapsed: number): string
		local phase = elapsed % A.trapDoorCycleSeconds
		local left = A.trapDoorCycleSeconds - phase
		local open = left <= A.trapDoorOpenSeconds
		local warning = not open and left <= A.trapDoorOpenSeconds + A.trapDoorTelegraphSeconds
		door.CanCollide = not open
		door.Transparency = if open then 1 else 0
		door.Color = if warning then (if math.floor(elapsed * 6) % 2 == 0 then C.gold else C.coral) else C.panel
		door.Material = if warning then Enum.Material.Neon else Enum.Material.SmoothPlastic
		state = if open then "OPEN" elseif warning then "WARNING" else "CLOSED"
		return state
	end
	return {
		id = "Arena",
		model = arena,
		center = A.center,
		radius = A.radius,
		obstacles = false,
		reset = function()
			trap(0)
		end,
		tick = trap,
		setHour = function(index: number)
			local accent = if index > T.Match.rounds then C.midnightAura else C.clock[index]
			for _, p in arena:GetChildren() do
				if p:IsA("BasePart") then
					if p.Name == "Rim" or p.Name == "Beacon" then
						p.Color = accent
					elseif p.Name == "Deck" then
						p.Color = palette.floor:Lerp(C.sky[index].Color, 0.18)
					end
				end
			end
		end,
		spawn = spawn,
		edge = function(dir: Vector3)
			return kit.pose(dir, A.radius - A.edgeInset)
		end,
		respawn = function(from: Vector3)
			return kit.pose(A.center - from, A.radius - A.edgeInset)
		end,
		isOut = function()
			return false
		end,
		safeRadius = function()
			return A.radius - A.edgeInset
		end,
		blocked = function(pos: Vector3)
			local d = Vector3.new(pos.X - A.center.X, 0, pos.Z - A.center.Z).Magnitude
			return state ~= "CLOSED" and d < A.trapDoorRadius + B.clearance
		end,
	}
end
return Arena
