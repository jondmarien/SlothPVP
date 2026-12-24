--!strict
-- Studio Command Bar script: turns the key poses in src/shared/Config/Poses.luau into KeyframeSequences, so you can
-- open them in the Animation Editor and publish official AnimationIds later. It uploads nothing.
--
-- 1. Sync the project with Rojo and stop any playtest.
-- 2. Optional: select an R15 rig in Workspace. Its proportions are used for the weapon arm, and the clips show up in
--    the Animation Editor's Load menu for that rig. Without one, standard blocky R15 proportions are used.
-- 3. Paste this whole file into the Command Bar and press Enter.
--
-- Everything lands in ServerStorage.SlothPoses and is replaced on each run, so rename a clip you have edited by hand. To publish: open a clip in the Animation
-- Editor (Load), then its "..." menu, "Publish to Roblox". The game does not play these yet: PoseController is the live
-- version. If you switch a move to a published track, take its pose out of Config/Poses so the two do not stack.
local Storage = game:GetService("ServerStorage")
local Selection = game:GetService("Selection")
local History = game:GetService("ChangeHistoryService")
local Modules = require(game.ReplicatedStorage.SlothModules)
local S, PoseMath = Modules.Config, Modules.PoseMath
local Poses, W = S.Poses, S.Tuning.Weapon

-- The R15 joint tree: each limb and the one it hangs from.
local PARENT = {
	LowerTorso = "HumanoidRootPart",
	UpperTorso = "LowerTorso",
	Head = "UpperTorso",
}
for _, side in { "Left", "Right" } do
	PARENT[side .. "UpperArm"] = "UpperTorso"
	PARENT[side .. "LowerArm"] = side .. "UpperArm"
	PARENT[side .. "Hand"] = side .. "LowerArm"
	PARENT[side .. "UpperLeg"] = "LowerTorso"
	PARENT[side .. "LowerLeg"] = side .. "UpperLeg"
	PARENT[side .. "Foot"] = side .. "LowerLeg"
end

local rig: Model? = nil
for _, item in Selection:Get() do
	if item:IsA("Model") and item:FindFirstChildOfClass("Humanoid") and item:FindFirstChild("RightHand") then
		rig = item
		break
	end
end
-- An attachment's position in its limb, from the selected rig or the standard blocky one.
local function hook(limb: string, name: string, standard: Vector3): Vector3
	local part = rig and rig:FindFirstChild(limb)
	local a = part and part:FindFirstChild(name)
	return if a and a:IsA("Attachment") then a.Position else standard
end
local v = Vector3.new

-- Right or left arm rotations that hold a fist at `fist`, given relative to the root part. The game's IK does this live.
local function reach(side: string, fist: CFrame): { [string]: CFrame }
	local x = if side == "Right" then 1 else -1
	local root = hook("HumanoidRootPart", "RootRigAttachment", v(0, -1, 0))
		- hook("LowerTorso", "RootRigAttachment", v(0, -0.2, 0))
	local chest = root
		+ hook("LowerTorso", "WaistRigAttachment", v(0, 0.2, 0))
		- hook("UpperTorso", "WaistRigAttachment", v(0, -0.8, 0))
	local shoulder = chest + hook("UpperTorso", side .. "ShoulderRigAttachment", v(x, 0.563, 0))
	local upper = hook(side .. "UpperArm", side .. "ElbowRigAttachment", v(0, -0.334, 0))
		- hook(side .. "UpperArm", side .. "ShoulderRigAttachment", v(-0.5 * x, 0.394, 0))
	local lower = hook(side .. "LowerArm", side .. "WristRigAttachment", v(0, -0.501, 0))
		- hook(side .. "LowerArm", side .. "ElbowRigAttachment", v(0, 0.259, 0))
	-- The grip attachment is turned a quarter back, so its axes match the character's when the arm points forward.
	local hand = fist.Rotation * CFrame.Angles(math.rad(90), 0, 0)
	local palm = hook(side .. "Hand", side .. "GripAttachment", v(0, -0.15, 0))
		- hook(side .. "Hand", side .. "WristRigAttachment", v(0, 0.125, 0))
	-- Bring the wrist to where the turned hand puts the grip on target.
	local swing, elbow = PoseMath.arm(fist.Position - hand * palm - shoulder, upper, lower)
	return {
		[side .. "UpperArm"] = swing,
		[side .. "LowerArm"] = elbow,
		[side .. "Hand"] = (swing * elbow):Inverse() * hand,
	}
