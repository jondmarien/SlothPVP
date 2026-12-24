--!strict
local Modules = require(game.ReplicatedStorage.SlothModules)
local Config, PoseMath = Modules.Config, Modules.PoseMath
local Props = require(script.Parent.Props)
local C, Holds, Wear, Manifest = Config.Theme, Config.WeaponMeshes, Config.StyleMeshes, Config.MeshManifest
local meshes = game:GetService("ServerStorage"):WaitForChild("WeaponMeshes")
local v = Vector3.new
local HEAD = 1.2 -- the head width the hats are modelled for
-- Puts one Style mesh on the avatar (Config/StyleMeshes). False when it is not imported yet or the rig has no such limb.
local function wear(character: Model, kit: Model, item: typeof(Wear.Wizard[1])): boolean
	local limb = character:FindFirstChild(item.limb) :: BasePart?
	local mesh = limb and Props.mesh("StyleMeshes", item.mesh)
	if not limb or not mesh then
		return false
	end
	local size = limb.Size
	local k = Vector3.one
	local at: CFrame
	if item.fit == "foot" then
		-- Boots stretch to the foot's own width and length; their sole meets its underside.
		k = v(math.clamp(size.X, 0.4, 1.4), math.clamp(size.X, 0.7, 1.15), math.clamp(size.Z, 0.6, 1.6))
		at = CFrame.new(0, -size.Y / 2, 0)
	else
		k *= math.clamp(size.X / (if item.fit == "head" then HEAD else item.width or size.X), 0.75, 1.3)
		local hook = item.at and limb:FindFirstChild(item.at) :: Attachment?
		-- Position only: some avatars turn these attachments.
		at = CFrame.new(if hook then hook.Position else v(0, size.Y / 2, 0))
	end
	local entry = Manifest[item.mesh]
	mesh.Size = entry.size * k
	mesh.CFrame = limb.CFrame * at * CFrame.new(entry.center * k) * mesh.CFrame.Rotation
	mesh.Parent = kit
	Props.weld(limb, mesh)
	if item.fit == "head" then
		-- Big hair pokes through every Style hat, so the player's own hair and hats make way. Respawning brings them back.
		for _, a in character:GetChildren() do
			local kind = a:IsA("Accessory") and a.AccessoryType
			if kind == Enum.AccessoryType.Hair or kind == Enum.AccessoryType.Hat then
				a:Destroy()
			end
		end
	end
	return true
