--!strict
-- Lobby (Dusk Plaza) plus the stage registry. Each match builds the stages it needs once, keeps only
-- the active round's stage in Workspace, resets it between rounds and destroys all of them at match end.
local shared = require(game.ReplicatedStorage.SlothModules).Config
local Types = require(script.Parent.Modes.ModeInterface)
local T, C = shared.Tuning, shared.Theme
local A = T.Arena
local function model(name: string, parent: Instance?)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
local lobby = model("Dusk Plaza", workspace)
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
	t.Font = Enum.Font.GothamBold
	t.TextSize = 18
	t.TextColor3 = color
	t.BackgroundColor3 = C.ink
	t.Parent = b
	Instance.new("UICorner").Parent = t
end
disk(lobby, "Plaza", 39, 3, Vector3.new(0, -1.5, 0), C.panel)
disk(lobby, "Trim", 39.2, 0.4, Vector3.new(0, -0.6, 0), C.gold, true)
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
local duel = pad("1v1 Duel Pad", -11, C.mint)
local solo = pad("1v1 vs. Bot Pad", 11, C.gold)
for side = -1, 1, 2 do
	for j = 1, 5 do
		local pos = Vector3.new(side * (24 + j), 0, j * 7 - 22)
		block(lobby, "Pillar", Vector3.new(2, 4 + j, 2), CFrame.new(pos), C.slate)
		disk(lobby, "Lamp", 1.5, 0.36, pos + Vector3.yAxis * (2 + j / 2), C.lilac, true)
	end
end

lobby:PivotTo(lobby:GetPivot() + Vector3.yAxis * T.Match.plazaHeight)

local kit: Types.StageKit = {
	model = function(name: string)
		return model(name)
	end,
	block = block,
	disk = disk,
	plank = plank,
	pose = pose,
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
