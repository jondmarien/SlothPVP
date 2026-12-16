--!strict
local C = require(game.ReplicatedStorage.SlothModules).Config.Theme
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
	local length = if weapon == "StopSign" or weapon == "FeatherDuster"
		then 4
		elseif weapon == "Scissors" then 3
		else 1.45
	piece(hand, weapon, v(0.22, 0.22, length), v(0, 0, -length / 2), C.ink)
	if weapon == "StopSign" then
		for i = 0, 1 do
			piece(hand, "Sign", v(1.85, 1.85, 0.18), v(0, 0, -4), C.coral, nil, CFrame.Angles(0, 0, i * math.pi / 4))
		end
		piece(hand, "Stripe", v(1.6, 0.4, 0.25), v(0, 0, -4), C.cream)
	elseif weapon == "Scissors" then
		-- Two long blades crossed in an X, with a finger ring behind each.
		for _, i in { -1, 1 } do
			piece(hand, "Blade", v(0.14, 0.62, 4.2), v(i * 0.16, 0, -3.1), C.cream, nil, CFrame.Angles(0, i * 0.1, 0))
			piece(hand, "Ring", v(0.16, 0.9, 0.9), v(i * 0.42, 0, 0.5), C.gold, disc, CFrame.Angles(0, math.pi / 2, 0))
		end
	elseif weapon == "Cymbals" then
		for _, i in { -1, 1 } do
			piece(hand, "Brass", v(0.16, 2, 2), v(i * 0.45, 0, -1), C.gold, disc)
		end
	elseif weapon == "FeatherDuster" then
		for i = -2, 2 do
			piece(
				hand,
				"Plume",
				v(0.5, 0.5, 1.85),
				v(i * 0.29, 0, -4),
				if i % 2 == 0 then C.cream else C.lilac,
				ball,
				CFrame.Angles(0, -i * 0.2, 0)
			)
		end
	elseif weapon == "BoxFan" then
		piece(hand, "Case", v(2, 2, 0.6), v(0, 0, -1), C.mint)
		for i = 0, 2 do
			piece(hand, "Blade", v(1.8, 0.26, 0.8), v(0, 0, -1), C.ink, nil, CFrame.Angles(0, 0, i * math.pi / 3))
		end
	elseif weapon == "Hose" then
		piece(hand, "Nozzle", v(2, 0.68, 0.68), v(0, 0, -1.25), C.gold, disc, CFrame.Angles(0, math.pi / 2, 0))
		piece(hand, "Grip", v(0.48, 1, 0.5), v(0, -0.5, -0.55), C.mint)
	end
	kit.Parent = character
end
return equip
