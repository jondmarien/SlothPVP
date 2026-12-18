--!strict
-- ARENA (Greed / Gluttony): radius-60 deck around a telegraphed trap door. Same layout, collision and
-- timing as M1; the look is an elegant banquet hall (no clock elements) and the trap door is an ornate
-- dinner plate. Everything outside the deck is set dressing with no collision or queries.
local shared = require(game.ReplicatedStorage.SlothModules).Config
local Types = require(script.Parent.Modes.ModeInterface)
local T, C = shared.Tuning, shared.Theme
local A, B = T.Arena, T.Bot

local Arena = {}
function Arena.build(kit: Types.StageKit, spawn: (number) -> CFrame): Types.StageApi
	local arena = kit.model("ARENA")
	local palette = C.stages.Arena
	local metal = Enum.Material.Metal
	local function ring(i: number): CFrame
		return CFrame.new(A.center) * CFrame.Angles(0, 2 * math.pi / A.segments * i, 0)
	end
	for i = 1, A.segments do
		local even = i % 2 == 0
		kit.dress(
			kit.plank(
				arena,
				if even then "DeckA" else "DeckB",
				i,
				A.trapDoorRadius,
				A.radius,
				0,
				2,
				if even then palette.floor else palette.floorAlt
			),
			palette.floorMaterial
		)
		kit.plank(
			arena,
			"Rim",
			i,
			A.radius - 1,
			A.radius,
			0.12,
			0.55,
			if i % 8 == 0 then C.cream else C.titleCards[1],
			true
		)
		kit.plank(arena, "Track", i, 40, 40.28, 0.02, 0.15, palette.inlay)
		-- The plate's gilded rim, where the deck meets the trap door.
		kit.dress(
			kit.plank(arena, "Lip", i, A.trapDoorRadius, A.trapDoorRadius + 0.65, 0.04, 0.4, palette.plateRim, true),
			metal
		)
		if i % 4 == 0 then
			kit.plank(arena, "Mark", i, 52, 57, 0.03, 0.12, C.cream).Size = Vector3.new(0.38, 0.12, 5)
			-- Marble column on the hall floor with a gilded capital and a three-candle candelabra.
			local base = ring(i) * CFrame.new(0, -5, 86)
			kit.dress(kit.block(arena, "Monolith", Vector3.new(5, 38, 5), base, palette.column), palette.columnMaterial)
			local top = base * CFrame.new(0, 19, 0)
			kit.decor(kit.dress(kit.block(arena, "Capital", Vector3.new(6.4, 1.2, 6.4), top, palette.inlay), metal))
			for x = -2, 2, 2 do
				local h = if x == 0 then 3 else 2.2
				kit.decor(
					kit.block(
						arena,
						"Candle",
						Vector3.new(0.8, h, 0.8),
						top * CFrame.new(x, 0.6 + h / 2, 0),
						palette.cloth
					)
				)
				kit.decor(
					kit.block(
						arena,
						"Beacon",
						Vector3.new(0.7, 1.2, 0.7),
						top * CFrame.new(x, 1.2 + h, 0),
						C.titleCards[1],
						true
					)
				)
			end
			-- Crimson drape and gilded valance between this column and the next.
			local between = ring(i + 2)
			kit.decor(
				kit.dress(
					kit.block(arena, "Drape", Vector3.new(26, 34, 0.6), between * CFrame.new(0, -4, 92), palette.drape),
					Enum.Material.Fabric
				)
			)
			kit.decor(
				kit.dress(
					kit.block(
						arena,
						"Valance",
						Vector3.new(28, 1.4, 1),
						between * CFrame.new(0, 13.5, 91.6),
						palette.inlay
					),
					metal
				)
			)
			-- Long banquet table on the sunken hall floor below the dais.
			local tableAt = between * CFrame.new(0, -22.7, 74)
			kit.decor(kit.block(arena, "Table", Vector3.new(22, 2.6, 5), tableAt, palette.table))
			kit.decor(
				kit.dress(
					kit.block(
						arena,
						"Cloth",
						Vector3.new(22.6, 0.3, 5.6),
						tableAt * CFrame.new(0, 1.4, 0),
						palette.cloth
					),
					Enum.Material.Fabric
				)
			)
			for x = -8, 8, 8 do
				kit.decor(
					kit.block(
						arena,
						"Candle",
						Vector3.new(0.5, 1.6, 0.5),
						tableAt * CFrame.new(x, 2.35, 0),
						palette.cloth
					)
				)
				kit.decor(
					kit.block(
						arena,
						"Beacon",
						Vector3.new(0.45, 0.7, 0.45),
						tableAt * CFrame.new(x, 3.5, 0),
						C.titleCards[1],
						true
					)
				)
			end
		end
	end
	-- Sunken hall floor, below the ring-out line so fighters never reach it.
	kit.decor(
		kit.dress(
			kit.disk(arena, "Hall", 128, 1, A.center - Vector3.yAxis * 24.5, palette.hall),
			palette.columnMaterial
		)
	)
	-- Gilded chandeliers hanging over the hall, outside the deck.
	for k = 1, 4 do
		local at = CFrame.new(A.center) * CFrame.Angles(0, math.pi / 2 * k + math.pi / 4, 0) * CFrame.new(0, 30, 76)
		kit.decor(
			kit.dress(
				kit.block(arena, "Chain", Vector3.new(0.3, 40, 0.3), at * CFrame.new(0, 20, 0), palette.inlay),
				metal
			)
		)
		local hoop = kit.decor(kit.dress(kit.disk(arena, "Chandelier", 5, 0.6, at.Position, palette.inlay), metal))
		hoop.CastShadow = false
		for n = 1, 8 do
			local a = math.pi / 4 * n
			kit.decor(
				kit.block(
					arena,
					"Beacon",
					Vector3.new(0.5, 0.9, 0.5),
					at * CFrame.new(math.cos(a) * 5, 0.8, math.sin(a) * 5),
					C.titleCards[1],
					true
				)
			)
		end
		local light = Instance.new("PointLight")
		light.Color = palette.cloth
		light.Range = 36
		light.Brightness = 1.2
		light.Parent = hoop
	end

	-- Ornate dinner plate: the trap door (porcelain, same radius and collision as before) plus thin
	-- gilded bands and a well on top that hide while the door telegraphs or opens.
	local door =
		kit.disk(arena, "Trap Door", A.trapDoorRadius + 0.08, 1, A.center - Vector3.yAxis * 0.49, palette.plate)
	local ornaments: { BasePart } = {}
	local function ornament(name: string, r: number, top: number, color: Color3, material: Enum.Material?)
		local p = kit.decor(kit.disk(arena, name, r, 0.02, A.center + Vector3.yAxis * (top - 0.01), color))
		if material then
			kit.dress(p, material)
		end
		p.CastShadow = false
		table.insert(ornaments, p)
	end
	ornament("Plate Band", 33.5, 0.03, palette.plateRim, metal)
	ornament("Plate Face", 32.3, 0.05, palette.plate)
	ornament("Plate Band", 23.6, 0.07, palette.plateRim, metal)
	ornament("Plate Well", 23, 0.09, palette.plateWell)
	for n = 1, 24 do
		local a = 2 * math.pi / 24 * n
		local at = A.center + Vector3.new(math.cos(a) * 34.8, 0, math.sin(a) * 34.8)
		local bead = kit.decor(
			kit.dress(kit.disk(arena, "Plate Bead", 0.55, 0.06, at + Vector3.yAxis * 0.04, palette.plateRim), metal)
		)
		bead.CastShadow = false
		table.insert(ornaments, bead)
	end
	local state = "CLOSED"
	local shown = true
	local function trap(elapsed: number): string
		local phase = elapsed % A.trapDoorCycleSeconds
		local left = A.trapDoorCycleSeconds - phase
		local open = left <= A.trapDoorOpenSeconds
		local warning = not open and left <= A.trapDoorOpenSeconds + A.trapDoorTelegraphSeconds
		door.CanCollide = not open
		door.Transparency = if open then 1 else 0
		door.Color = if warning then (if math.floor(elapsed * 6) % 2 == 0 then C.gold else C.coral) else palette.plate
		door.Material = if warning then Enum.Material.Neon else Enum.Material.SmoothPlastic
		state = if open then "OPEN" elseif warning then "WARNING" else "CLOSED"
		local show = state == "CLOSED"
		if show ~= shown then
			shown = show
			for _, p in ornaments do
				p.Transparency = if show then 0 else 1
			end
		end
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
			local accent = if index > T.Match.rounds then C.midnightAura else C.titleCards[index]
			local low = C.skyGradient[index].low
			for _, p in arena:GetChildren() do
				if p:IsA("BasePart") then
					if p.Name == "Rim" or p.Name == "Beacon" then
						p.Color = accent
					elseif p.Name == "DeckA" then
						p.Color = palette.floor:Lerp(low, 0.12)
					elseif p.Name == "DeckB" then
						p.Color = palette.floorAlt:Lerp(low, 0.12)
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
