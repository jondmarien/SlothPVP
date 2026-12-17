--!strict
local S = require(script.Parent)
local Tuning = require(script.Parent.Config.Tuning)
local Motion = require(script.Parent.Motion)
local T = S.Tuning
local Sim = {}
local M, R, W = T.Movement, T.Roll, T.Weapon

export type Body = { root: BasePart, hum: Humanoid, drive: LinearVelocity, face: AlignOrientation }
function Sim.body(c: Model): Body?
	local root = c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = c:FindFirstChildOfClass("Humanoid")
	local drive = root and root:FindFirstChild("Drive") :: LinearVelocity?
	local face = root and root:FindFirstChild("Facing") :: AlignOrientation?
	if root and hum and drive and face and hum.Health > 0 then
		return { root = root, hum = hum, drive = drive, face = face }
	end
	return nil
end
function Sim.flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
function Sim.unit(v: Vector3): Vector3
	local f = Sim.flat(v)
	return if f.Magnitude > 0.001 then f.Unit else -Vector3.zAxis
end
-- The A/B flag for juking feel. Workspace attributes replicate from the server, so the server and
-- every client resolve the same value; an absent attribute falls back to Config.Tuning.Movement.
function Sim.jukeInertia(): boolean
	local override = workspace:GetAttribute(M.jukeInertiaAttribute)
	return if typeof(override) == "boolean" then override else M.jukeInertia
end
function Sim.feel(): Motion.Feel
	return {
		acceleration = M.acceleration,
		deceleration = M.deceleration,
		turnSpeedDegrees = M.turnSpeedDegrees,
		snapTurnSpeedDegrees = M.snapTurnSpeedDegrees,
		inertia = Sim.jukeInertia(),
	}
end
-- Facing setup for the chosen mode: rigid snaps to the target CFrame, otherwise the turn rate in
-- turnSpeedDegrees applies. Called every step, so flipping the attribute takes effect immediately.
function Sim.applyFacing(b: Body, feel: Motion.Feel?)
	local rate, rigid = Motion.facing(feel or Sim.feel())
	if b.face.RigidityEnabled ~= rigid then
		b.face.RigidityEnabled = rigid
	end
	local radians = math.rad(rate)
	if b.face.MaxAngularVelocity ~= radians then
		b.face.MaxAngularVelocity = radians
	end
end
function Sim.reset(b: Body, pose: CFrame, lock: number, active: boolean, style: string, weapon: string, invuln: number?)
	local r = b.root
	local now = time()
	r.CFrame = pose
	r.AssemblyLinearVelocity = Vector3.zero
	r.AssemblyAngularVelocity = Vector3.zero
	b.face.CFrame = pose.Rotation
	b.drive.PlaneVelocity = Vector2.zero
	r:SetAttribute("Style", style)
	r:SetAttribute("Weapon", weapon)
	r:SetAttribute("Playing", active)
	r:SetAttribute("LockUntil", now + lock)
	r:SetAttribute("InvulnerableUntil", if invuln then now + invuln else 0)
	r:SetAttribute("StillSeconds", 0)
	r:SetAttribute("SpawnPose", pose)
	r:SetAttribute("Energy", T.Stamina.max)
	for _, key in
		{
			"RollUntil",
			"PushUntil",
			"NextRoll",
			"NextSwing",
			"SwingAt",
			"RollAt",
			"HitAt",
			"StrikeAt",
			"WaveUntil",
			"WaveNext",
		}
	do
		r:SetAttribute(key, 0)
	end
end
function Sim.launch(b: Body, dir: Vector3, power: Tuning.PowerTier, stop: boolean)
	local r = b.root
	local velocity = dir * W.knockbackSpeed[power]
	if not stop then
		velocity += Sim.flat(r.AssemblyLinearVelocity) * W.carry
	end
	b.drive.Enabled = true
	r:SetAttribute("Push", velocity)
	r:SetAttribute("PushUntil", time() + W.knockbackDuration)
	r:SetAttribute("RollUntil", 0)
	r:SetAttribute("HitAt", time())
	b.drive.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
	r.AssemblyLinearVelocity = velocity + Vector3.yAxis * W.knockbackUp[power]
