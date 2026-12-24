--!strict
-- Effects for the Sin modes and their stages: Greed apples, Wrath bolts and debuffs, the ARENA trap door, OBBY lava.
-- Props are found by the tags the server sets (VfxApple, VfxBolt); everything else reads state that already replicates.
local Tags = game:GetService("CollectionService")
local S = require(game.ReplicatedStorage.SlothModules).Config
local Sim = require(game.ReplicatedStorage.SlothModules).Simulation
local Kit = require(script.Parent.Kit)
local FighterState = require(script.Parent.Parent.FighterState)
local V, C, T = S.Vfx, S.Theme, S.Tuning
local A = T.Arena

local ModeFx = {}

-- A tagged prop and the emitters that follow it. Effects live on their own attachments, so they outlast the prop.
type Prop = {
	kind: string,
	at: Attachment,
	last: Vector3,
	emitter: ParticleEmitter,
	light: PointLight?,
	outline: Highlight?,
	trail: Trail?,
	low: Attachment?,
	high: Attachment?,
	armed: boolean,
	born: number,
}
local apples: { [Model]: Prop } = {}
local bolts: { [Model]: Prop } = {}

local function lamp(parent: Attachment, color: Color3, reach: number, brightness: number): PointLight
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = reach
	l.Brightness = brightness
	l.Parent = parent
	return l
end
local function retire(p: Prop)
	p.emitter.Enabled = false
	if p.light then
		p.light:Destroy()
	end
	if p.outline then
		p.outline:Destroy()
	end
	if p.trail then
		p.trail.Enabled = false
	end
	task.delay(1.5, function()
		for _, a in { p.at, p.low, p.high } :: { Attachment? } do
			if a then
				a:Destroy()
			end
		end
	end)
end
-- Whether a fighter was close enough to be the reason a prop vanished (a pickup or a hit, not the round ending).
local function taken(pos: Vector3, reach: number): boolean
	for _, s in FighterState.list() do
		if s.playing and (s.root.Position - pos).Magnitude <= reach then
			return true
		end
	end
	return false
end

local function watch(tag: string, set: { [Model]: Prop }, make: (Model) -> Prop, gone: (Prop) -> ())
	local function added(m: Instance)
		if m:IsA("Model") and not set[m] and m:IsDescendantOf(workspace) then
			set[m] = make(m)
		end
	end
	Tags:GetInstanceAddedSignal(tag):Connect(added)
	Tags:GetInstanceRemovedSignal(tag):Connect(function(m)
		local p = set[m :: Model]
		if p then
			set[m :: Model] = nil
			gone(p)
			retire(p)
		end
	end)
	for _, m in Tags:GetTagged(tag) do
		added(m)
	end
end
watch("VfxApple", apples, function(m)
	local pos = m:GetPivot().Position
	local at = Kit.attachment(CFrame.new(pos))
	return {
		kind = "Apple",
		at = at,
		last = pos,
		emitter = Kit.emitter(V.looks.AppleGlow, at),
		armed = false,
		born = time(),
	}
end, function(p)
	if p.armed and taken(p.last, T.Greed.applePickupRadius * 2) then
		Kit.burst("AppleBurst", Kit.facing(p.last))
		Kit.burst("AppleJuice", Kit.facing(p.last))
		Kit.burst("Ring", Kit.facing(p.last))
		Kit.flare(p.last, C.gold, 18, 4, 0.35)
	end
end)
watch("VfxBolt", bolts, function(m)
	local kind = m:GetAttribute("Kind") or "Oil"
	local pos = m:GetPivot().Position
	local at, low, high =
		Kit.attachment(CFrame.new(pos)), Kit.attachment(CFrame.new(pos)), Kit.attachment(CFrame.new(pos))
	local trail = Kit.ribbon(low, high, V.looks[kind .. "Trail"].color, 0.35)
	local emitter = Kit.emitter(V.looks[kind .. "Trail"], at)
	emitter.Enabled = true
	trail.Enabled = true
	return {
		kind = kind,
		at = at,
		low = low,
		high = high,
		last = pos,
		emitter = emitter,
		trail = trail,
		light = if kind == "Shocked" then lamp(at, C.status.Shocked, 12, 2) else nil,
		armed = true,
		born = time(),
	}
end, function(p)
	if taken(p.last, T.Wrath.hitRadius + 3) then
		Kit.burst(p.kind .. "Splash", Kit.facing(p.last))
		if p.kind == "Shocked" then
			Kit.flare(p.last, C.status.Shocked, 16, 4, 0.25)
		end
	end
end)

