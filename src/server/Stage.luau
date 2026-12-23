--!strict
-- Lobby (Dusk Plaza) plus the stage registry. Each match builds the stages it needs once, keeps only
-- the active round's stage in Workspace, resets it between rounds and destroys all of them at match end.
local shared = require(game.ReplicatedStorage.SlothModules).Config
local Types = require(script.Parent.Modes.ModeInterface)
local Props = require(script.Parent.Props)
local T, C = shared.Tuning, shared.Theme
local A = T.Arena
local function model(name: string, parent: Instance?)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
local lobby = model("Dusk Plaza", workspace)
local heroMeshes = game:GetService("ServerStorage"):WaitForChild("HeroMeshes")
-- A copy of a hero mesh model (assets/models/HeroMeshes), its pivot placed at `cf`.
local function hero(name: string, parent: Instance, cf: CFrame): Model
	local m = (heroMeshes:WaitForChild(name) :: Model):Clone()
	m:PivotTo(cf)
	m.Parent = parent
	return m
end
-- An optional dressing model (assets/models/StageMeshes) with its origin at `cf`; nil until it is imported.
local function prop(name: string, parent: Instance, cf: CFrame): Model?
	local m = Props.model("StageMeshes", name)
	if m then
		Props.move(m, cf)
		m.Parent = parent
	end
	return m
end
local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, glow: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Color = color
	p.Parent = parent
	return p
end
local function disk(
	parent: Instance,
	name: string,
	r: number,
	h: number,
	pos: Vector3,
	color: Color3,
	glow: boolean?
): Part
	local p = block(
		parent,
		name,
		Vector3.new(h, r * 2, r * 2),
		CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		glow
	)
	p.Shape = Enum.PartType.Cylinder
	return p
end
-- Keeps the physics of the material the part was built with, so a reskin never changes movement feel.
local function dress(part: BasePart, material: Enum.Material): BasePart
	part.CustomPhysicalProperties = part.CustomPhysicalProperties or PhysicalProperties.new(part.Material)
	part.Material = material
	return part
end
local function decor(part: BasePart): BasePart
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	return part
end
-- One tangential plank of a ring segment. Planks overlap at the outer end, so a full set of
-- A.segments planks makes a closed annulus between `inner` and `outer`.
local theta = 2 * math.pi / A.segments
local function plank(
	parent: Instance,
	name: string,
	i: number,
	inner: number,
	outer: number,
	top: number,
	h: number,
	color: Color3,
	glow: boolean?
): Part
	local axis = CFrame.new(A.center) * CFrame.Angles(0, theta * i, 0)
	return block(
		parent,
		name,
		Vector3.new(2 * outer * math.tan(theta / 2) + 0.04, h, outer - inner),
		axis * CFrame.new(0, top - h / 2, (inner + outer) / 2),
		color,
		glow
	)
end
-- A pose `distance` studs from the centre in direction `dir`, at spawn height, facing the centre.
local function pose(dir: Vector3, distance: number): CFrame
	local up = Vector3.yAxis * A.spawnHeight
	local flat = Vector3.new(dir.X, 0, dir.Z)
	local unit = if flat.Magnitude > 0.001 then flat.Unit else Vector3.zAxis
	local pos = A.center + unit * distance + up
	return CFrame.lookAt(pos, A.center + up)
end
local function label(part: Part, title: string, color: Color3, height: number)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(210, 44)
	b.StudsOffsetWorldSpace = Vector3.yAxis * height
	b.MaxDistance = 85
	b.AlwaysOnTop = true
	b.Adornee = part
	b.Parent = part
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.Text = title
	t.FontFace = C.fonts.serifBold
	t.TextSize = 18
	t.TextColor3 = color
	t.BackgroundColor3 = C.ink
	t.Parent = b
	Instance.new("UICorner").Parent = t
end
-- Carved sign text on the part's Front face.
local function sign(part: BasePart, title: string, color: Color3)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.2
	g.Parent = part
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = title
	t.FontFace = C.fonts.serifBold
	t.TextScaled = true
	t.TextColor3 = color
	t.Parent = g
