--!strict
-- Procedural R15 animation, layered over whatever the Animator plays: weapon windups, swings and recoveries, Style
-- stances, run lean, jump and landing, roll tuck and hit flinch. Data is in Config/Poses, maths in PoseMath.
--
-- How it layers, following Roblox's procedural animation guide for fixed simulation:
--   1. PreAnimation, once a frame: springs and poses are worked out. Arms holding a weapon are driven by IKControl, which
--      joint offsets cannot follow, so those move through IKControl.Offset. A Style's roll pose lets go of IK instead
--      and points the arm itself.
--   2. BindToSimulation, after the Animator: the stored offsets are multiplied onto each joint's Transform. It only
--      reads what step 1 stored, so a rollback that replays the step cannot advance anything twice. Rigs whose Animator
--      was throttled this frame are skipped, as their joints still hold the last pose.
-- Works on AnimationConstraint joints (R15 since the Avatar Joint Upgrade) and on older Motor6D rigs. Purely visual: the
-- server never sees these offsets, and hits are checked against its own rig.
local Run = game:GetService("RunService")
local Modules = require(game.ReplicatedStorage.SlothModules)
local FighterState = require(script.Parent.FighterState)
local PoseMath = Modules.PoseMath
local S = Modules.Config
local P, T = S.Poses, S.Tuning
local B = P.body

-- Either joint class: both have a CFrame `Transform`, which is all this uses.
type Joint = any
type Spring = { x: number, v: number }
type Rig = {
	animator: Animator?,
	joints: { [string]: Joint },
	bases: { [string]: CFrame }, -- each joint's frame in the limb above it
	tips: { [string]: CFrame }, -- and in the limb it moves, inverted
	scanned: number,
	offsets: { [string]: CFrame },
	under: { [string]: CFrame }, -- the Animator's pose beneath our last write
	written: { [string]: CFrame },
	aim: CFrame, -- where the upper arm of a fist IK has let go of points
	loose: number, -- 0-1, how far IK has let go of it
	hush: number, -- 0-1, how far a Style's roll pose has replaced the stance and the walk cycle
	kit: Instance?,
	hold: IKControl?,
	other: IKControl?, -- the left fist, when it holds the other half of a pair
	mount: Motor6D?,
	mountBase: CFrame,
	mountOffset: CFrame,
	grips: { [IKControl]: CFrame }, -- each fist's goal on a two-hander, in the mounted part's space
	right: boolean, -- IK owns this arm
	left: boolean,
	lean: Spring,
	bank: Spring,
	dip: Spring,
	pitch: Spring,
	roll: Spring,
	air: Spring,
	tuck: Spring,
	hitAt: number,
}
local rigs: { [Model]: Rig } = {}

local function spring(): Spring
	return { x = 0, v = 0 }
end
local function settle(s: Spring, target: number, hz: number, damping: number, dt: number): number
	s.x, s.v = PoseMath.spring(s.x, s.v, target, hz, damping, dt)
	return s.x
end

-- Finds the rig's joints by the limb each one moves. Rescanned once a second and on every new kit, which also covers
-- limbs that stream in late and avatars whose joints are rebuilt.
local function scan(model: Model, hum: Humanoid, rig: Rig)
	rig.animator = hum:FindFirstChildOfClass("Animator")
	table.clear(rig.joints)
	table.clear(rig.bases)
	table.clear(rig.tips)
	for _, d in model:GetDescendants() do
		if d:IsA("AnimationConstraint") then
			local a0, a1 = d.Attachment0, d.Attachment1
			if a0 and a1 and a1.Parent then
				rig.joints[a1.Parent.Name] = d
				rig.bases[a1.Parent.Name] = a0.CFrame
				rig.tips[a1.Parent.Name] = a1.CFrame:Inverse()
			end
		elseif d:IsA("Motor6D") and d.Part1 and d.Name ~= "WeaponMount" then
			local limb = (d.Part1 :: BasePart).Name
			if not rig.joints[limb] then
				rig.joints[limb] = d
				rig.bases[limb] = d.C0
				rig.tips[limb] = d.C1:Inverse()
			end
		end
	end
	local kit = model:FindFirstChild("Kit")
	rig.kit = kit
	rig.mount = kit and kit:FindFirstChild("WeaponMount", true) :: Motor6D?
	rig.mountBase = if rig.mount then rig.mount.C0 else CFrame.identity
	local right, left = hum:FindFirstChild("KitIKRight"), hum:FindFirstChild("KitIKLeft")
	rig.right, rig.left = right ~= nil, left ~= nil
	-- With two hands on it the weapon moves by its mount, and both fists follow.
	rig.hold = if rig.mount then nil else right :: IKControl?
	rig.other = if rig.mount then nil else left :: IKControl?
	table.clear(rig.grips)
	local held = rig.mount and rig.mount.Part1
	for _, ik in { right, left } do
		local target = held and ik:IsA("IKControl") and ik.Target
		if held and target and target:IsA("Attachment") then
			rig.grips[ik] = held.CFrame:ToObjectSpace(target.WorldCFrame)
		end
	end
