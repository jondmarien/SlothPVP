--!strict
local Tween = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local S = require(game.ReplicatedStorage.SlothModules).Config
local C, M = S.Theme, S.Tuning.Match
local atmosphere = Lighting:WaitForChild("Atmosphere") :: Atmosphere
local output = Instance.new("AudioDeviceOutput")
output.Parent = script
local player = Instance.new("AudioPlayer")
player.Asset = "rbxasset://sounds/electronicpingshort.wav"
player.Parent = script
local wire = Instance.new("Wire")
wire.SourceInstance = player
wire.TargetInstance = output
wire.Parent = script
local last, lastTrap = -1, "CLOSED"
local function ping(speed: number)
	player.PlaybackSpeed = speed
	player.TimePosition = 0
	player:Play()
end
-- `sloth` is true only when the match is drawn after six rounds and Sloth decides it. Midnight is
-- reserved for that case; otherwise the clock stops at the final round's hour.
local function roundPresentation(round: number, phase: string, trap: string, sloth: boolean?, heading: TextLabel)
	if trap == "WARNING" and lastTrap ~= trap then
		ping(1.4)
	end
	lastTrap = trap
	local midnight = phase == "Result" and sloth == true
	local index = if midnight then M.rounds + 1 else math.clamp(round, 1, M.rounds)
	if index == last then
		return
	end
	last = index
	heading.TextColor3 = C.clock[index]
	heading.BackgroundColor3 = C.cream
	heading.BackgroundTransparency = if index > M.firstDemonTimeRound then 0 else 1
	heading.TextStrokeColor3 = if midnight then C.midnightAura else C.ink
	heading.TextStrokeTransparency = if midnight then 0 else 1
	local duration = TweenInfo.new(M.atmosphereTweenSeconds)
	local clock = if midnight then 24 + M.endClockTime else M.clockTimes[index]
	Tween:Create(Lighting, duration, { ClockTime = clock, Ambient = C.sky[index].Color:Lerp(C.slate, 0.6) }):Play()
	Tween:Create(atmosphere, duration, C.sky[index]):Play()
	if index == M.firstDemonTimeRound then
		ping(0.52)
		local cam = workspace.CurrentCamera
		if cam then
			local fov = cam.FieldOfView
			cam.FieldOfView = fov + 12
			Tween:Create(cam, TweenInfo.new(0.65), { FieldOfView = fov }):Play()
		end
	end
end

-- Called by the existing render loop for both fighters, including the practice bot.
local function protection(root: BasePart)
	local remaining = (root:GetAttribute("InvulnerableUntil") or 0) - time()
	local shield = root:FindFirstChild("RespawnShield") :: Highlight?
	if remaining <= 0 or not root:GetAttribute("Playing") then
		if shield then
			shield:Destroy()
		end
		return
	end
	if not shield then
		shield = Instance.new("Highlight")
		shield.Name = "RespawnShield"
		shield.Adornee = root.Parent
		shield.FillColor = C.mint
		shield.OutlineColor = C.cream
		shield.Parent = root
	end
	shield.FillTransparency = 0.65 + 0.15 * math.cos(remaining * 4 * math.pi)
end

return table.freeze({ round = roundPresentation, protection = protection })