end

-- Where each fist is for a weapon pose: the one-handed hold, or both Hose grips read off its mesh.
local HOLD = CFrame.new(1, 0.45, -1.7) -- Equipment's one-handed hold
local function fists(id: string, pose: any): { [string]: CFrame }
	local hold = S.WeaponMeshes[id]
	local hand = pose.hand or CFrame.identity
	if hold.pair then
		local right = hold.pair.at * hand
		return { Right = right, Left = PoseMath.mirror(right) }
	elseif not hold.hands then
		return { Right = HOLD * hand }
	end
	local out = {}
	local meshes = Storage:FindFirstChild("WeaponMeshes")
	local model = meshes and meshes:FindFirstChild(id) :: Model?
	if not model then
		warn(
			`ServerStorage.WeaponMeshes.{id} is missing, so its clips have no arms. Sync with Rojo and run this again.`
		)
	end
	for side, name in hold.hands do
		local grip = model and model:FindFirstChild(name, true)
		if model and grip and grip:IsA("BasePart") then
			local inModel = model:GetPivot():ToObjectSpace(grip.CFrame).Position
			local at = CFrame.new(hold.at) * hold.turn * CFrame.new(inModel - hold.grip)
			local moved = pose.mount or CFrame.identity
			out[side] = CFrame.new(moved * at.Position) * moved.Rotation
		end
	end
	return out
end
local function withArms(id: string, pose: any): { [string]: CFrame }
	local joints = table.clone(pose.joints)
	for side, fist in fists(id, pose) do
		for limb, cf in reach(side, fist) do
			joints[limb] = cf
		end
	end
	return joints
end

local folder = Instance.new("Folder")
folder.Name = "SlothPoses"
type Frame = {
	time: number,
	joints: { [string]: CFrame },
	style: Enum.PoseEasingStyle?,
	direction: Enum.PoseEasingDirection?,
}
local function sequence(name: string, frames: { Frame }, loop: boolean, priority: Enum.AnimationPriority)
	local clip = Instance.new("KeyframeSequence")
	clip.Name = name
	clip.Loop = loop
	clip.Priority = priority
	-- Key every limb the clip ever moves in every frame, so nothing drifts between keys.
	local moved: { [string]: boolean } = {}
	for _, frame in frames do
		for limb in frame.joints do
			moved[limb] = true
		end
	end
	for _, frame in frames do
		local key = Instance.new("Keyframe")
		key.Time = frame.time
		local made: { [string]: Pose } = {}
		local function pose(limb: string): Pose
			local known = made[limb]
			if known then
				return known
			end
			local p = Instance.new("Pose")
			p.Name = limb
			p.CFrame = frame.joints[limb] or CFrame.identity
			p.Weight = if moved[limb] then 1 else 0 -- links in the chain that this clip leaves alone
			p.EasingStyle = frame.style or Enum.PoseEasingStyle.Linear
			p.EasingDirection = frame.direction or Enum.PoseEasingDirection.InOut
			p.Parent = if PARENT[limb] then pose(PARENT[limb]) else key
			made[limb] = p
			return p
		end
		for limb in moved do
			pose(limb)
		end
		key.Parent = clip
	end
	clip.Parent = folder
end

local recording = History:TryBeginRecording("Export SlothPVP poses")
local style, direction = Enum.PoseEasingStyle, Enum.PoseEasingDirection
local action, idle, movement =
	Enum.AnimationPriority.Action, Enum.AnimationPriority.Idle, Enum.AnimationPriority.Movement
for id, swing in Poses.swings do
	local weapon = S.Weapons[id]
	local raised, struck, followed, done = PoseMath.keys(swing, weapon.windupSeconds or W.startup[weapon.weight])
	local rest = withArms(id, { joints = {} })
	sequence("Hold_" .. id, { { time = 0, joints = rest }, { time = 1, joints = rest } }, true, idle)
	-- A pose's easing shapes the move from its own key to the next one.
	sequence("Swing_" .. id, {
		{ time = 0, joints = rest, style = style.CubicV2, direction = direction.Out },
		{ time = raised, joints = withArms(id, swing.windup), style = style.CubicV2, direction = direction.In },
		{ time = struck, joints = withArms(id, swing.strike), style = style.CubicV2, direction = direction.Out },
		{ time = followed, joints = withArms(id, swing.follow), style = style.CubicV2, direction = direction.InOut },
		{ time = done, joints = rest },
	}, false, action)
