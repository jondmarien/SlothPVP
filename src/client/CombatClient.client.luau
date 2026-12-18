--!strict
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local present = require(script.Parent.Presentation)
local Modules = require(game.ReplicatedStorage.SlothModules)
local S, Sim = Modules.Config, Modules.Simulation
local C, T = S.Theme, S.Tuning
local seen: { [BasePart]: { [string]: number } } = setmetatable({}, { __mode = "k" }) :: any

local function animate(r: BasePart, duration: number, paint: (number) -> (), cleanup: () -> ())
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = Run.PreRender:Connect(function()
		local t = (os.clock() - start) / duration
		if not r.Parent or not r:GetAttribute("Playing") or t >= 1 then
			conn:Disconnect()
			cleanup()
		else
			paint(t)
		end
	end)
end
local function neon(color: Color3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Parent = workspace
	return p
end
local function tumble(r: BasePart)
	local style = S.Styles[r:GetAttribute("Style")]
	local kind = style.rollKind
	local duration = if kind == "ArcaneShift" then T.Roll.wizardDuration else T.Roll.duration[style.roll]
	local trail = neon(C.styles[style.id])
	trail.Size = Vector3.new(0.42, 0.42, 4)
	local faded: { [BasePart]: number } = {}
	if kind == "ArcaneShift" then
		for _, p in (r.Parent :: Model):GetDescendants() do
			if p:IsA("BasePart") then
				faded[p] = p.LocalTransparencyModifier
				p.LocalTransparencyModifier = 0.76
			end
		end
	end
	animate(r, duration, function(t)
		local angle = t * math.pi * 2
		local cf = r.CFrame
		if kind == "BarrelRoll" then
			cf *= CFrame.Angles(0, 0, angle)
		elseif kind == "SpinDash" then
			cf *= CFrame.Angles(angle * 3, 0, 0)
		elseif kind == "LowGravityRoll" then
			cf *= CFrame.Angles(0, angle, 0)
		elseif kind == "ErraticLunge" then
			cf *= CFrame.Angles(0, math.sin(2 * angle), 0.4)
		elseif kind == "ArcaneShift" then
			trail.Size = Vector3.new(2, 0.3, 9)
		else
			cf *= CFrame.Angles(angle, 0, 0)
		end
		trail.CFrame = cf * CFrame.new(0, -1.9, 1)
		trail.Transparency = 0.15 + t * 0.7
	end, function()
		trail:Destroy()
		for p, old in faded do
			if p.Parent then
				p.LocalTransparencyModifier = old
			end
		end
	end)
end
local function swing(r: BasePart)
	local weapon = S.Weapons[r:GetAttribute("Weapon")]
	local W = T.Weapon
	local reach = W.reach[weapon.reach]
	local angle = math.rad(W.arcDegrees[weapon.arc])
	local startup = weapon.windupSeconds or W.startup[weapon.weight]
	local linger = weapon.lingerSeconds or 0.21
	local arc = neon(if weapon.id == "Hose" or weapon.id == "BoxFan" then C.mint else C.gold)
	local wave: { Part } = {}
	if weapon.id == "Cymbals" then
		table.insert(wave, arc)
		for _ = 2, 8 do
			local segment = neon(C.gold)
			segment.Transparency = 1
			table.insert(wave, segment)
		end
	end
	local origin: CFrame? = nil
	animate(r, startup + linger, function(t)
		local elapsed = t * (startup + linger)
		if elapsed < startup then
			arc.Size = Vector3.new(0.25, 0.22, reach * elapsed / startup + 0.05)
			arc.CFrame = r.CFrame * CFrame.Angles(0, angle * 0.5, 0) * CFrame.new(0, 0, -arc.Size.Z / 2)
			arc.Transparency = 0.4
		else
			local a = (elapsed - startup) / linger
			origin = origin or r.CFrame
			if weapon.id == "Cymbals" then
				-- Trace the expanding front with adjacent chords of the cone's horizontal arc.
				local step = math.rad(W.cymbalsConeDegrees) / #wave
				local radius = reach * a
				local width = 2 * radius * math.sin(step / 2)
				for i, segment in wave do
					local yaw = (i - (#wave + 1) / 2) * step
					segment.Size = Vector3.new(width + 0.04, 0.35, 0.18)
					segment.CFrame = (origin :: CFrame)
						* CFrame.Angles(0, yaw, 0)
						* CFrame.new(0, 0, -radius * math.cos(step / 2))
					segment.Transparency = 0.28 + 0.72 * a
				end
			elseif weapon.id == "BoxFan" or weapon.id == "Hose" then
				arc.Size = Vector3.new(if weapon.id == "BoxFan" then 2 + a * 7 else 1, 2, reach)
				arc.CFrame = (origin :: CFrame) * CFrame.new(0, 0, -reach * (0.5 + a))
			else
				arc.Size = Vector3.new(0.5, 0.45, reach)
				arc.CFrame = r.CFrame * CFrame.Angles(0, angle * (0.5 - a), 0) * CFrame.new(0, 0, -reach / 2)
			end
			arc.Transparency = 0.28 + 0.72 * a
		end
	end, function()
		for i = 2, #wave do
			wave[i]:Destroy()
		end
		arc:Destroy()
	end)
end
-- Placeholder status glow from the same chips the HUD shows: debuffs first, then aura, then role.
local function glow(r: BasePart)
	local chips = Sim.status(r, time())
	local pick = nil
	for _, chip in chips do
		if chip.ends > 0 or not pick then
			pick = chip
		end
	end
	local aura = r:FindFirstChild("StatusGlow") :: Highlight?
	if not pick or not r:GetAttribute("Playing") then
		if aura then
			aura:Destroy()
		end
		return
	end
	if not aura then
		aura = Instance.new("Highlight")
		aura.Name = "StatusGlow"
		aura.Adornee = r.Parent
		aura.FillTransparency = 1
		aura.Parent = r
	end
	(aura :: Highlight).OutlineColor = (C.status :: any)[pick.key] or C.cream
end
-- One-shot bursts: Lust tag blast, Gluttony throw-up, Wrath bolt impact.
local function burst(r: BasePart, color: Color3, size: number, duration: number)
	local spark = neon(color)
	spark.Shape = Enum.PartType.Ball
	spark.Position = r.Position
	animate(r, duration, function(t)
		spark.Size = Vector3.one * (1 + size * t)
		spark.Transparency = t
	end, function()
		spark:Destroy()
	end)
end
local BURSTS = {
	TagAt = { color = C.status.Lovestruck, size = 14, duration = 0.45 },
	ThrowUpAt = { color = C.status.Fat, size = 6, duration = 0.35 },
	BoltAt = { color = C.gold, size = 4, duration = 0.25 },
}
local function watch(c: Model?)
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then
		return
	end
	present.protection(r)
	glow(r)
	if not r:GetAttribute("Playing") then
		return
	end
	local events = seen[r] or {}
	seen[r] = events
	for key, fx in BURSTS do
		local stamp = Sim.effects(r):GetAttribute(key) or 0
		if stamp > (events[key] or 0) and math.abs(time() - stamp) < 0.55 then
			events[key] = stamp
			burst(r, fx.color, fx.size, fx.duration)
		end
	end
	for _, key in { "RollAt", "SwingAt", "HitAt" } do
		local stamp = r:GetAttribute(key) or 0
		if stamp > 0 and stamp > (events[key] or 0) + 0.1 and math.abs(time() - stamp) < 0.55 then
			events[key] = stamp
			if key == "RollAt" then
				tumble(r)
			elseif key == "SwingAt" then
				swing(r)
			else
				local spark = neon(C.coral)
				spark.Shape = Enum.PartType.Ball
				spark.Position = r.Position
				animate(r, 0.18, function(t)
					spark.Size = Vector3.one * (1 + 5 * t)
					spark.Transparency = t
				end, function()
					spark:Destroy()
				end)
			end
		end
	end
end
Run.PreRender:Connect(function()
	for _, p in Players:GetPlayers() do
		watch(p.Character)
	end
	watch(workspace:FindFirstChild("Practice Bot") :: Model?)
end)