end

local function create(): Rig
	return {
		animator = nil,
		joints = {},
		bases = {},
		tips = {},
		scanned = -math.huge,
		offsets = {},
		under = {},
		written = {},
		aim = CFrame.identity,
		loose = 0,
		hush = 0,
		kit = nil,
		hold = nil,
		other = nil,
		mount = nil,
		mountBase = CFrame.identity,
		mountOffset = CFrame.identity,
		grips = {},
		right = false,
		left = false,
		lean = spring(),
		bank = spring(),
		dip = spring(),
		pitch = spring(),
		roll = spring(),
		air = spring(),
		tuck = spring(),
		hitAt = 0,
	}
end

local RIGHT_ARM = { "RightUpperArm", "RightLowerArm", "RightHand" }
local LEFT_ARM = { "LeftUpperArm", "LeftLowerArm", "LeftHand" }
local TORSO: { [string]: boolean } = { LowerTorso = true, UpperTorso = true }
local function clear(joints: { [string]: CFrame }, limbs: { string })
	for _, limb in limbs do
		joints[limb] = nil :: any
	end
end

local function enabled(): boolean
	local override = workspace:GetAttribute(P.attribute)
	return if typeof(override) == "boolean" then override else P.enabled
end

local function pose(s: FighterState.State, rig: Rig, now: number, dt: number)
	local root = s.root
	local joints: { [string]: CFrame } = {}
	local hand, mount = CFrame.identity, CFrame.identity
	rig.loose = 0
	local rolling = s.playing and now < (root:GetAttribute("RollUntil") or 0)
	local run = math.clamp(s.speed / B.runSpeed, 0, 1)

	-- Style stance, breathing on its own rhythm.
	local stance = P.stances[s.style]
	local dive = settle(rig.tuck, if rolling then 1 else 0, 7, 1, dt)
	local dash = stance and stance.roll
	rig.hush = if dash then math.clamp(dive, 0, 1) else 0
	if stance then
		local rest = 1 - rig.hush
		PoseMath.stack(joints, stance.idle, (1 - run) * rest)
		PoseMath.stack(joints, stance.run, run * rest)
		local beat = 0.5 + 0.5 * math.sin(now * stance.bobHz * 2 * math.pi)
		PoseMath.stack(joints, stance.bob, beat * rest)
	end

	-- Lean into the run and bank into turns, split between hips and waist.
	local forward = root.CFrame:VectorToObjectSpace(s.velocity)
	local lean = settle(rig.lean, B.leanForward * math.clamp(-forward.Z / B.runSpeed, -0.6, 1), B.hz, B.damping, dt)
	local bank = settle(rig.bank, B.leanTurn * run * math.clamp(s.turn / B.turnRate, -1, 1), B.hz, B.damping, dt)
	local tilt = CFrame.Angles(math.rad(-lean / 2), 0, math.rad(bank / 2))

	-- Air: stretch on the way up, reach for the ground on the way down.
	local air = settle(rig.air, if s.grounded then 0 else 1, 4, 1, dt)
	PoseMath.stack(joints, if s.velocity.Y > 0 then B.airborne else B.falling, air)

	-- Landing: a loose spring kicked down by the fall speed.
	if s.landed > 0 then
		rig.dip.v += math.clamp(s.landed / B.landSpeed, 0, 1) * 2 * math.pi * B.landHz * 1.6
	end
	local dip = math.clamp(settle(rig.dip, 0, B.landHz, B.landDamping, dt), -0.25, 1)
	PoseMath.stack(joints, B.crouch, math.max(dip, 0))

	-- Roll: a tuck, or the Style's own pose. The Hose dips less: both fists stay on it, so IK has to keep hold.
	if dash and rig.mount then
		dive *= 0.45
	end
	PoseMath.stack(joints, dash or B.tuck, dive)

	-- Hits throw the torso away from the push; the spring carries it back.
	local hitAt = root:GetAttribute("HitAt") or 0
	if hitAt > rig.hitAt and now - hitAt < 0.5 then
		local push = root:GetAttribute("Push")
		if typeof(push) == "Vector3" and push.Magnitude > 0.1 then
			local dir = root.CFrame:VectorToObjectSpace(push.Unit)
			local kick = math.rad(B.flinch) * 2 * math.pi * B.flinchHz * 1.5
			rig.pitch.v += dir.Z * kick
			rig.roll.v -= dir.X * kick
		end
	end
	rig.hitAt = hitAt
	local pitch = settle(rig.pitch, 0, B.flinchHz, B.flinchDamping, dt)
	local sway = settle(rig.roll, 0, B.flinchHz, B.flinchDamping, dt)
	local flinch = CFrame.Angles(pitch, 0, sway)

	-- Weapon swing, on the server's own timing.
	local weapon, swing = S.Weapons[s.weapon], P.swings[s.weapon]
	local swingAt = root:GetAttribute("SwingAt") or 0
	if s.playing and weapon and swing and swingAt > 0 then
		local elapsed = now - swingAt
		local startup = weapon.windupSeconds or T.Weapon.startup[weapon.weight]
		local sample = PoseMath.sample(swing, elapsed, startup)
		if sample then
			PoseMath.stack(joints, sample.joints, 1)
			hand = sample.hand or hand
			mount = sample.mount or mount
			if weapon.windupSeconds and elapsed < startup then
				-- Pressure rattle, building through a long windup.
				local k = B.shake * (elapsed / startup) ^ 2
				local beat = now * B.shakeHz
				mount *= CFrame.new(math.noise(beat, 1) * k, math.noise(beat, 2) * k, math.noise(beat, 3) * k)
			end
		end
	end

	joints.UpperTorso = tilt * flinch * (joints.UpperTorso or CFrame.identity)
	joints.LowerTorso = CFrame.new(0, -B.landDrop * math.max(dip, 0), 0) * tilt * (joints.LowerTorso or CFrame.identity)
	joints.Head = CFrame.Angles(pitch * 0.5, 0, sway * 0.5) * (joints.Head or CFrame.identity)
	if rig.right then
		clear(joints, RIGHT_ARM)
	end
	if rig.other and dash then
		-- The left fist leads a dash, so its pose fades in as IK lets go.
		local none = CFrame.identity
		for _, limb in LEFT_ARM do
			joints[limb] = none:Lerp(joints[limb] or none, math.clamp(dive * 1.02, 0, 1))
		end
	elseif rig.left then
		clear(joints, LEFT_ARM)
	end
	rig.offsets = joints

	-- Where the hips' and waist's offsets carry the chest, and everything held in front of it, in the root's space.
	local carry = CFrame.identity
	local hips, waist = rig.bases.LowerTorso, rig.bases.UpperTorso
	if hips and waist then
		local tip = rig.tips.LowerTorso
		carry = hips * joints.LowerTorso * tip * waist * joints.UpperTorso * (hips * tip * waist):Inverse()
	end
	if rig.hold and rig.hold.Parent then
		-- A roll pose leans too far for IK to hold the weapon level: its goal would be behind the shoulder, past the avatar's
		-- joint limits. So let go, and point the arm straight ahead against the lean. A swing turns the whole arm, by half as
		-- much, since the fist can no longer travel.
		rig.loose = if dash then math.clamp(dive * 1.02, 0, 1) else 0
		local none = CFrame.identity
		rig.aim = PoseMath.ahead(carry, none:Lerp(hand, 0.5))
		rig.hold.Offset = hand
		rig.hold.Weight = 1 - rig.loose
		rig.hold.Enabled = rig.loose < 1
		if rig.other then
			rig.other.Offset = PoseMath.mirror(hand)
			rig.other.Weight = 1 - rig.loose
			rig.other.Enabled = rig.loose < 1
		end
	end
	if rig.mount then
		-- The Hose rides on the root, but the arms reach from the chest: carry it along so the fists stay on their grips.
		-- IK runs before the offsets lean the chest, and that lean then carries the arms too. So the fists aim for where the
		-- grips would be without it; aiming at the leaned weapon would lean them twice.
		local shown, upright = rig.mountBase * rig.mountOffset, mount * rig.mountBase
		for ik, grip in rig.grips do
			ik.Offset = (shown * grip):Inverse() * upright * grip
		end
		rig.mountOffset = rig.mountBase:Inverse() * carry * mount * rig.mountBase
	end