end
function Sim.step(b: Body, dt: number, move: Vector3, roll: boolean, attack: boolean, controller: ControllerManager?)
	local r = b.root
	local now = time()
	local style = S.Styles[r:GetAttribute("Style")]
	if not style then
		return
	end
	local w = S.Weapons[r:GetAttribute("Weapon")]
	local feel = Sim.feel()
	local canAct = r:GetAttribute("Playing") and now >= r:GetAttribute("LockUntil")
	local startRoll = canAct and roll and not r:GetAttribute("RollHeld")
	local startAttack = canAct and attack and not r:GetAttribute("AttackHeld")
	r:SetAttribute("RollHeld", roll)
	r:SetAttribute("AttackHeld", attack)
	b.hum.AutoRotate = controller ~= nil
	b.face.Enabled = controller == nil
	Sim.applyFacing(b, feel)
	if now < r:GetAttribute("LockUntil") then
		r:SetAttribute("StillSeconds", 0)
		b.drive.Enabled = true
		r.CFrame = r:GetAttribute("SpawnPose")
		r.AssemblyLinearVelocity = Vector3.zero
		b.drive.PlaneVelocity = Vector2.zero
		return
	end
	local input = Sim.flat(move)
	local moving = input.Magnitude > 0.05
	local dir = Sim.unit(if moving then input else r.CFrame.LookVector)
	local pushed = now < r:GetAttribute("PushUntil")
	if startAttack and not pushed and now >= r:GetAttribute("NextSwing") then
		local fire = now + (w.windupSeconds or W.startup[w.weight])
		r:SetAttribute("SwingAt", now)
		r:SetAttribute("StrikeAt", fire)
		r:SetAttribute("NextSwing", fire + (w.reloadSeconds or W.cooldown[w.weight]))
	end
	local energy = r:GetAttribute("Energy")
	local duration = if style.rollKind == "ArcaneShift" then R.wizardDuration else R.duration[style.roll]
	if startRoll and not pushed and now >= r:GetAttribute("NextRoll") and now >= r:GetAttribute("RollUntil") then
		r:SetAttribute("RollAt", now)
		r:SetAttribute("RollUntil", now + duration)
		r:SetAttribute("NextRoll", now + R.cooldown)
		r:SetAttribute("RollDir", dir)
		energy = 0
	end
	-- CCL owns ordinary locomotion. Plane control temporarily takes over for special moves.
	local rolling = now < r:GetAttribute("RollUntil")
	b.drive.Enabled = not controller or pushed or rolling
	if moving or pushed or rolling then
		r:SetAttribute("StillSeconds", 0)
	end
	local velocity = Vector3.zero
	if pushed then
		velocity = r:GetAttribute("Push") * ((r:GetAttribute("PushUntil") - now) / W.knockbackDuration)
	elseif rolling then
		local t = (now - r:GetAttribute("RollAt")) / duration
		dir = r:GetAttribute("RollDir")
		local fraction = math.min(1, (r:GetAttribute("RollUntil") - now) / dt)
		velocity = dir * (R.distance[style.roll] / duration) * fraction
		if style.rollKind == "ErraticLunge" then
			-- Same random-looking phase on prediction and replay.
			local phase = math.sin(r:GetAttribute("RollAt") * 523) * math.pi
			velocity += dir:Cross(Vector3.yAxis) * velocity.Magnitude * R.wobble * math.sin(t * math.pi * 2 + phase)
		elseif style.rollKind == "LowGravityRoll" then
			r.AssemblyLinearVelocity = velocity + Vector3.yAxis * (R.floatSpeed * (1 - 2 * t))
		end
	else
		local speed = M.speed[style.speed]
		if moving then
			energy = math.max(0, energy - dt * T.Stamina.drainPerSecond[style.stamina])
		else
			-- Only credit the part of this step after the continuous standstill delay.
			local delaySeconds = T.Stamina.refillDelaySeconds
			local still = r:GetAttribute("StillSeconds") + dt
			r:SetAttribute("StillSeconds", math.min(still, delaySeconds))
			local refill = math.max(0, still - delaySeconds)
			energy = math.min(T.Stamina.max, energy + refill * T.Stamina.max / T.Stamina.stillRefillSeconds)
		end
		if energy <= 0 then
			speed *= M.exhaustedSpeedMultiplier
		end
		if controller then
			local turn, _ = Motion.facing(feel)
			local accelTime, decelTime = Motion.rampTimes(speed, feel)
			controller.BaseMoveSpeed = speed
			controller.BaseTurnSpeed = math.rad(turn)
			local ground = controller:FindFirstChildOfClass("GroundController")
			if ground then
				-- With jukeInertia off, zero ramp times make CCL reach the target speed immediately.
				ground.AccelerationTime = accelTime
				ground.DecelerationTime = decelTime
			end
		end
		local target = if moving then dir * speed * math.min(input.Magnitude, 1) else Vector3.zero
		local last = b.drive.PlaneVelocity
		local prior = Vector3.new(last.X, 0, last.Y)
		if r:GetAttribute("RollUntil") > 0 then
			prior = Vector3.zero
			if controller then
				-- Avoid coasting beyond the configured roll when handing back to CCL.
				r.AssemblyLinearVelocity = Vector3.yAxis * r.AssemblyLinearVelocity.Y
			end
			r:SetAttribute("RollUntil", 0)
		end
		velocity = Motion.ramp(prior, target, moving, feel, dt)
	end
	if not pushed and (moving or now < r:GetAttribute("RollUntil")) then
		b.face.CFrame = CFrame.lookAt(Vector3.zero, dir)
	end
	b.drive.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
	r:SetAttribute("Energy", energy)
end
function Sim.playerStep(p: Player, b: Body, dt: number)
	local ctx = p:FindFirstChild("PlayContext")
	if not ctx then
		return
	end
	local roll = ctx:FindFirstChild("Roll") :: InputAction?
	local attack = ctx:FindFirstChild("Attack") :: InputAction?
	if roll and attack then
		local c = p.Character
		local cm = c and c:FindFirstChildOfClass("ControllerManager")
		local input = if cm then cm.MovingDirection else b.hum.MoveDirection
		Sim.step(b, dt, input, roll:GetState(), attack:GetState(), cm)
	end
end
return Sim
