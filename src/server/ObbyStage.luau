--!strict
-- OBBY (Lust / Envy): one solid radius-60 floor with an oxblood-brick jungle gym, an island in a lava sea.
-- Every gym piece is a real collidable part that blocks movement and line of sight; the layout is data
-- in Tuning.Obby.pieces. The cliff and lava are set dressing: no collision, so ring-outs are unchanged.
local shared = require(game.ReplicatedStorage.SlothModules).Config
local Types = require(script.Parent.Modes.ModeInterface)
local T, C = shared.Tuning, shared.Theme
local A = T.Arena

local Obby = {}
function Obby.build(kit: Types.StageKit, spawn: (number) -> CFrame): Types.StageApi
	local obby = kit.model("OBBY")
	local palette = C.stages.Obby
	kit.dress(kit.disk(obby, "Floor", A.radius, 2, A.center - Vector3.yAxis, palette.floor), palette.floorMaterial)
	for i = 1, A.segments do
		kit.plank(
			obby,
			"Rim",
			i,
			A.radius - 1,
			A.radius,
			0.12,
			0.55,
			if i % 8 == 0 then C.cream else C.titleCards[1],
			true
		)
	end
	-- Rock cliff under the floor and the lava that surrounds it (above the ring-out line).
	kit.decor(
		kit.dress(
			kit.disk(obby, "Cliff", A.radius - 0.4, 12, A.center - Vector3.yAxis * 8, palette.cliff),
			Enum.Material.Basalt
		)
	)
	local lava = kit.decor(kit.disk(obby, "Lava", 170, 1, A.center - Vector3.yAxis * 12.5, palette.lava, true))
	lava.CastShadow = false
	local crust =
		kit.disk(obby, "Crust", 170, 0.2, A.center - Vector3.yAxis * 11.9, palette.cliff:Lerp(palette.lava, 0.4))
	kit.decor(kit.dress(crust, Enum.Material.CrackedLava))
	crust.Transparency = 0.3
	local rng = Random.new(7)
	for _ = 1, 18 do
		local a = rng:NextNumber(0, 2 * math.pi)
		local d = rng:NextNumber(A.radius + 14, 150)
		local s = rng:NextNumber(4, 11)
		local at = A.center + Vector3.new(math.cos(a) * d, -11.6, math.sin(a) * d)
		kit.decor(
			kit.dress(
				kit.block(
					obby,
					"Rock",
					Vector3.new(s, rng:NextNumber(1, 3), s * rng:NextNumber(0.6, 1.2)),
					CFrame.new(at) * CFrame.Angles(0, a, 0),
					palette.cliff
				),
				Enum.Material.Basalt
			)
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
			wedge.Color = palette.ramp
			wedge.Material = Enum.Material.SmoothPlastic
			wedge.Parent = obby
			kit.dress(wedge, palette.floorMaterial)
		else
			local s = piece.size
			kit.dress(kit.block(obby, piece.kind, s, cf, palette.obstacle), palette.obstacleMaterial)
			-- Trim is decor: the collidable block above keeps the exact gameplay size.
			local function trim(name: string, grow: number, h: number, y: number, color: Color3, glow: boolean?)
				local size = Vector3.new(s.X + grow, h, s.Z + grow)
				return kit.decor(kit.block(obby, name, size, cf * CFrame.new(0, y, 0), color, glow))
			end
			kit.dress(trim("Cap", 0.2, 0.4, s.Y / 2 - 0.18, palette.cap), palette.capMaterial)
			kit.dress(trim("Plinth", 0.5, 0.6, -s.Y / 2 + 0.3, palette.plinth), palette.plinthMaterial)
			if s.Y >= 6 then
				trim("Seam", 0.08, 0.18, -s.Y / 2 + 1.4, palette.seam, true).CastShadow = false
			end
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
			local accent = if index > T.Match.rounds then C.midnightAura else C.titleCards[index]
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
