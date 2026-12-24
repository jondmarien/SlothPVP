--!strict
-- Pure pose maths: springs, easing, swing timelines, pose blending and a two-bone arm solve. No Roblox state, so the
-- pose controller, the KeyframeSequence exporter (tools/export_poses.luau) and the tests share it.

-- Joint offsets are keyed by the limb the joint moves (its Part1), so they work for Motor6D and
-- AnimationConstraint rigs alike. `hand` moves the right fist from its hold, in character axes (+Y up, -Z forward);
-- `mount` moves a two-handed weapon that rides on the root.
export type Pose = { joints: { [string]: CFrame }, hand: CFrame?, mount: CFrame? }
export type Swing = {
	windup: Pose,
	strike: Pose,
	follow: Pose,
	strikeSeconds: number,
	followSeconds: number,
	recoverSeconds: number,
}

local PoseMath = {}
local NONE = CFrame.identity

-- One step of a damped spring toward `target`, solved exactly so it is stable at any frame rate.
-- `hz` is its undamped frequency; damping 1 is critical and below 1 overshoots.
function PoseMath.spring(
	x: number,
	v: number,
	target: number,
	hz: number,
	damping: number,
	dt: number
): (number, number)
	local w = 2 * math.pi * hz
	local d = x - target
	if damping >= 1 then
		local decay = math.exp(-w * dt)
		local k = v + w * d
		return target + (d + k * dt) * decay, (v - w * k * dt) * decay
	end
	local decay = math.exp(-damping * w * dt)
	local wd = w * math.sqrt(1 - damping * damping)
	local c, s = math.cos(wd * dt), math.sin(wd * dt)
	local k = (v + damping * w * d) / wd
	return target + decay * (d * c + k * s), decay * (v * c - (damping * w * k + wd * d) * s)
end

function PoseMath.easeOut(t: number): number
	return 1 - (1 - t) ^ 3
end
function PoseMath.easeIn(t: number): number
	return t * t
end
function PoseMath.easeInOut(t: number): number
	return t * t * (3 - 2 * t)
end

local function mix(a: CFrame?, b: CFrame?, t: number): CFrame?
	if not a and not b then
		return nil
	end
	return (a or NONE):Lerp(b or NONE, t)
end

function PoseMath.blend(a: Pose, b: Pose, t: number): Pose
	local joints: { [string]: CFrame } = {}
	for limb, cf in a.joints do
		joints[limb] = cf:Lerp(b.joints[limb] or NONE, t)
	end
	for limb, cf in b.joints do
		if not a.joints[limb] then
			joints[limb] = NONE:Lerp(cf, t)
		end
	end
	return { joints = joints, hand = mix(a.hand, b.hand, t), mount = mix(a.mount, b.mount, t) }
end

local REST: Pose = table.freeze({ joints = table.freeze({}) }) :: any
PoseMath.rest = REST

-- When each key pose is reached, in seconds from the start of the swing. The strike straddles the moment the server
-- checks the hit (`startup`), so the weapon is passing through the target right then.
function PoseMath.keys(swing: Swing, startup: number): (number, number, number, number)
	local raised = math.max(startup - swing.strikeSeconds / 2, startup * 0.5)
	local struck = raised + swing.strikeSeconds
	local followed = struck + swing.followSeconds
	return raised, struck, followed, followed + swing.recoverSeconds
end

-- The pose `elapsed` seconds into a swing, or nil once it is back at rest.
function PoseMath.sample(swing: Swing, elapsed: number, startup: number): Pose?
	local raised, struck, followed, done = PoseMath.keys(swing, startup)
	if elapsed < 0 or elapsed >= done then
		return nil
	elseif elapsed < raised then
		return PoseMath.blend(REST, swing.windup, PoseMath.easeOut(elapsed / raised))
	elseif elapsed < struck then
		return PoseMath.blend(swing.windup, swing.strike, PoseMath.easeIn((elapsed - raised) / swing.strikeSeconds))
	elseif elapsed < followed then
		return PoseMath.blend(swing.strike, swing.follow, PoseMath.easeOut((elapsed - struck) / swing.followSeconds))
	end
	return PoseMath.blend(swing.follow, REST, PoseMath.easeInOut((elapsed - followed) / swing.recoverSeconds))
end

-- Multiplies `add` onto `into`, limb by limb.
function PoseMath.stack(into: { [string]: CFrame }, add: { [string]: CFrame }, weight: number)
	if weight <= 0.001 then
		return
	end
	for limb, cf in add do
		into[limb] = (into[limb] or NONE) * NONE:Lerp(cf, math.min(weight, 1))
	end
end

-- The same place and turn on the other side of the body.
function PoseMath.mirror(cf: CFrame): CFrame
	local x, y, z, xx, yx, zx, xy, yy, zy, xz, yz, zz = cf:GetComponents()
	return CFrame.new(-x, y, z, xx, -yx, -zx, -xy, yy, zy, -xz, yz, zz)
end

-- The upper arm's rotation that points a straight arm dead ahead, whatever way the chest is leaning. A weapon in that fist
-- sits level, because the grip lines up with the character when the arm is raised in front. `turn` swings it from there.
function PoseMath.ahead(chest: CFrame, turn: CFrame): CFrame
	return chest.Rotation:Inverse() * turn.Rotation * CFrame.Angles(math.pi / 2, 0, 0)
end

-- Shoulder and elbow rotations that bring the grip to `target`. Everything is in the shoulder joint's frame with the arm
-- hanging: `upper` runs from the shoulder joint to the elbow joint and `lower` on to the grip. R15 shoulders sit at the
-- arm's inner edge, so neither has to point straight down. The elbow bends forward; a target out of reach gets the
-- straightest arm that points at it. In play IKControl does this job, so only exported keyframes need it.
function PoseMath.arm(target: Vector3, upper: Vector3, lower: Vector3): (CFrame, CFrame)
	-- Bending the elbow only ever shortens the arm over this range, so halve in on the bend with the right length.
	local low, high = 0, math.rad(150)
	for _ = 1, 40 do
		local mid = (low + high) / 2
		if (upper + CFrame.Angles(mid, 0, 0) * lower).Magnitude > target.Magnitude then
			low = mid
		else
			high = mid
		end
	end
	local elbow = CFrame.Angles((low + high) / 2, 0, 0)
	-- Then swing that bent arm onto the target by the shortest way round.
	local from, to = (upper + elbow * lower).Unit, if target.Magnitude > 1e-3 then target.Unit else -Vector3.yAxis
	local axis = from:Cross(to)
	if axis.Magnitude < 1e-5 then
		return if from:Dot(to) > 0 then NONE else CFrame.Angles(math.pi, 0, 0), elbow
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(from:Dot(to), -1, 1))), elbow
end

-- Ground contact with a little hysteresis: a jump needs upward speed, and stepping off a kerb is not a landing.
-- Takes last frame's state, whether the floor is in reach, seconds in the air, and vertical and fall speed. Returns
-- grounded, jumped, and the fall speed if this frame is a landing (else 0).
function PoseMath.contact(
	was: boolean,
	touching: boolean,
	air: number,
	vy: number,
	fall: number
): (boolean, boolean, number)
	if touching and vy < 6 then
		return true, false, if not was and air > 0.12 then math.max(fall, 0) else 0
	end
	return false, was and vy > 8, 0
end

-- Bezier handle length that makes a beam follow a circular arc of `angle` radians at `radius`.
function PoseMath.arcHandle(radius: number, angle: number): number
	return radius * 4 / 3 * math.tan(angle / 4)
end

return table.freeze(PoseMath)