local function updateProps(now: number)
	for m, p in apples do
		local pos = m:GetPivot().Position
		p.last = pos
		p.at.WorldCFrame = CFrame.new(pos)
		if not p.armed and m:GetAttribute("Armed") == true then
			p.armed = true
			p.emitter.Enabled = true
			p.light = lamp(p.at, C.gold, 11, 1.5)
			local outline = Instance.new("Highlight")
			outline.Name = "AppleArmed"
			outline.Adornee = m
			outline.FillColor = C.gold
			outline.OutlineColor = C.cream
			outline.DepthMode = Enum.HighlightDepthMode.Occluded
			outline.Parent = Kit.host
			p.outline = outline
			Kit.burst("AppleLand", Kit.facing(pos - Vector3.yAxis))
		end
		if p.armed and p.light and p.outline then
			-- The armed pulse: about one beat a second, slower than the trap door's warning flash.
			local beat = 0.5 + 0.5 * math.sin((now - p.born) * 6.5)
			p.light.Brightness = 1 + 1.8 * beat
			p.outline.FillTransparency = 0.95 - 0.3 * beat
			p.outline.OutlineTransparency = 0.6 - 0.45 * beat
		end
	end
	for m, p in bolts do
		local cf = m:GetPivot()
		p.last = cf.Position
		p.at.WorldCFrame = cf * CFrame.new(0, 0, 0.8) * CFrame.Angles(0, math.pi, 0)
		if p.low and p.high then
			-- The lightning spins, so its ribbon twists into a corkscrew.
			p.low.WorldCFrame = cf * CFrame.new(0, -0.55, 0.6)
			p.high.WorldCFrame = cf * CFrame.new(0, 0.55, 0.6)
		end
		if p.light then
			p.light.Brightness = 1.4 + math.noise(now * 18, p.born) * 1.6
		end
	end
end

-- Debuffs on a fighter: drips for Oil and Glue, sparks and a crawling arc for Shocked.
type Aura = {
	at: Attachment,
	feet: Attachment,
	emitters: { [string]: ParticleEmitter },
	arc: Beam,
	a: Attachment,
	b: Attachment,
	next: number,
}
local auras: { [Model]: Aura } = {}
local KINDS = { "Oil", "Glue", "Shocked" }
local LIMBS = { "Head", "LeftHand", "RightHand", "LeftFoot", "RightFoot", "UpperTorso", "LowerTorso", "LeftLowerLeg" }
local rng = Random.new()
local function dress(): Aura
	local at, feet, a, b = Kit.attachment(), Kit.attachment(), Kit.attachment(), Kit.attachment()
	local emitters = {}
	for _, kind in KINDS do
		-- Glue pools round the feet, since it is the jump it takes away.
		emitters[kind] = Kit.emitter(V.looks[kind .. "Aura"], if kind == "Glue" then feet else at)
	end
	local arc = Instance.new("Beam")
	arc.Attachment0, arc.Attachment1 = a, b
	arc.Color = ColorSequence.new(C.status.Shocked, C.cream)
	arc.Width0, arc.Width1 = 0.14, 0.05
	arc.Segments = 6
	arc.FaceCamera = true
	arc.LightEmission = 1
	arc.LightInfluence = 0
	arc.Enabled = false
	arc.Parent = a
	return { at = at, feet = feet, emitters = emitters, arc = arc, a = a, b = b, next = 0 }
