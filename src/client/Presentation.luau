--!strict
local Tween = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local S = require(game.ReplicatedStorage.SlothModules).Config
local Kit = require(script.Parent.Vfx.Kit)
local ModeFx = require(script.Parent.Vfx.ModeFx)
local Clock = require(script.Parent.Clock)
local C, M, G = S.Theme, S.Tuning.Match, S.Grade
local atmosphere = Lighting:WaitForChild("Atmosphere") :: Atmosphere
-- Post-processing the per-hour grade drives (declared in default.project.json; made here if missing).
local function effect<T>(class: string, name: string): T
	local found = Lighting:FindFirstChild(name)
	if found and found.ClassName == class then
		return found :: any
	end
	local made = Instance.new(class :: any)
	made.Name = name
	made.Parent = Lighting
	return made :: any
end
local grade = effect("ColorCorrectionEffect", "Grade") :: ColorCorrectionEffect
local bloom = effect("BloomEffect", "Bloom") :: BloomEffect
local sunRays = effect("SunRaysEffect", "SunRays") :: SunRaysEffect
bloom.Size, bloom.Threshold = G.bloomSize, G.bloomThreshold
sunRays.Spread = G.sunRaysSpread
local function scaled(c: Color3, k: number): Color3
	return Color3.new(math.min(c.R * k, 1), math.min(c.G * k, 1), math.min(c.B * k, 1))
end
-- The default blue skybox turns the warm ramp olive, so each hour gets its own gradient skybox.
local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
sky.Parent = Lighting
local function setSkybox(index: number)
	local f = C.skybox.hours[index]
	sky.SkyboxBk, sky.SkyboxFt, sky.SkyboxLf, sky.SkyboxRt = f.side, f.side, f.side, f.side
	sky.SkyboxUp = f.up
	sky.SkyboxDn = C.skybox.down
end
setSkybox(1)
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
local lastStage: string? = nil
local function roundPresentation(
	round: number,
	phase: string,
	trap: string,
	sloth: boolean?,
	heading: TextLabel,
	stage: string?
)
	if trap == "WARNING" and lastTrap ~= trap then
		ping(1.4)
	end
	lastTrap = trap
	-- ROYALE reports its crumbling rings through the same field; only ARENA has a door.
	ModeFx.trapDoor(if stage == "Arena" then trap else "CLOSED")
	local midnight = phase == "Result" and sloth == true
	local index = if midnight then M.rounds + 1 else math.clamp(round, 1, M.rounds)
	if index == last and stage == lastStage then
		return
	end
	last = index
	lastStage = stage
	heading.TextColor3 = C.titleCards[index]
	heading.BackgroundColor3 = C.cream
	heading.BackgroundTransparency = if index > M.firstDemonTimeRound then 0 else 1
	heading.TextStrokeColor3 = if midnight then C.midnightAura else C.ink
	heading.TextStrokeTransparency = if midnight then 0 else 1
	local duration = TweenInfo.new(M.atmosphereTweenSeconds)
	local clock = if midnight then 24 + M.endClockTime else M.clockTimes[index]
	-- Per-stage palette: a light tint over the hour's ambient, from Theme.stages.
	local palette = stage and (C.stages :: any)[stage]
	local ambient = C.sky[index].Color:Lerp(C.slate, 0.6)
	if palette then
		ambient = ambient:Lerp(palette.tint, 0.15)
	end
	-- The hour's grade (Config/Grade.luau): outdoor fill and sun tint from the low-sky colour, then the screen.
	local g = G.hours[index]
	local low = C.sky[index].Color
	local outdoor = Color3.new(g.outdoor, g.outdoor, g.outdoor):Lerp(scaled(low, g.outdoor * 1.4), g.shadowTint)
	Tween:Create(Lighting, duration, {
		ClockTime = clock,
		Ambient = ambient,
		OutdoorAmbient = outdoor,
		ColorShift_Top = scaled(low, g.sunTint),
		ExposureCompensation = g.exposure,
	}):Play()
	Tween:Create(atmosphere, duration, C.sky[index]):Play()
	Tween:Create(grade, duration, {
		Contrast = g.contrast,
		Saturation = g.saturation,
		TintColor = Color3.new(1, 1, 1):Lerp(low, g.screenTint),
	}):Play()
	Tween:Create(bloom, duration, { Intensity = g.bloom }):Play()
	Tween:Create(sunRays, duration, { Intensity = g.sunRays }):Play()
	setSkybox(index)
	if index == M.firstDemonTimeRound then
		ping(0.52)
		local cam = workspace.CurrentCamera
		if cam and not Kit.calm() then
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