end
local L = C.lobby
dress(disk(lobby, "Plaza", 39, 3, Vector3.new(0, -1.5, 0), L.plaza), L.plazaMaterial)
dress(disk(lobby, "Trim", 39.2, 0.4, Vector3.new(0, -0.6, 0), L.trim), Enum.Material.Metal)
decor(disk(lobby, "Inlay", 24, 0.04, Vector3.new(0, 0.02, 0), L.trim))
decor(dress(disk(lobby, "Inlay", 23.4, 0.06, Vector3.new(0, 0.03, 0), L.plaza), L.plazaMaterial))
decor(dress(block(lobby, "Path", Vector3.new(8, 0.08, 42), CFrame.new(0, 0.04, -9), L.path), L.stone))
local spawnPoint = Instance.new("SpawnLocation")
spawnPoint.Name = "Arrival"
spawnPoint.Size = Vector3.new(7, 1, 7)
spawnPoint.Transparency = 1
spawnPoint.Anchored = true
spawnPoint.Duration = 0
spawnPoint.Position = Vector3.new(0, -0.5, T.Match.lobby.Z)
spawnPoint.Parent = lobby
local function pad(name: string, x: number, color: Color3)
	local pos = Vector3.new(x, 0.09, -9)
	local p = disk(lobby, name, T.Match.padRadius, 0.2, pos, color, true)
	disk(lobby, "Inset", T.Match.padRadius - 0.42, 0.24, pos, C.slate)
	label(p, name, color, 5)
	return p
end
-- Both pads queue the default mode, so they sit on the path into the IGNORANCE portal.
local duel = pad("1v1 Duel Pad", -11, L.ignorance.vortex)
local solo = pad("1v1 vs. Bot Pad", 11, L.trim)
for side = -1, 1, 2 do
	for j = 1, 5 do
		local pos = Vector3.new(side * (24 + j), 0, j * 7 - 22)
		local h = 4 + j
		dress(block(lobby, "Pillar", Vector3.new(2, h, 2), CFrame.new(pos), L.pillar), L.stone)
		local top = pos + Vector3.yAxis * (h / 2)
		decor(dress(block(lobby, "Cap", Vector3.new(2.6, 0.5, 2.6), CFrame.new(top), L.trim), Enum.Material.Metal))
		-- The ARENA candle mesh stands on the cap; its glow takes the flame's colour.
		local candle = hero("ArenaCandle", lobby, CFrame.new(top + Vector3.yAxis * 0.25))
		local flame = candle:FindFirstChild("ArenaCandle_Flame") :: BasePart
		local light = Instance.new("PointLight")
		light.Color = flame.Color
		light.Range = 14
		light.Brightness = 1.4
		light.Parent = flame
	end
end

local field = Enum.Material.ForceField
-- A stone arch mesh (`frame`, from HeroMeshes) at `at`, with a vortex and a carved sign. Visual only: no
-- queue logic. The frame mesh collides with Default fidelity, so its opening stays walkable.
local function portal(
	name: string,
	frame: string,
	at: CFrame,
	width: number,
	height: number,
	depth: number,
	arch: Color3,
	vortex: Color3
): Model
	local m = model(name, lobby)
	local _, frameSize = hero(frame, m, at):GetBoundingBox()
	local lintel = Vector3.new(width + 2 * depth + 2, depth + 1, frameSize.Z)
	-- Dark backing plus a ForceField veil: the material shimmers on its own, so the portal reads as alive
	-- without VFX (VFX direction is still open) and without blowing out to white like Neon.
	decor(
		block(m, "Depth", Vector3.new(width, height, 0.2), at * CFrame.new(0, height / 2, 0.4), vortex:Lerp(C.ink, 0.5))
	)
	decor(dress(block(m, "Vortex", Vector3.new(width, height, 0.3), at * CFrame.new(0, height / 2, 0), vortex), field))
	local spin = math.min(width, height) * 0.85
	for k, scale in { 1, 0.62, 0.28 } do
		local ring = decor(
			dress(
				block(
					m,
					"Swirl",
					Vector3.new(0.1, spin * scale, spin * scale),
					at * CFrame.new(0, height / 2, -0.2 - k * 0.04) * CFrame.Angles(0, math.pi / 2, 0),
					vortex:Lerp(C.ink, 0.15 * k)
				),
				field
			)
		)
		ring.Shape = Enum.PartType.Cylinder
	end
	local plate = decor(
		block(
			m,
			"Sign",
			Vector3.new(width + 1, lintel.Y - 0.8, 0.3),
			at * CFrame.new(0, height + lintel.Y / 2, -lintel.Z / 2 - 0.16),
			arch:Lerp(C.ink, 0.45)
		)
	)
	sign(plate, name, L.sign)
	-- Ember sconces on the face of each pillar, once their mesh is imported.
	for side = -1, 1, 2 do
		local x = side * (width + depth) / 2
		local sconce = prop("PortalSconce", m, at * CFrame.new(x, height * 0.45, -(depth / 2 + 0.1)))
		local embers = sconce and sconce:FindFirstChild("PortalSconce_Embers")
		if embers then
			local light = Instance.new("PointLight")
			light.Color = L.lamp
			light.Range = 12
			light.Brightness = 1.2
			light.Parent = embers
		end
	end
	return m
