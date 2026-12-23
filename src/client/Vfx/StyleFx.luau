--!strict
-- Movement Style effects: roll trail and spray, jump rings, landing dust, run dust, speed lines, and each Style's own
-- aura. One small rig of emitters per fighter, on client-only attachments that follow it.
local S = require(game.ReplicatedStorage.SlothModules).Config
local Kit = require(script.Parent.Kit)
local FighterState = require(script.Parent.Parent.FighterState)
local V, T = S.Vfx, S.Tuning

type Rig = {
	style: string,
	body: Attachment,
	feet: Attachment,
	low: Attachment,
	high: Attachment,
	run: ParticleEmitter,
	lines: ParticleEmitter,
	roll: ParticleEmitter,
	aura: ParticleEmitter?,
	air: ParticleEmitter?,
	trail: Trail,
}
local rigs: { [Model]: Rig } = {}

local StyleFx = {}

local function destroy(rig: Rig)
	for _, a in { rig.body, rig.feet, rig.low, rig.high } do
		a:Destroy()
	end
end
local function build(style: string): Rig
	local fx = V.styles[style]
	local body, feet, low, high = Kit.attachment(), Kit.attachment(), Kit.attachment(), Kit.attachment()
	return {
		style = style,
		body = body,
		feet = feet,
		low = low,
		high = high,
		run = Kit.emitter(V.looks.RunDust, feet),
		lines = Kit.emitter(V.looks.SpeedLines, body),
		roll = Kit.emitter(fx.roll, feet),
		aura = if fx.aura then Kit.emitter(fx.aura, body) else nil,
		air = if fx.air then Kit.emitter(fx.air, feet) else nil,
		trail = Kit.ribbon(low, high, fx.trail, 0.28),
	}
end
local function rollSeconds(style: string): number
	local def = S.Styles[style]
	return if def.rollKind == "ArcaneShift" then T.Roll.wizardDuration else T.Roll.duration[def.roll]
end

local function follow(rig: Rig, s: FighterState.State, now: number)
	local root = s.root
	local since = now - (root:GetAttribute("RollAt") or 0)
	local rolling = s.playing
		and since >= 0
		and since < rollSeconds(rig.style)
		and now < (root:GetAttribute("RollUntil") or 0)
	local moving = Vector3.new(s.velocity.X, 0, s.velocity.Z)
	local back = if s.speed > 1 then -moving.Unit else -root.CFrame.LookVector
	local near = Kit.near(root.Position)
	rig.body.WorldCFrame = Kit.facing(root.Position - back * 1.5, back)
	-- Dust kicks up and back; an Astronaut's jets fire down from the pack instead.
	local jets = rig.air ~= nil and (rolling or not s.grounded)
	rig.feet.WorldCFrame = if jets
		then Kit.facing((root.CFrame * CFrame.new(0, 0, 0.9)).Position, -Vector3.yAxis + back * 0.4)
		else Kit.facing(s.feet + Vector3.yAxis * 0.15, back + Vector3.yAxis * 0.7)
	rig.low.WorldCFrame = CFrame.new(s.feet + Vector3.yAxis * 0.5)
	rig.high.WorldCFrame = CFrame.new(s.feet + Vector3.yAxis * 4.2)
	local top = T.Movement.speed.High
	rig.run.Enabled = near and s.grounded and not rolling and s.speed > top * 0.45
	rig.lines.Enabled = near and not Kit.calm() and s.speed > top * 0.9
	rig.roll.Enabled = near and rolling
	rig.trail.Enabled = near and rolling
	if rig.aura then
		rig.aura.Enabled = near and not rolling
	end
	if rig.air then
		rig.air.Enabled = near and not s.grounded and not rolling
	end
	if s.jumped then
		Kit.burst("JumpRing", Kit.facing(s.feet + Vector3.yAxis * 0.1))
		Kit.burst("LandDust", Kit.facing(s.feet), 0.4)
	elseif s.landed > 12 then
		local hard = math.clamp(s.landed / S.Poses.body.landSpeed, 0.35, 1)
		Kit.burst("LandDust", Kit.facing(s.feet), hard)
		if hard > 0.6 then
			Kit.burst("JumpRing", Kit.facing(s.feet + Vector3.yAxis * 0.1))
		end
	end
end

function StyleFx.update()
	local states = FighterState.list()
	for model, rig in rigs do
		local s = states[model]
		if not s or s.style ~= rig.style then
			destroy(rig)
			rigs[model] = nil
		end
	end
	local now = time()
	for model, s in states do
		if V.styles[s.style] then
			local rig = rigs[model]
			if not rig then
				rig = build(s.style)
				rigs[model] = rig
			end
			follow(rig, s, now)
		end
	end
end

return table.freeze(StyleFx)
