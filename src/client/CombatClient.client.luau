--!strict
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local present = require(script.Parent.Presentation)
local WeaponFx = require(script.Parent.Vfx.WeaponFx)
local StyleFx = require(script.Parent.Vfx.StyleFx)
local ModeFx = require(script.Parent.Vfx.ModeFx)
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
-- The Wizard fades out for the length of its arcane shift. Every other roll, the Robot's
-- thruster roll included, is StyleFx's flames and trail plus the pose layer's roll pose.
local function shift(r: BasePart)
	if S.Styles[r:GetAttribute("Style")].rollKind ~= "ArcaneShift" then
		return
	end
	local faded: { [BasePart]: number } = {}
	for _, p in (r.Parent :: Model):GetDescendants() do
		if p:IsA("BasePart") then
			faded[p] = p.LocalTransparencyModifier
			p.LocalTransparencyModifier = 0.76
		end
	end
	animate(r, T.Roll.wizardDuration, function() end, function()
		for p, old in faded do
			if p.Parent then
				p.LocalTransparencyModifier = old
			end
		end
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
-- One-shot bursts: Lust tag blast and Gluttony throw-up. Bolt impacts are ModeFx's splashes.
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
				shift(r)
			elseif key == "SwingAt" then
				WeaponFx.swing(r, r:GetAttribute("Weapon"))
			else
				WeaponFx.hit(r)
			end
		end
	end
end
Run.PreRender:Connect(function()
	for _, p in Players:GetPlayers() do
		watch(p.Character)
	end
	watch(workspace:FindFirstChild("Practice Bot") :: Model?)
	StyleFx.update()
	ModeFx.update()
end)
