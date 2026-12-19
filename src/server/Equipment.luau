--!strict
local Config = require(game.ReplicatedStorage.SlothModules).Config
local C, Holds = Config.Theme, Config.WeaponMeshes
local meshes = game:GetService("ServerStorage"):WaitForChild("WeaponMeshes")
local v = Vector3.new
local function equip(character: Model, style: string, weapon: string)
	local old = character:FindFirstChild("Kit")
	if old then
		old:Destroy()
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local hand = (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm") or root) :: BasePart
	local kit = Instance.new("Model")
	kit.Name = "Kit"
	local tint = (C.styles :: { [string]: Color3 })[style]
	local function piece(
		base: BasePart,
		name: string,
		size: Vector3,
		pos: Vector3,
		color: Color3,
		shape: Enum.PartType?,
		rotation: CFrame?
	)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Shape = shape or Enum.PartType.Block
		p.Massless = true
		p.CanQuery = false
		p.CanCollide = false
		p.CanTouch = false
		p.CFrame = base.CFrame * CFrame.new(pos) * (rotation or CFrame.identity)
		p.Parent = kit
		local w = Instance.new("WeldConstraint")
		w.Part0 = base
		w.Part1 = p
		w.Parent = p
		return p
	end
	local ball, disc = Enum.PartType.Ball, Enum.PartType.Cylinder
	if style == "Unicycle" then
		piece(root, style, v(0.45, 2, 2), v(0, -2, 0.15), tint, disc)
		piece(root, "Hub", v(0.55, 0.75, 0.75), v(0, -2, 0.15), C.ink, disc)
	elseif style == "Hedgehog" then
		for i = -2, 2 do
			piece(root, style, v(0.44, 0.44, 1.6), v(i * 0.37, 0.72, 1), tint, nil, CFrame.Angles(-0.55, i * 0.26, 0))
		end
	elseif style == "Astronaut" then
		for _, i in { -1, 1 } do
			piece(root, style, v(1.95, 0.76, 0.76), v(i * 0.48, 0, 1), tint, disc, CFrame.Angles(0, 0, math.pi / 2))
		end
	elseif style == "Wizard" then
		for i = 0, 4 do
			piece(
				root,
				style,
				v(0.28, if i == 0 then 3 else 2 - i * 0.38, if i == 0 then 3 else 2 - i * 0.38),
				v(0, 2.45 + i * 0.27, 0),
				tint,
				disc,
				CFrame.Angles(0, 0, math.pi / 2)
			)
		end
	elseif style == "Zombie" then
		for i = 1, 3 do
			piece(root, style, v(0.3, 1, 0.35), v(-1 + i * 0.42, 1.35, 1), tint, nil, CFrame.Angles(0.7, 0, 0.5))
		end
	else
		for _, i in { -1, 1 } do
			piece(root, style, v(1.1, 0.8, 1.35), v(i * 1.24, 0.64, 0), tint, ball)
		end
	end
	-- The weapon mesh (assets/models/WeaponMeshes), held in the usual Roblox tool pose: arm raised in front, the
	-- weapon in the fist at the hand's grip attachment. A two-hander rides on the root at chest height instead and
	-- both fists close on its grips. IK raises the arms; rigs without grip attachments just weld it to the hand.
	local hold = Holds[weapon]
	local mesh = (meshes:WaitForChild(weapon) :: Model):Clone()
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local fist = hand:FindFirstChild("RightGripAttachment") :: Attachment?
	-- The upper arm and grip attachment IK needs to pose one arm, if this rig has them.
	local function arm(side: string): (Instance?, Instance?)
		local sideHand = character:FindFirstChild(side .. "Hand")
		return character:FindFirstChild(side .. "UpperArm"),
			sideHand and sideHand:FindFirstChild(side .. "GripAttachment")
	end
	local function canPose(side: string): boolean
		local upper, grip = arm(side)
		return humanoid ~= nil and upper ~= nil and grip ~= nil
	end
	-- Only ride on the root when both arms can reach it; otherwise the two-hander goes in the hand like the rest.
	local twoHanded = hold.at ~= nil and hold.hands ~= nil and canPose("Right") and canPose("Left")
	local mount = if twoHanded then root else hand
	local seat = if twoHanded
		then root.CFrame * CFrame.new(hold.at :: Vector3)
		elseif fist then fist.WorldCFrame
		else hand.CFrame
	mesh:PivotTo(seat * hold.turn * CFrame.new(-hold.grip))
	for _, p in mesh:GetDescendants() do
		if p:IsA("BasePart") then
			local w = Instance.new("WeldConstraint")
			w.Part0 = mount
			w.Part1 = p
			w.Parent = p
		end
	end
	mesh.Parent = kit
	kit.Parent = character
	if not humanoid then
		return
	end
	for _, ik in humanoid:GetChildren() do
		if ik:IsA("IKControl") and ik.Name:sub(1, 5) == "KitIK" then
			ik:Destroy()
		end
	end
	for _, a in root:GetChildren() do
		if a:IsA("Attachment") and a.Name:sub(1, 5) == "KitIK" then
			a:Destroy()
		end
	end
	-- Put a fist at `where`, its grip attachment lined up with the character (+Y up, -Z forward).
	local function reach(side: string, parent: BasePart, where: CFrame)
		local upper, grip = arm(side)
		if not (upper and grip) then
			return
		end
		local target = Instance.new("Attachment")
		target.Name = "KitIK" .. side
		target.Parent = parent
		target.WorldCFrame = where
		local ik = Instance.new("IKControl")
		ik.Name = "KitIK" .. side
		ik.Type = Enum.IKControlType.Transform
		ik.ChainRoot = upper
		ik.EndEffector = grip
		ik.Target = target
		ik.Parent = humanoid
	end
	if twoHanded then
		for side, gripName in hold.hands :: { [string]: string } do
			local part = mesh:FindFirstChild(gripName, true) :: BasePart?
			if part then
				reach(side, part, CFrame.new(part.Position) * root.CFrame.Rotation)
			end
		end
	elseif fist then
		reach("Right", root, root.CFrame * CFrame.new(1, 0.45, -1.7))
	end
end
return equip
