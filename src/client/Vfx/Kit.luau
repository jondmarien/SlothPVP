--!strict
-- Building blocks for every effect: emitters from Config.Vfx looks, one-shot bursts, lights, swing arcs and frame
-- animations. Effects hang off one client-only part, never off gameplay parts, so StreamingEnabled cannot take
-- them away half-built and nothing here is part of the predicted simulation.
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local Modules = require(game.ReplicatedStorage.SlothModules)
local V, PoseMath = Modules.Config.Vfx, Modules.PoseMath

local Kit = {}
export type Look = typeof(V.looks.Flash)

local host = Instance.new("Part")
host.Name = "SlothFx"
host.Anchored = true
host.CanCollide = false
host.CanTouch = false
host.CanQuery = false
host.Transparency = 1
host.Size = Vector3.one * 0.05
host.Parent = workspace
Kit.host = host

-- Reduce Motion drops flashes and rings; touch devices get fewer particles.
function Kit.calm(): boolean
	return Gui.ReducedMotionEnabled
end
local touch = Input.TouchEnabled and not Input.KeyboardEnabled
function Kit.scale(): number
	return (if touch then V.touchScale else 1) * (if Kit.calm() then V.reducedScale else 1)
end
function Kit.near(pos: Vector3): boolean
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - pos).Magnitude < V.range
end

-- Runs `paint` with 0-1 progress each frame, then `cleanup` once. Returns a function that ends it early.
function Kit.animate(seconds: number, paint: (number) -> (), cleanup: (() -> ())?): () -> ()
	local start = os.clock()
	local conn: RBXScriptConnection
	local function finish()
		if conn.Connected then
			conn:Disconnect()
			if cleanup then
				cleanup()
			end
		end
	end
	conn = Run.PreRender:Connect(function()
		local t = (os.clock() - start) / seconds
		if t >= 1 then
			finish()
		else
			paint(t)
		end
	end)
	return finish
end

function Kit.attachment(cf: CFrame?): Attachment
	local a = Instance.new("Attachment")
	a.Parent = host
	if cf then
		a.WorldCFrame = cf
	end
	return a
end

local function range(pair: { number }): NumberRange
	return NumberRange.new(pair[1], pair[2])
end
local function ramp(pair: { number }): NumberSequence
	return NumberSequence.new(pair[1], pair[2])
end
local DEFAULT_FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.6, 0.15),
	NumberSequenceKeypoint.new(1, 1),
})
-- An emitter that sprays along its attachment's front (-Z). Starts switched off.
function Kit.emitter(look: Look, parent: Instance): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Texture = look.texture
	e.Color = ColorSequence.new(look.color, look.color2 or look.color)
	e.Lifetime = range(look.life)
	e.Speed = range(look.speed)
	e.Size = ramp(look.size)
	e.Transparency = if look.fade then ramp(look.fade) else DEFAULT_FADE
	e.EmissionDirection = Enum.NormalId.Front
	local spread = look.spread or 0
	e.SpreadAngle = Vector2.new(spread, spread)
	e.Acceleration = Vector3.yAxis * (look.gravity or 0)
	e.Drag = look.drag or 0
	e.Rate = (look.rate or 0) * Kit.scale()
	e.LightEmission = look.light or 0
	e.LightInfluence = look.lit or 0
	e.LockedToPart = look.locked == true
	if look.streak then
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Squash = NumberSequence.new(1.5)
	elseif look.flat then
		e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	else
		e.Rotation = NumberRange.new(0, 360)
	end
	if look.spin then
		e.RotSpeed = NumberRange.new(-look.spin, look.spin)
	end
	e.Parent = parent
	return e
end

-- Bursts reuse three emitters per look, so rapid hits never create instances and two in one frame do not collide.
type Pool = { at: number, list: { ParticleEmitter } }
local pools: { [string]: Pool } = {}
local function poolFor(name: string): Pool
	local pool = pools[name]
	if pool then
		return pool
	end
	local made: Pool = { at = 0, list = {} }
	for i = 1, 3 do
		made.list[i] = Kit.emitter(V.looks[name], Kit.attachment())
	end
	pools[name] = made
	return made