end
local function updateAuras(now: number)
	local states = FighterState.list()
	for model, aura in auras do
		if not states[model] then
			for _, x in { aura.at, aura.feet, aura.a, aura.b } do
				x:Destroy()
			end
			auras[model] = nil
		end
	end
	for model, s in states do
		local effects = Sim.effects(s.root)
		local aura = auras[model]
		for _, kind in KINDS do
			local on = s.playing and now < (effects:GetAttribute(kind .. "Until") or 0) and Kit.near(s.root.Position)
			if on and not aura then
				aura = dress()
				auras[model] = aura
			end
			if aura then
				aura.emitters[kind].Enabled = on
				if kind == "Shocked" then
					aura.arc.Enabled = on
				end
			end
		end
		if aura then
			aura.at.WorldCFrame = CFrame.new(s.root.Position)
			aura.feet.WorldCFrame = CFrame.new(s.feet + Vector3.yAxis * 0.4)
			if aura.arc.Enabled and now >= aura.next then
				-- Jump the spark between two random limbs a dozen times a second.
				aura.next = now + (if Kit.calm() then 0.35 else 0.08)
				local from = model:FindFirstChild(LIMBS[rng:NextInteger(1, #LIMBS)]) :: BasePart?
				local to = model:FindFirstChild(LIMBS[rng:NextInteger(1, #LIMBS)]) :: BasePart?
				if from and to and from ~= to then
					aura.a.WorldCFrame = CFrame.new(from.Position)
						* CFrame.Angles(0, rng:NextNumber(-3, 3), rng:NextNumber(-3, 3))
					aura.b.WorldCFrame = CFrame.new(to.Position)
						* CFrame.Angles(0, rng:NextNumber(-3, 3), rng:NextNumber(-3, 3))
					aura.arc.CurveSize0, aura.arc.CurveSize1 = rng:NextNumber(-2, 2), rng:NextNumber(-2, 2)
				end
			end
		end
	end
end

-- ARENA trap door: embers and a pulsing glow round the plate's rim as a warning, then dust and shards when it drops.
type Door = { state: string, rim: { ParticleEmitter }, burst: { ParticleEmitter }, lights: { PointLight } }
local door: Door = { state = "CLOSED", rim = {}, burst = {}, lights = {} }
local function rimPose(i: number, n: number, tilt: number): CFrame
	local a = i / n * 2 * math.pi
	local out = Vector3.new(math.cos(a), 0, math.sin(a))
	return Kit.facing(A.center + out * A.trapDoorRadius + Vector3.yAxis * 0.3, Vector3.yAxis - out * tilt)
end
function ModeFx.trapDoor(state: string)
	if state == door.state then
		return
	end
	door.state = state
	if state == "WARNING" and #door.rim == 0 then
		for i = 1, V.doorEmitters do
			local at = Kit.attachment(rimPose(i, V.doorEmitters, 0))
			table.insert(door.rim, Kit.emitter(V.looks.DoorEmbers, at))
			table.insert(door.burst, Kit.emitter(V.looks.DoorDust, Kit.attachment(rimPose(i, V.doorEmitters, 0.9))))
			table.insert(door.burst, Kit.emitter(V.looks.DoorShards, Kit.attachment(rimPose(i, V.doorEmitters, 0.5))))
			if i % 4 == 0 then
				table.insert(door.lights, lamp(at, C.coral, 26, 0))
			end
		end
	end
	for _, e in door.rim do
		e.Enabled = state == "WARNING"
	end
	if state == "OPEN" then
		for _, e in door.burst do
			e:Emit(math.max(1, math.round(6 * Kit.scale())))
		end
		Kit.flare(A.center - Vector3.yAxis * 4, C.coral, 45, 4, 0.7)
	end
end
local function updateDoor(now: number)
	local calm = Kit.calm()
	for i, l in door.lights do
		local pulse = if calm then 0 else math.sin(now * 9 + i * 0.4)
		l.Brightness = if door.state == "WARNING" then 1.5 + 1.5 * pulse else 0
	end
	-- The server flashes the whole door gold and coral, in neon only while it warns. Reduce Motion holds it on coral.
	if calm then
		local arena = workspace:FindFirstChild("ARENA")
		local plate = arena and arena:FindFirstChild("Trap Door")
		if plate and plate:IsA("BasePart") and plate.Material == Enum.Material.Neon then
			plate.Color = C.coral
		end
	end
end

-- ROYALE: the server blinks the ring that is about to crumble. Reduce Motion holds it lit, then puts its colour back
-- here: if the warning ended on a dark blink, the server has no change left to send.
local held: { [BasePart]: Color3 } = {}
local function updateRing()
	local calm = Kit.calm()
	for p, color in held do
		if not calm or not p:IsDescendantOf(workspace) or not p:GetAttribute("Crumbling") then
			p.Color, p.Material = color, Enum.Material.SmoothPlastic
			held[p] = nil
		end
	end
	local royale = calm and workspace:FindFirstChild("ROYALE")
	if not royale then
		return
	end
	for _, p in royale:GetChildren() do
		local color = p:GetAttribute("Crumbling")
		if color and p:IsA("BasePart") then
			held[p] = color
			p.Color, p.Material = C.stages.Royale.crumble, Enum.Material.Neon
		end
	end
end

-- OBBY: embers and heat haze rising off the lava round the island, only while that stage is in the world.
local lava: { BasePart } = {}
local function setLava(on: boolean)
	if on == (#lava > 0) then
		return
	end
	for _, p in lava do
		p:Destroy()
	end
	table.clear(lava)
	if not on then
		return
	end
	for i = 1, V.lavaEmitters do
		local a = i / V.lavaEmitters * 2 * math.pi
		local p = Instance.new("Part")
		p.Name = "LavaFx"
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Transparency = 1
		-- The part's front faces up, so the emitters spray out of the lava across the whole patch.
		p.Size = Vector3.new(44, 34, 1)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		p.CFrame = CFrame.lookAlong(A.center + out * (A.radius + 22) - Vector3.yAxis * 11.5, Vector3.yAxis, out)
		Kit.emitter(V.looks.LavaEmbers, p).Enabled = true
		Kit.emitter(V.looks.LavaHaze, p).Enabled = not Kit.calm()
		p.Parent = Kit.host
		table.insert(lava, p)
	end
end

function ModeFx.update()
	local now = time()
	updateProps(now)
	updateAuras(now)
	updateDoor(now)
	updateRing()
	setLava(workspace:FindFirstChild("OBBY") ~= nil)
	if door.state ~= "CLOSED" and not workspace:FindFirstChild("ARENA") then
		ModeFx.trapDoor("CLOSED")
	end
end

return table.freeze(ModeFx)