-- The flat clock drawn until the model is imported: 140 x 300 design pixels, scaled to the layout's height.
local function drawn(parent: Frame, tall: number, angle: number, seconds: number)
	local F = C.clockFace
	local root = Instance.new("Frame")
	root.Name = "FlatClock"
	root.AnchorPoint = Vector2.new(0, 0.5)
	root.Position = UDim2.fromScale(0, 0.5)
	root.Size = UDim2.fromOffset(140, 300)
	root.BackgroundTransparency = 1
	local scale = Instance.new("UIScale")
	scale.Scale = tall / 300
	scale.Parent = root
	local function box(name: string, into: Instance, x: number, y: number, w: number, h: number, color: Color3)
		local f = Instance.new("Frame")
		f.Name = name
		f.Position = UDim2.fromOffset(x, y)
		f.Size = UDim2.fromOffset(w, h)
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.Parent = into
		return f
	end
	local case = box("Case", root, 0, 10, 140, 280, F.case)
	Instance.new("UICorner").Parent = case
	local face = box("Face", case, 15, 15, 110, 110, F.face)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = face
	local function hand(name: string, length: number, width: number, from: number)
		local pivot = box(name, face, 55, 55, 0, 0, F.hands)
		pivot.Rotation = from
		box("Arm", pivot, -width / 2, -length, width, length, F.hands)
		return pivot
	end
	local hourHand = hand("Hour", 30, 6, angle - 30)
	local minuteHand = hand("Minute", 44, 3, -360)
	local pendulum = box("Pendulum", case, 69, 135, 2, 0, F.hands)
	pendulum.AnchorPoint = Vector2.new(0.5, 0)
	box("Bob", pendulum, -12, 110, 24, 24, C.gold)
	pendulum.Rotation = -18
	root.Parent = parent
	local ease = TweenInfo.new(seconds * 0.6, Enum.EasingStyle.Back)
	Tween:Create(hourHand, ease, { Rotation = angle }):Play()
	Tween:Create(minuteHand, ease, { Rotation = 0 }):Play()
	local beat = TweenInfo.new(seconds / 3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	Tween:Create(pendulum, beat, { Rotation = 18 }):Play()
end

-- The hour hand ticks to this round's hour while the pendulum swings, and the mode's icon and title card appear beside the
-- clock, the title in the round's colour. Midnight is black text with a crimson aura. Client only; it never decides gameplay timing (the
-- server's Intro phase does).
local function cutscene(screen: ScreenGui, index: number, title: string, image: string)
	local seconds = M.cutsceneSeconds
	local l = S.Clock.layout(screen.AbsoluteSize.X, screen.AbsoluteSize.Y)
	local root = Instance.new("Frame")
	root.Name = "Cutscene"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(l.height * 1.3, l.height)
	root.BackgroundTransparency = 1
	-- 12-hour dial angle for this round's ClockTime (Midnight = 12 o'clock).
	local hour = if index > M.rounds then 24 + M.endClockTime else M.clockTimes[index]
	local angle = (hour % 12) * 30
	if not Clock.show(screen, angle, C.titleCards[math.min(index, M.rounds)], seconds) then
		drawn(root, l.height, angle, seconds)
	end
	local card = Instance.new("TextLabel")
	card.Name = "TitleCard"
	card.AnchorPoint = Vector2.new(0, 0.5)
	card.Position = UDim2.new(0.5, l.titleX, l.titleY, 0)
	card.Size = UDim2.fromOffset(l.titleWidth, l.titleHeight)
	card.BackgroundTransparency = 1
	card.FontFace = C.fonts.display
	card.TextScaled = true
	card.Text = title
	card.TextColor3 = C.titleCards[index]
	card.TextTransparency = 1
	card.Parent = root
	if index > M.rounds then
		local aura = Instance.new("UIStroke")
		aura.Color = C.midnightAura
		aura.Thickness = 4
		aura.Parent = card
	else
		card.TextStrokeColor3 = C.ink
		card.TextStrokeTransparency = 0.4
	end
	local icon = Instance.new("ImageLabel")
	icon.Name = "ModeIcon"
	icon.AnchorPoint = Vector2.new(0.5, 1)
	icon.Position = UDim2.new(0.5, l.titleX + l.titleWidth / 2, l.titleY, -l.titleHeight / 2)
	icon.Size = UDim2.fromOffset(l.icon, l.icon)
	icon.BackgroundTransparency = 1
	icon.Image = image
	icon.ImageTransparency = 1
	icon.Parent = root
	root.Parent = screen
	Tween:Create(card, TweenInfo.new(seconds * 0.3), { TextTransparency = 0 }):Play()
	Tween:Create(icon, TweenInfo.new(seconds * 0.3), { ImageTransparency = 0 }):Play()
	ping(if index > M.rounds then 0.4 else 0.8)
	task.delay(seconds + 0.25, function()
		root:Destroy()
	end)
end

return table.freeze({ round = roundPresentation, protection = protection, cutscene = cutscene })