end
local LOUD = { Flash = true, Ring = true, JumpRing = true }
function Kit.burst(name: string, cf: CFrame, amount: number?)
	if not Kit.near(cf.Position) or (LOUD[name] and Kit.calm()) then
		return
	end
	local look = V.looks[name]
	local pool = poolFor(name)
	pool.at = pool.at % 3 + 1
	local e = pool.list[pool.at];
	(e.Parent :: Attachment).WorldCFrame = cf
	e:Emit(math.max(1, math.round((look.count or 1) * (amount or 1) * (if LOUD[name] then 1 else Kit.scale()))))
end

-- A CFrame at `pos` whose front points along `dir`; straight up by default.
function Kit.facing(pos: Vector3, dir: Vector3?): CFrame
	local d = if dir and dir.Magnitude > 0.01 then dir.Unit else Vector3.yAxis
	return CFrame.lookAlong(pos, d, if math.abs(d.Y) > 0.99 then Vector3.zAxis else Vector3.yAxis)
end

-- A light that flares and dies.
function Kit.flare(pos: Vector3, color: Color3, reach: number, brightness: number, seconds: number)
	if not Kit.near(pos) or Kit.calm() then
		return
	end
	local a = Kit.attachment(CFrame.new(pos))
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = reach
	light.Brightness = brightness
	light.Parent = a
	Kit.animate(seconds, function(t)
		light.Brightness = brightness * (1 - t) ^ 2
	end, function()
		a:Destroy()
	end)
end

export type Arc = { place: (CFrame, number, number, number) -> (), destroy: () -> () }
-- A glowing crescent. `place(origin, radius, angle, alpha)` lays it across `angle` radians in front of `origin`;
-- alpha 0 is invisible.
function Kit.arc(color: Color3, edge: Color3, width: number): Arc
	local a0, a1 = Kit.attachment(), Kit.attachment()
	local function strip(c: Color3, w: number, light: number): Beam
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Color = ColorSequence.new(c)
		b.Width0, b.Width1 = w, w
		b.Segments = 20
		b.FaceCamera = true
		b.LightEmission = light
		b.LightInfluence = 0
		b.Transparency = NumberSequence.new(1)
		b.Parent = a0
		return b
	end
	local glow, core = strip(color, width, 0.6), strip(edge, width * 0.28, 1)
	local function fade(alpha: number): NumberSequence
		-- Points taper out, so it reads as a blade rather than a band.
		return NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 1 - alpha * 0.8),
			NumberSequenceKeypoint.new(0.5, 1 - alpha),
			NumberSequenceKeypoint.new(0.7, 1 - alpha * 0.8),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
	return {
		place = function(origin, radius, angle, alpha)
			local out = CFrame.new(0, 0, -radius)
			a0.WorldCFrame = origin * CFrame.Angles(0, angle / 2, 0) * out
			a1.WorldCFrame = origin * CFrame.Angles(0, -angle / 2, 0) * out
			local handle = PoseMath.arcHandle(radius, angle)
			local soft, hard = fade(alpha * 0.7), fade(alpha)
			for _, b in { glow, core } do
				b.CurveSize0, b.CurveSize1 = handle, handle
			end
			glow.Transparency, core.Transparency = soft, hard
		end,
		destroy = function()
			a0:Destroy()
			a1:Destroy()
		end,
	}
end

-- A ribbon between two attachments, tapering and fading behind them. Starts switched off.
function Kit.ribbon(a0: Attachment, a1: Attachment, color: Color3, seconds: number, clear: number?): Trail
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.Color = ColorSequence.new(color)
	t.Transparency = NumberSequence.new(clear or 0.35, 1)
	t.WidthScale = NumberSequence.new(1, 0.2)
	t.Lifetime = seconds
	t.LightEmission = 0.5
	t.LightInfluence = 0.2
	t.FaceCamera = false
	t.Enabled = false
	t.Parent = a0
	return t
end

return Kit
