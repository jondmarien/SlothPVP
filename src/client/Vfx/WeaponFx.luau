--!strict
-- Swing, release and impact effects for the six weapons. Arcs are drawn at the weapon's true reach and angle from
-- Tuning.Weapon and at the moment the server checks the hit, so what a player sees is what can hit them.
local Modules = require(game.ReplicatedStorage.SlothModules)
local Kit = require(script.Parent.Kit)
local FighterState = require(script.Parent.Parent.FighterState)
local PoseMath = Modules.PoseMath
local S = Modules.Config
local V, W, C = S.Vfx, S.Tuning.Weapon, S.Theme

local WeaponFx = {}

-- The held mesh part an effect hangs from, if it has streamed in.
local function held(root: BasePart, name: string): BasePart?
	local kit = root.Parent and root.Parent:FindFirstChild("Kit")
	return kit and kit:FindFirstChild(name, true) :: BasePart?
end
-- The two ends of a part along its longest side.
local function ends(p: BasePart): (CFrame, CFrame)
	local s = p.Size
	local axis = if s.Z >= s.X and s.Z >= s.Y
		then Vector3.zAxis * s.Z
		elseif s.Y >= s.X then Vector3.yAxis * s.Y
		else Vector3.xAxis * s.X
	return p.CFrame * CFrame.new(axis / 2), p.CFrame * CFrame.new(-axis / 2)
end

local function releases(root: BasePart, id: string, reach: number)
	local facing = root.CFrame
	local muzzle = held(root, V.weapons[id].part)
	local from =
		Kit.facing(if muzzle then muzzle.Position else (facing * CFrame.new(0, 0, -2)).Position, facing.LookVector)
	if id == "FeatherDuster" then
		-- Out where it lands: the duster itself is still overhead when the hit is checked.
		Kit.burst("Feathers", Kit.facing((facing * CFrame.new(0, 1, -reach * 0.45)).Position, facing.LookVector))
	elseif id == "Cymbals" then
		Kit.burst("Ring", from, 1)
		Kit.flare(from.Position, C.gold, 12, 2, 0.25)
	elseif id == "BoxFan" then
		Kit.burst("Gust", from)
		Kit.burst("GustStreak", from)
	elseif id == "Hose" then
		Kit.burst("Jet", from)
		Kit.burst("Mist", from)
		Kit.flare(from.Position, V.weapons.Hose.edge, 14, 2.5, 0.3)
	elseif id == "StopSign" then
		-- The sign slams down at the end of its reach.
		Kit.burst("LandDust", Kit.facing((facing * CFrame.new(0, -2.8, -reach * 0.85)).Position), 0.6)
	end
end

