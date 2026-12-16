--!strict
local shared = require(game.ReplicatedStorage.SlothModules).Config
local T, C = shared.Tuning, shared.Theme
local A = T.Arena
local function model(name: string)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = workspace
	return m
end
local lobby = model("Dusk Plaza")
local arena = model("ARENA")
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

-- Tangential planks overlap at the outer ends. The inner ends bound a real hole.
local center = A.center
local theta = 2 * math.pi / A.segments
for i = 1, A.segments do
	local axis = CFrame.new(center) * CFrame.Angles(0, theta * i, 0)
	local function strip(
		name: string,
		inner: number,
		outer: number,
		top: number,
		h: number,
		color: Color3,
		glow: boolean?
	)
		return block(
			arena,
			name,
			Vector3.new(2 * outer * math.tan(theta / 2) + 0.04, h, outer - inner),
			axis * CFrame.new(0, top - h / 2, (inner + outer) / 2),
			color,
			glow
		)
	end
	strip("Deck", A.trapDoorRadius, A.radius, 0, 2, C.slate)
	strip("Rim", A.radius - 1, A.radius, 0.12, 0.55, if i % 8 == 0 then C.cream else C.gold, true)
	strip("Track", 40, 40.28, 0.02, 0.15, C.panel)
	strip("Lip", A.trapDoorRadius, A.trapDoorRadius + 0.65, 0.04, 0.4, C.mint, true)
	if i % 4 == 0 then
		strip("Mark", 52, 57, 0.03, 0.12, C.cream).Size = Vector3.new(0.38, 0.12, 5)
		local h = if i % 8 == 0 then 28 else 14
		local base = axis * CFrame.new(0, -5, 86)
		block(arena, "Monolith", Vector3.new(6, h, 6), base, C.panel)
		block(arena, "Beacon", Vector3.new(6.1, 0.5, 6.1), base * CFrame.new(0, h / 2, 0), C.lilac, true)
	end
end
local door = disk(arena, "Trap Door", A.trapDoorRadius + 0.08, 1, center - Vector3.yAxis * 0.49, C.panel)
local stage = { arena = arena, duel = duel, solo = solo, spawn = spawnPoint }
function stage.setHour(index: number)
	local accent = if index < T.Match.firstDemonTimeRound
		then C.gold
		elseif index == T.Match.firstDemonTimeRound then C.coral
		else C.lilac
	for _, p in arena:GetChildren() do
		if p:IsA("BasePart") then
			if p.Name == "Rim" or p.Name == "Beacon" then
				p.Color = accent
			elseif p.Name == "Deck" then
				p.Color = C.slate:Lerp(C.sky[index].Color, 0.18)
			end
		end
	end
end
function stage.trap(elapsed: number): string
	local phase = elapsed % A.trapDoorCycleSeconds
	local left = A.trapDoorCycleSeconds - phase
	local open = left <= A.trapDoorOpenSeconds
	local warning = not open and left <= A.trapDoorOpenSeconds + A.trapDoorTelegraphSeconds
	door.CanCollide = not open
	door.Transparency = if open then 1 else 0
	door.Color = if warning then (if math.floor(elapsed * 6) % 2 == 0 then C.gold else C.coral) else C.panel
	door.Material = if warning then Enum.Material.Neon else Enum.Material.SmoothPlastic
	return if open then "OPEN" elseif warning then "WARNING" else "CLOSED"
end
return stage