end

Run.PreAnimation:Connect(function(dt)
	FighterState.step(dt)
	local states = FighterState.list()
	for model in rigs do
		if not states[model] then
			rigs[model] = nil
		end
	end
	local on = enabled()
	local now = time()
	for model, s in states do
		local rig = rigs[model]
		if not rig then
			rig = create()
			rigs[model] = rig
		end
		local clock = os.clock()
		if clock - rig.scanned > 1 or rig.kit ~= model:FindFirstChild("Kit") then
			rig.scanned = clock
			scan(model, s.hum, rig)
		end
		if on then
			pose(s, rig, now, dt)
		elseif next(rig.offsets) then
			rig.offsets = {}
			rig.mountOffset = CFrame.identity
			rig.loose = 0
			rig.hush = 0
			for _, ik in { rig.hold :: any, rig.other :: any } do
				ik.Offset = CFrame.identity
				ik.Weight = 1
				ik.Enabled = true
			end
			for ik in rig.grips do
				ik.Offset = CFrame.identity
			end
		end
	end
end)

-- The pose beneath ours in a joint. Anything that leaves our own value there (a rig with no Animator, a replayed step)
-- would make an offset pile up on itself, so if nothing has rewritten the joint, use what was underneath last time.
local function beneath(rig: Rig, limb: string, joint: Joint): CFrame
	local current, last = joint.Transform, rig.written[limb]
	return if last and current:FuzzyEq(last, 1e-4) then rig.under[limb] else current