end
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
	-- Simple props that stand in until the Style's meshes are imported.
	local function stand()
		local torso = (character:FindFirstChild("UpperTorso") or root) :: BasePart
		local behind = torso.Size.Z / 2
		if style == "Robot" then
			-- Boxy helmet with two lit lenses, a pair of batteries, and a thruster behind each heel.
			local head = (character:FindFirstChild("Head") or root) :: BasePart
			local look = CFrame.Angles(0, math.pi / 2, 0)
			piece(head, style, head.Size * 1.2, Vector3.zero, tint)
			for _, i in { -1, 1 } do
				local eye = v(i * 0.3, 0.06, -0.6) * head.Size
				piece(head, "Bezel", v(0.16, 0.6, 0.6), eye - v(0, 0, 0.02), C.robot.bezel, disc, look)
				piece(head, "Lens", v(0.16, 0.36, 0.36), eye - v(0, 0, 0.07), C.robot.lens, disc, look).Material =
					Enum.Material.Neon
				local up = CFrame.Angles(0, 0, math.pi / 2)
				piece(torso, "Battery", v(1.5, 0.72, 0.72), v(i * 0.37, 0, behind + 0.36), C.cream, disc, up)
				local foot = character:FindFirstChild(if i < 0 then "LeftFoot" else "RightFoot") :: BasePart?
				if foot then
					local heel = v(0, 0.35, foot.Size.Z / 2 + 0.16)
					piece(foot, "Thruster", v(0.8, 0.32, 0.32), heel, C.robot.flame, disc, up)
				end
			end
		elseif style == "Hedgehog" then
			for i = -2, 2 do
				piece(
					root,
					style,
					v(0.44, 0.44, 1.6),
					v(i * 0.37, 0.72, 1),
					tint,
					nil,
					CFrame.Angles(-0.55, i * 0.26, 0)
				)
			end
		elseif style == "Astronaut" then
			for _, i in { -1, 1 } do
				piece(root, style, v(1.95, 0.76, 0.76), v(i * 0.48, 0, 1), tint, disc, CFrame.Angles(0, 0, math.pi / 2))
			end
		elseif style == "Wizard" then
			-- A stepped cone seated on the head itself: the brim sits just below its top, so it never floats.
			local head = (character:FindFirstChild("Head") or root) :: BasePart
			local hook = head:FindFirstChild("HatAttachment") :: Attachment?
			local top = if hook then hook.Position else v(0, head.Size.Y / 2, 0)
			local k = math.clamp(head.Size.X / HEAD, 0.75, 1.3)
			local flat = CFrame.Angles(0, 0, math.pi / 2)
			piece(head, style, v(0.12, 1.86, 1.86) * k, top - Vector3.yAxis * 0.24 * k, tint, disc, flat)
			piece(head, "Band", v(0.16, 1.3, 1.3) * k, top - Vector3.yAxis * 0.12 * k, C.gold, disc, flat)
			for i = 0, 6 do
				local wide = 1.24 - i * 0.18
				local up = top + v(0, 0.05 + i * 0.2, i * i * 0.012) * k
				piece(head, style, v(0.22, wide, wide) * k, up, tint, disc, flat)
			end
			piece(torso, "Grimoire", v(1.2, 1.5, 0.4), v(0, 0, behind + 0.2), tint:Lerp(C.ink, 0.5))
		elseif style == "Zombie" then
			for i = 1, 3 do
				piece(root, style, v(0.3, 1, 0.35), v(-1 + i * 0.42, 1.35, 1), tint, nil, CFrame.Angles(0.7, 0, 0.5))
			end
		else
			for _, i in { -1, 1 } do
				piece(root, style, v(1.1, 0.8, 1.35), v(i * 1.24, 0.64, 0), tint, ball)
			end
			piece(torso, "Cape", v(1.9, 1.7, 0.12), v(0, -0.05, behind + 0.12), tint:Lerp(C.ink, 0.3))
		end
	end
	local worn = false
	for _, item in Wear[style] or {} do
		worn = wear(character, kit, item) or worn
	end
	if not worn then
		stand()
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
	local pair = if canPose("Right") and canPose("Left") then hold.pair else nil
	local mount = if twoHanded then root else hand
	local seat = if twoHanded
		then root.CFrame * CFrame.new(hold.at :: Vector3)
		elseif fist then fist.WorldCFrame
		else hand.CFrame
	mesh:PivotTo(seat * hold.turn * CFrame.new(-hold.grip))
	local inLeft: { [Instance]: boolean } = {}
	if pair then
		local bar = mesh:FindFirstChild(pair.bar, true) :: BasePart
		local spare = bar:Clone()
		spare.Parent = bar.Parent
		for side, held in { Right = { bar, pair.Right }, Left = { spare, pair.Left } } :: { [string]: { any } } do
			local _, palm = arm(side)
			local seated = (palm :: Attachment).WorldCFrame
			local half = mesh:FindFirstChild(held[2], true) :: BasePart
			local inwards = if side == "Right" then -pair.inset else pair.inset
			held[1].CFrame = seated * hold.turn
			half.CFrame = seated * CFrame.new(inwards, 0, 0) * hold.turn
			if side == "Left" then
				inLeft[spare], inLeft[half] = true, true
			end
		end
	end
	local carrier: BasePart? = nil
	for _, p in mesh:GetDescendants() do
		if p:IsA("BasePart") then
			if inLeft[p] then
				Props.weld(character:FindFirstChild("LeftHand") :: BasePart, p)
			elseif not twoHanded then
				Props.weld(mount, p)
			elseif carrier then
				Props.weld(carrier, p)
			else
				-- The two-hander hangs on one mechanical joint (not an avatar joint), so clients can animate its kick
				-- through Transform; the fists follow through their IK targets on the grips.
				carrier = p
				local joint = Instance.new("Motor6D")
				joint.Name = "WeaponMount"
				joint.C0 = mount.CFrame:ToObjectSpace(p.CFrame)
				joint.Part0 = mount
				joint.Part1 = p
				joint.Parent = p
			end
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
		if pair or twoHanded then
			ik.SmoothTime = 0 -- the default lag leaves fists behind in a kick, and a clap short of closing
		end
		ik.Parent = humanoid
	end
	-- Avatar joint limits stop the fists short of what both hands hold, so those arms go without them.
	for _, side in { "Right", "Left" } do
		for _, limb in { "UpperArm", "LowerArm", "Hand" } do
			local part = character:FindFirstChild(side .. limb)
			local socket = part and part:FindFirstChildWhichIsA("BallSocketConstraint")
			if socket then
				socket.LimitsEnabled = not (twoHanded or pair)
			end
		end
	end
	if twoHanded then
		for side, gripName in hold.hands :: { [string]: string } do
			local part = mesh:FindFirstChild(gripName, true) :: BasePart?
			if part then
				reach(side, part, CFrame.new(part.Position) * root.CFrame.Rotation)
			end
		end
	elseif pair then
		reach("Right", root, root.CFrame * pair.at)
		reach("Left", root, root.CFrame * PoseMath.mirror(pair.at))
	elseif fist then
		reach("Right", root, root.CFrame * CFrame.new(1, 0.45, -1.7))
	end
end
return equip
