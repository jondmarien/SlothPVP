--!strict
-- OBBY (Lust / Envy): radius-60 floor with a placeholder jungle gym. Every piece is a real collidable
-- part that blocks movement and line of sight; the layout is data in Tuning.Obby.pieces.
local shared = require(game.ReplicatedStorage.SlothModules).Config
local Types = require(script.Parent.Modes.ModeInterface)
local T, C = shared.Tuning, shared.Theme
local A = T.Arena

local Obby = {}
function Obby.build(kit: Types.StageKit, spawn: (number) -> CFrame): Types.StageApi
	local obby = kit.model("OBBY")
	local palette = C.stages.Obby
	kit.disk(obby, "Floor", A.radius, 2, A.center - Vector3.yAxis, palette.floor)
	for i = 1, A.segments do
		kit.plank(
			obby,
			"Rim",
			i,
			A.radius - 1,
			A.radius,
			0.12,
			0.55,
			if i % 8 == 0 then C.cream else palette.accent,
			true
		)
	end
	for _, piece in T.Obby.pieces do
		local angle = math.rad(piece.angle)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local pos = A.center + out * piece.distance + Vector3.yAxis * piece.size.Y / 2
		-- Local -Z faces away from the centre, so a ramp's low end points outward.
		local cf = if piece.distance > 0 then CFrame.lookAt(pos, pos + out) else CFrame.new(pos)
		if piece.kind == "Ramp" then
			local wedge = Instance.new("WedgePart")
			wedge.Name = "Ramp"
			wedge.Anchored = true
			wedge.Size = piece.size
			wedge.CFrame = cf
			wedge.Color = palette.accent:Lerp(palette.obstacle, 0.5)
			wedge.Material = Enum.Material.SmoothPlastic
			wedge.Parent = obby
		else
			kit.block(obby, piece.kind, piece.size, cf, palette.obstacle)
		end
	end
	return {
		id = "Obby",
		model = obby,
		center = A.center,
		radius = A.radius,
		obstacles = true,
		reset = function() end,
		tick = function()
			return "CLOSED"
		end,
		setHour = function(index: number)
			local accent = if index > T.Match.rounds then C.midnightAura else C.clock[index]
			for _, p in obby:GetChildren() do
				if p:IsA("BasePart") and p.Name == "Rim" then
					p.Color = accent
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
		blocked = function()
			return false
		end,
	}
end
return Obby