function WeaponFx.swing(root: BasePart, id: string)
	local weapon, fx, swing = S.Weapons[id], V.weapons[id], S.Poses.swings[id]
	if not weapon or not fx or not Kit.near(root.Position) then
		return
	end
	local startup = weapon.windupSeconds or W.startup[weapon.weight]
	local after = math.max(weapon.lingerSeconds or 0, V.arcSeconds)
	local reach, angle = W.reach[weapon.reach], math.rad(W.arcDegrees[weapon.arc])
	local wave = if weapon.lingerSeconds then math.rad(W.cymbalsConeDegrees) else nil
	local raised, _, followed = PoseMath.keys(swing, startup)
	local arc = Kit.arc(fx.arc, fx.edge, fx.width)
	local rings = if wave then Kit.arc(fx.arc, fx.edge, fx.width * 1.6) else nil

	-- Ribbon behind the weapon's tip, from the top of the windup to the end of the follow-through.
	local tip = if fx.trail then held(root, fx.part) else nil
	local ribbon: Trail? = nil
	local r0, r1
	if tip then
		r0, r1 = Kit.attachment(), Kit.attachment()
		ribbon = Kit.ribbon(r0, r1, fx.arc, 0.14)
	end
	-- The Hose gathers water at the nozzle while it charges.
	local nozzle = if id == "Hose" then held(root, fx.part) else nil
	local charge: ParticleEmitter? = nil
	local lamp: PointLight? = nil
	local bulb: Attachment? = nil
	if nozzle then
		bulb = Kit.attachment(nozzle.CFrame)
		local gather = Kit.emitter(V.looks.Charge, bulb :: Attachment)
		gather.Enabled = true
		charge = gather
		local glow = Instance.new("PointLight")
		glow.Color = fx.edge
		glow.Range = 9
		glow.Brightness = 0
		glow.Parent = bulb
		lamp = glow
	end

	local origin: CFrame? = nil
	local total = math.max(startup + after, followed + 0.05)
	local stop: () -> ()
	stop = Kit.animate(total, function(t)
		if not root.Parent or root:GetAttribute("Playing") ~= true or (root:GetAttribute("SwingAt") or 0) == 0 then
			stop()
			return
		end
		local elapsed = t * total
		if ribbon and tip and tip.Parent and r0 and r1 then
			r0.WorldCFrame, r1.WorldCFrame = ends(tip)
			ribbon.Enabled = elapsed >= raised * 0.9 and elapsed < followed
		end
		if elapsed < startup then
			-- Telegraph: a faint line at the edge of the danger zone that firms up as the hit nears.
			local k = elapsed / startup
			arc.place(root.CFrame, reach, angle, 0.12 + 0.3 * k * k)
			if bulb and nozzle and nozzle.Parent and lamp then
				bulb.WorldCFrame = nozzle.CFrame
				lamp.Brightness = 2.5 * k
			end
			return
		end
		if not origin then
			origin = root.CFrame
			releases(root, id, reach)
			if charge then
				charge.Enabled = false
			end
			if lamp then
				lamp.Brightness = 0
			end
		end
		local a = math.min((elapsed - startup) / V.arcSeconds, 1)
		-- Full reach at once, because that is what the server checks.
		arc.place(origin :: CFrame, reach, angle, 1 - a)
		if rings and wave and weapon.lingerSeconds then
			-- The Cymbals' lingering soundwave, at the same radius the server is checking.
			local w = math.clamp((elapsed - startup) / weapon.lingerSeconds, 0, 1)
			rings.place(
				origin :: CFrame,
				math.max(reach * w, 0.1),
				wave,
				0.9 * (1 - w * 0.7) * (if w < 1 then 1 else 0)
			)
		end
	end, function()
		arc.destroy()
		if rings then
			rings.destroy()
		end
		-- Let the last ribbon and droplets fade before their attachments go.
		if ribbon then
			ribbon.Enabled = false
		end
		if charge then
			charge.Enabled = false
		end
		task.delay(0.5, function()
			for _, a in { r0, r1, bulb } :: { Attachment? } do
				if a then
					a:Destroy()
				end
			end
		end)
	end)
end

-- A hit landed on `root`: impact burst in the attacker's colours, a white flash on the body, and dust while it slides.
function WeaponFx.hit(root: BasePart)
	local push = root:GetAttribute("Push")
	local dir = if typeof(push) == "Vector3" and push.Magnitude > 0.1 then push.Unit else -root.CFrame.LookVector
	local rival = FighterState.rival(root)
	local id = if rival and V.weapons[rival.weapon] then rival.weapon else "StopSign"
	local at = Kit.facing(root.Position - dir * 0.8, dir)
	Kit.burst("Flash", at)
	Kit.burst("Ring", at)
	Kit.burst(id .. "Hit", at)
	Kit.flare(root.Position, V.weapons[id].arc, 14, 3, 0.2)
	if not Kit.calm() and root.Parent then
		local flash = Instance.new("Highlight")
		flash.Name = "HitFlash"
		flash.Adornee = root.Parent
		flash.FillColor = C.cream
		flash.OutlineTransparency = 1
		flash.DepthMode = Enum.HighlightDepthMode.Occluded
		flash.FillTransparency = 0.15
		flash.Parent = Kit.host
		Kit.animate(V.hitFlashSeconds, function(t)
			flash.FillTransparency = 0.15 + 0.85 * t
		end, function()
			flash:Destroy()
		end)
	end
	-- Knockback scuffs up dust for as long as the push lasts.
	local slide = Kit.attachment(root.CFrame)
	local dust = Kit.emitter(V.looks.KnockDust, slide)
	dust.Enabled = true
	Kit.animate(W.knockbackDuration, function()
		if root.Parent then
			slide.WorldCFrame = Kit.facing(root.Position - Vector3.yAxis * 2.7, Vector3.yAxis * 0.6 - dir)
		end
	end, function()
		dust.Enabled = false
		task.delay(0.8, function()
			slide:Destroy()
		end)
	end)
end

return table.freeze(WeaponFx)