end
local function write(rig: Rig, limb: string, joint: Joint, under: CFrame, layered: CFrame)
	joint.Transform = layered
	rig.under[limb], rig.written[limb] = under, layered
end

-- After the simulation step (default priority 2000), so this frame's movement is already decided.
Run:BindToSimulation(function()
	for _, rig in rigs do
		local animator = rig.animator
		if animator and animator.EvaluationThrottled then
			continue
		end
		for limb, offset in rig.offsets do
			local joint = rig.joints[limb]
			if joint then
				local under = beneath(rig, limb, joint)
				-- IK has already placed both fists of a two-hander against this torso, so that one keeps its animation.
				local hush = if rig.mount and TORSO[limb] then 0 else rig.hush
				write(rig, limb, joint, under, offset * under:Lerp(CFrame.identity, hush))
			end
		end
		if rig.loose > 0 then
			for i, limb in RIGHT_ARM do
				local joint = rig.joints[limb]
				if joint then
					local under = beneath(rig, limb, joint)
					local goal = if i == 1 then rig.aim else CFrame.identity
					write(rig, limb, joint, under, under:Lerp(goal, rig.loose))
				end
			end
		end
		if rig.mount then
			rig.mount.Transform = rig.mountOffset
		end
	end
end, Enum.StepFrequency.Hz60, 3000)