end
for id, stance in Poses.stances do
	for name, base in { Idle = stance.idle, Run = stance.run } do
		local high = table.clone(base)
		PoseMath.stack(high, stance.bob, 1)
		local half = 0.5 / stance.bobHz
		sequence(`Stance_{id}_{name}`, {
			{ time = 0, joints = base, style = style.CubicV2 },
			{ time = half, joints = high, style = style.CubicV2 },
			{ time = half * 2, joints = base },
		}, true, if name == "Idle" then idle else movement)
	end
end
for id, stance in Poses.stances do
	if stance.roll then
		-- The weapon arm points straight ahead, as it does in the game.
		local joints = table.clone(stance.roll)
		joints.RightUpperArm = PoseMath.ahead(joints.LowerTorso * joints.UpperTorso, CFrame.identity)
		sequence("Roll_" .. id, {
			{ time = 0, joints = {}, style = style.CubicV2, direction = direction.Out },
			{ time = 0.1, joints = joints },
			{ time = 0.35, joints = joints },
		}, false, action)
	end
end
local B = Poses.body
local none: { [string]: CFrame } = {}
sequence(
	"Body_Jump",
	{ { time = 0, joints = none, style = style.CubicV2 }, { time = 0.2, joints = B.airborne } },
	false,
	movement
)
sequence(
	"Body_Fall",
	{ { time = 0, joints = B.airborne, style = style.CubicV2 }, { time = 0.25, joints = B.falling } },
	false,
	movement
)
local dip = table.clone(B.crouch)
dip.LowerTorso = CFrame.new(0, -B.landDrop, 0)
sequence("Body_Land", {
	{ time = 0, joints = none, style = style.CubicV2, direction = direction.Out },
	{ time = 0.08, joints = dip, style = style.CubicV2 },
	{ time = 0.35, joints = none },
}, false, action)
sequence(
	"Body_RollTuck",
	{ { time = 0, joints = none, style = style.CubicV2 }, { time = 0.12, joints = B.tuck } },
	false,
	action
)
for name, turn in
	{
		Front = CFrame.Angles(math.rad(B.flinch), 0, 0),
		Back = CFrame.Angles(math.rad(-B.flinch), 0, 0),
		Left = CFrame.Angles(0, 0, math.rad(-B.flinch)),
		Right = CFrame.Angles(0, 0, math.rad(B.flinch)),
	}
do
	sequence("Flinch_" .. name, {
		{ time = 0, joints = none, style = style.CubicV2, direction = direction.Out },
		{
			time = 0.07,
			joints = { UpperTorso = turn, Head = turn:Lerp(CFrame.identity, 0.5) },
			style = style.CubicV2,
		},
		{ time = 0.4, joints = none },
	}, false, action)
end

local old = Storage:FindFirstChild("SlothPoses")
if old then
	old:Destroy()
end
folder.Parent = Storage
if rig then
	-- Where the Animation Editor looks for a rig's saved clips.
	local saves = rig:FindFirstChild("AnimSaves")
	if saves and saves:IsA("ObjectValue") and (saves.Value == nil or saves.Value == old) then
		saves.Value = folder
	elseif not saves then
		local link = Instance.new("ObjectValue")
		link.Name = "AnimSaves"
		link.Value = folder
		link.Parent = rig
	elseif saves:IsA("ObjectValue") and saves.Value then
		-- Keep the clips already saved on this rig, and add copies of these beside them.
		for _, clip in folder:GetChildren() do
			local previous = saves.Value:FindFirstChild(clip.Name)
			if previous then
				previous:Destroy()
			end
			clip:Clone().Parent = saves.Value
		end
	end
end
if recording then
	History:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(
	`Exported {#folder:GetChildren()} KeyframeSequences to ServerStorage.SlothPoses{if rig
		then " and linked them to " .. rig.Name
		else ""}`
)