end
local toPlaza = Vector3.new(0, 0, 10)
-- IGNORANCE: the default queue for the default mode, straight ahead of the arrival point.
portal(
	"IGNORANCE",
	"IgnorancePortalFrame",
	CFrame.lookAt(Vector3.new(0, 0, -29), toPlaza),
	11,
	16,
	3,
	L.ignorance.arch,
	L.ignorance.vortex
)
-- HUBRIS: the harder, gated mode. Grander, raised on steps and barred by an iron gate.
do
	local H = L.hubris
	local at = CFrame.lookAt(Vector3.new(29, 0, -29), toPlaza)
	dress(block(lobby, "Dais", Vector3.new(26, 4, 16), at * CFrame.new(0, -1.5, 0), H.step), L.stone)
	dress(block(lobby, "Step", Vector3.new(22, 1, 12), at * CFrame.new(0, 1, 1), H.step), L.stone)
	dress(block(lobby, "Step", Vector3.new(19, 1, 9), at * CFrame.new(0, 2, 2), H.step), L.stone)
	local base = at * CFrame.new(0, 2.5, 2.5)
	local width, height, depth = 13, 20, 4
	local gate = portal("HUBRIS", "HUBRISPortalFrame", base, width, height, depth, H.arch, H.vortex)
	for side = -1, 1, 2 do
		local x = side * (width + depth) / 2
		decor(
			dress(
				block(
					gate,
					"Band",
					Vector3.new(depth + 0.3, 1, depth + 0.3),
					base * CFrame.new(x, height - 0.5, 0),
					H.trim
				),
				Enum.Material.Metal
			)
		)
		decor(
			dress(
				block(gate, "Band", Vector3.new(depth + 0.3, 0.6, depth + 0.3), base * CFrame.new(x, 3, 0), H.trim),
				Enum.Material.Metal
			)
		)
	end
	for k = -3, 3 do
		decor(
			dress(
				block(
					gate,
					"Bar",
					Vector3.new(0.45, height, 0.45),
					base * CFrame.new(k * width / 8, height / 2, -0.6),
					H.gate
				),
				Enum.Material.Metal
			)
		)
	end
	for _, y in { height * 0.3, height * 0.7 } do
		decor(
			dress(
				block(gate, "Bar", Vector3.new(width, 0.45, 0.45), base * CFrame.new(0, y, -0.7), H.gate),
				Enum.Material.Metal
			)
		)
	end
	-- Crown of five gold spikes along the lintel.
	local crownY = height + depth + 1
	for k = -2, 2 do
		local s = if k == 0 then 3.4 else 2.6 - math.abs(k) * 0.3
		local cf = base * CFrame.new(k * 4, crownY, 0) * CFrame.Angles(0, 0, math.pi / 4)
		decor(dress(block(gate, "Crown", Vector3.new(s, s, 1.2), cf, H.trim), Enum.Material.Metal))
	end
end
-- Blood moon over the plaza.
local moonAt = CFrame.new(-150, 110, -260)
local moon = decor(block(lobby, "Blood Moon", Vector3.new(56, 56, 56), moonAt, L.moon))
local halo = decor(dress(block(lobby, "Moon Halo", Vector3.new(72, 72, 72), moonAt, L.moon), field))
for _, p in { moon, halo } do
	p.Shape = Enum.PartType.Ball
	p.CastShadow = false
end

lobby:PivotTo(lobby:GetPivot() + Vector3.yAxis * T.Match.plazaHeight)

local kit: Types.StageKit = {
	model = function(name: string)
		return model(name)
	end,
	block = block,
	disk = disk,
	plank = plank,
	hero = hero,
	prop = prop,
	pose = pose,
	dress = dress,
	decor = decor,
}
-- Every stage starts at the same radius; fighters start on opposite sides of the centre.
local function spawnPose(index: number): CFrame
	return pose(if index == 1 then Vector3.zAxis else -Vector3.zAxis, A.startOffset)
end
local builders: { [string]: { build: (Types.StageKit, (number) -> CFrame) -> Types.StageApi } } = {
	Arena = require(script.Parent.ArenaStage),
	Obby = require(script.Parent.ObbyStage),
	Royale = require(script.Parent.RoyaleStage),
}
local built: { [string]: Types.StageApi } = {}
local active: Types.StageApi? = nil

local stage = { duel = duel, solo = solo, spawn = spawnPoint }
-- Builds the stage on first use this match, swaps it into Workspace and resets it for a new round.
function stage.use(id: string): Types.StageApi
	local s = built[id]
	if not s then
		s = builders[id].build(kit, spawnPose)
		built[id] = s
	end
	if active and active ~= s then
		active.model.Parent = nil
	end
	s.reset()
	s.model.Parent = workspace
	active = s
	return s
end
function stage.teardown()
	for _, s in built do
		s.model:Destroy()
	end
	table.clear(built)
	active = nil
end
return stage
