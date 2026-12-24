--!strict
-- Studio Command Bar script: measures how the pose layer and IK behave on Avatar Joint Upgrade rigs. It changes nothing
-- unless UNLIMITED is true, and even then only in the running playtest.
--
-- 1. Press Play, start a practice match and stay in the CLIENT view (the Command Bar runs on the side you are viewing).
-- 2. Paste this whole file into the Command Bar and press Enter.
-- 3. For 20 seconds: stand, run, swing and roll. The results are printed at the end.
--
-- "transform" is how far limbs sit from where their joint's Transform puts them: near 0 means the poses really show.
-- "fist" is how far each fist ends up from its IK goal. Compare weapons, and compare UNLIMITED = false with true: if a
-- fist only reaches its goal with it on, the avatar's joint limits are what holds it back.
local UNLIMITED = false
local SECONDS = 20
local Run = game:GetService("RunService")

local ARMS = { "UpperArm", "LowerArm", "Hand" }
type Worst = { studs: number, degrees: number, frames: number }
local worst: { [string]: Worst } = {}
local throttled, frames = 0, 0
local function note(key: string, a: CFrame, b: CFrame)
	local w: Worst = worst[key] or { studs = 0, degrees = 0, frames = 0 }
	local dot = (a.LookVector:Dot(b.LookVector) + a.UpVector:Dot(b.UpVector) + a.RightVector:Dot(b.RightVector) - 1) / 2
	w.studs = math.max(w.studs, (a.Position - b.Position).Magnitude)
	w.degrees = math.max(w.degrees, math.deg(math.acos(math.clamp(dot, -1, 1))))
	w.frames += 1
	worst[key] = w
end

local function rigs(): { Model }
	local found = {}
	for _, d in workspace:GetDescendants() do
		if d:IsA("Humanoid") and d.Parent and d.Parent:FindFirstChild("Kit") then
			table.insert(found, d.Parent :: Model)
		end
	end
	return found
end

for _, model in rigs() do
	local count = { AnimationConstraint = 0, BallSocketConstraint = 0, Motor6D = 0 }
	for _, d in model:GetDescendants() do
		if count[d.ClassName] and d.Name ~= "WeaponMount" then
			count[d.ClassName] += 1
		end
	end
	print(
		`[AJU] {model.Name}: {count.AnimationConstraint} AnimationConstraints, {count.BallSocketConstraint} `
			.. `BallSocketConstraints, {count.Motor6D} Motor6Ds`
			.. (if count.Motor6D > 0 then "  <- AJU is OFF for this rig" else "")
	)
	for _, side in { "Right", "Left" } do
		for _, name in ARMS do
			local limb = model:FindFirstChild(side .. name)
			local socket = limb and limb:FindFirstChildWhichIsA("BallSocketConstraint")
			if socket then
				print(
					`[AJU]   {side}{name}: limits {socket.LimitsEnabled}, cone {socket.UpperAngle}, twist `
						.. `{socket.TwistLimitsEnabled} {socket.TwistLowerAngle} to {socket.TwistUpperAngle}`
				)
				if UNLIMITED then
					socket.LimitsEnabled = false
				end
			end
		end
	end
end

local connection = Run.PostSimulation:Connect(function()
	for _, model in rigs() do
		local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
		local root = model:FindFirstChild("HumanoidRootPart")
		if not root then
			continue
		end
		frames += 1
		local animator = hum:FindFirstChildOfClass("Animator")
		if animator and animator.EvaluationThrottled then
			throttled += 1
			continue
		end
		local now = time()
		local state = if now < (root:GetAttribute("RollUntil") or 0)
			then "roll"
			elseif now - (root:GetAttribute("SwingAt") or 0) < 1 then "swing"
			else "hold"
		for _, d in model:GetDescendants() do
			if d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
				note("transform", d.Attachment0.WorldCFrame * d.Transform, d.Attachment1.WorldCFrame)
			end
		end
		for _, ik in hum:GetChildren() do
			if ik:IsA("IKControl") and ik.Enabled and ik.Weight > 0.99 then
				local grip = ik.EndEffector
				local target = ik.Target
				if grip and grip:IsA("Attachment") and target and target:IsA("Attachment") then
					local key =
						`fist {root:GetAttribute("Style")} {root:GetAttribute("Weapon")} {ik.Name:sub(6)} {state}`
					-- Not GetRawFinalTarget(): that is the goal of the hand part, not of the grip attachment on it.
					note(key, grip.WorldCFrame, target.WorldCFrame * ik.Offset)
				end
			end
		end
	end
end)
print(`[AJU] measuring for {SECONDS} seconds: stand, run, swing and roll...`)
task.delay(SECONDS, function()
	connection:Disconnect()
	print(`[AJU] {frames} rig frames, {throttled} throttled, joint limits {if UNLIMITED then "OFF" else "as spawned"}`)
	local keys = {}
	for key in worst do
		table.insert(keys, key)
	end
	table.sort(keys)
	for _, key in keys do
		local w = worst[key]
		print(
			string.format("[AJU]   %-44s worst %.2f studs, %.0f degrees (%d frames)", key, w.studs, w.degrees, w.frames)
		)
	end
end)
