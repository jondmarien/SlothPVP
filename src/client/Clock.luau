--!strict
-- The round's grandfather clock: the real model, floated in the world just in front of the camera so it takes the hour's
-- light, and sized by its share of the screen so it is never too big on a phone. Client only and purely for show.
-- A part keeps its template's rotation: Open Cloud imports face backward, so their .rbxm files store a half turn.
-- `Clock.show` returns false until the meshes are imported (assets/models/ClockMeshes), and Presentation draws a flat one.
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local Content = game:GetService("ContentProvider")
local Storage = game:GetService("ReplicatedStorage")
local Modules = require(game.ReplicatedStorage.SlothModules)
local Kit = require(script.Parent.Vfx.Kit)
local S, fits = Modules.Config, Modules.MeshFit
local K, Manifest = S.Clock, S.MeshManifest
local STEP = "GrandfatherClock"

local Clock = {}
type Pose = { hour: number, minute: number, swing: number }

local templates: { [string]: MeshPart }? = nil
local warned = false
local function find(): { [string]: MeshPart }?
	if templates then
		return templates
	end
	local folder = Storage:FindFirstChild("ClockMeshes")
	local found: { [string]: MeshPart } = {}
	for _, d in if folder then folder:GetDescendants() else {} do
		if d:IsA("MeshPart") and table.find(K.parts, d.Name) then
			if fits(d.Size, Manifest[d.Name].size) then
				found[d.Name] = d
			elseif not warned then
				warned = true
				warn(`{d.Name} is {d.Size} but was built {Manifest[d.Name].size}: check the import rotation.`)
			end
		end
	end
	for _, name in K.parts do
		if not found[name] then
			return nil
		end
	end
	templates = found
	return found
end

-- How a part has moved from where it was modelled, relative to the centre of the dial. The front faces -Z, so turning
-- about +Z is clockwise to someone looking at the dial.
function Clock.moved(name: string, pose: Pose, scale: number): CFrame
	if name == "Clock_HourHand" then
		return CFrame.Angles(0, 0, math.rad(pose.hour))
	elseif name == "Clock_MinuteHand" then
		return CFrame.Angles(0, 0, math.rad(pose.minute))
	elseif name == "Clock_Pendulum" then
		local pivot = CFrame.new(K.pivot * scale)
		return pivot * CFrame.Angles(0, 0, math.rad(pose.swing)) * pivot:Inverse()
	end
	return CFrame.identity
end

-- The dial's centre in the world, and the clock's scale, for a clock `tall` pixels high and `x`, `y` pixels right of and
-- above the middle of the view.
function Clock.place(cam: CFrame, fov: number, viewHeight: number, tall: number, x: number, y: number, yaw: number)
	local studs = 2 * K.distance * math.tan(math.rad(fov) / 2) / viewHeight -- per pixel, at that distance
	local scale = tall * studs / K.height
	local at = cam * CFrame.new(x * studs, y * studs, -K.distance) * CFrame.Angles(0, math.pi + math.rad(yaw), 0)
	return at * CFrame.new(-K.middle * scale), scale
end

local stop: (() -> ())? = nil
function Clock.show(screen: ScreenGui, angle: number, color: Color3, seconds: number): boolean
	local source = find()
	if not source then
		return false
	end
	if stop then
		stop()
	end
	local model = Instance.new("Model")
	model.Name = STEP
	local parts: { [string]: MeshPart } = {}
	for _, name in K.parts do
		local p = source[name]:Clone()
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.Parent = model
		parts[name] = p
	end
	-- Late rounds are dark, so it carries a little light of its own in the round's colour.
	local lamp = Instance.new("Attachment")
	lamp.Position = Vector3.new(0.3, 0.2, -1.2)
	lamp.Parent = parts.Clock_Dial
	local light = Instance.new("PointLight")
	light.Color = S.Theme.cream:Lerp(color, 0.35)
	light.Brightness = 1.6
	light.Range = 4
	light.Shadows = false
	light.Parent = lamp

	local start = os.clock()
	local calm = Kit.calm()
	local ends = seconds + 0.25
	local function step()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local t = os.clock() - start
		local settle = Tween:GetValue(math.min(t / (seconds * 0.6), 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		local turned = Tween:GetValue(math.min(t / ends, 1), Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local grow = 1
		if not calm then
			grow = Tween:GetValue(math.min(t / 0.3, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			grow *= 1 - math.clamp((t - ends + 0.15) / 0.15, 0, 1) ^ 2
		end
		local size, view = screen.AbsoluteSize, cam.ViewportSize
		local l = K.layout(size.X, size.Y)
		-- The interface starts below the top bar, so its middle is a little lower than the view's.
		local base, scale = Clock.place(
			cam.CFrame,
			cam.FieldOfView,
			view.Y,
			l.height * math.max(grow, 0.02),
			l.clockX,
			-(view.Y - size.Y) / 2,
			if calm then K.turn[2] else K.turn[1] + (K.turn[2] - K.turn[1]) * turned
		)
		local pose = {
			hour = angle - 30 * (1 - settle),
			minute = -360 * (1 - settle),
			swing = if calm then 0 else K.swing * math.sin(t / seconds * 3 * math.pi),
		}
		for name, p in parts do
			p.Size = Manifest[name].size * scale
			p.CFrame = base
				* Clock.moved(name, pose, scale)
				* CFrame.new(Manifest[name].center * scale)
				* source[name].CFrame.Rotation
		end
	end
	step()
	model.Parent = workspace
	-- Just after the camera has moved, so the clock never trails behind it.
	Run:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, step)
	local function finish()
		if stop == finish then
			stop = nil
			Run:UnbindFromRenderStep(STEP)
		end
		model:Destroy()
	end
	stop = finish
	task.delay(ends, finish)
	return true
end

-- Fetch the textures early: it is only on screen for a moment, and the first round would show it bare.
task.spawn(function()
	local folder = Storage:WaitForChild("ClockMeshes", 10)
	if folder then
		Content:PreloadAsync(folder:GetDescendants())
	end
end)

return table.freeze(Clock)
