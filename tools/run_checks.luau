--!strict
-- Runs the pure checks without Studio, with Lune (https://lune-org.github.io/docs): `lune run tools/run_checks`.
-- It loads the real modules from src against Lune's Roblox datatypes, with small stand-ins for services, then plays a
-- few simulated rounds of Greed and Wrath to check their props. The Studio test place is still the full suite.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

type Node = { Name: string, Parent: Node?, path: string?, children: { [string]: Node } }
local function tree(path: string, name: string, parent: Node?): Node
	local node: any = { Name = name, Parent = parent, path = nil, children = {} }
	node.WaitForChild = function(_, child)
		return node.children[child]
	end
	node.FindFirstChild = node.WaitForChild
	if fs.isDir(path) then
		for _, entry in fs.readDir(path) do
			local stem = entry:gsub("%.luau$", "")
			if entry == "init.luau" then
				node.path = path .. "/init.luau"
			elseif fs.isDir(path .. "/" .. entry) or entry:match("%.luau$") then
				node.children[stem] = tree(path .. "/" .. entry, stem, node)
			end
		end
	else
		node.path = path
	end
	return setmetatable(node, {
		__index = function(_, key)
			return node.children[key]
		end,
	}) :: any
end

local clock = 0
local storage: { [string]: any } = {}
local cache: { [string]: any } = {}
local services: { [string]: any } = {}
local env: { [string]: any } = {}
for _, name in
	{
		"CFrame",
		"Color3",
		"ColorSequence",
		"Enum",
		"Font",
		"Instance",
		"NumberRange",
		"NumberSequence",
		"NumberSequenceKeypoint",
		"PhysicalProperties",
		"UDim",
		"UDim2",
		"Vector2",
		"Vector3",
	}
do
	env[name] = (roblox :: any)[name]
end
-- Lune 0.10's CFrame.lookAt returns the inverse rotation, so build it from its axes the way Roblox documents it.
env.CFrame = setmetatable({
	lookAt = function(at: any, target: any, up: any?)
		local back = (at - target).Unit
		local right = (up or env.Vector3.yAxis):Cross(back).Unit
		return env.CFrame.fromMatrix(at, right, back:Cross(right), back)
	end,
}, { __index = env.CFrame })
-- Lune's random source is enough for spawn positions.
env.Random = {
	new = function()
		return {
			NextNumber = function(_, a: number?, b: number?)
				local lo, hi = a or 0, b or 1
				return lo + (hi - lo) * math.random()
			end,
			NextInteger = function(_, a: number, b: number)
				return math.random(a, b)
			end,
		}
	end,
}
env.time = function()
	return clock
end
env.workspace = {
	GetAttribute = function()
		return nil
	end,
}
env.warn = function(...)
	error("unexpected warning: " .. table.concat({ ... }, " "))
end
local function load(node: any): any
	local path = node.path :: string
	if cache[path] == nil then
		local scope = table.clone(env)
		scope.script, scope.require = node, load
		-- Two calls need a real instance where the stand-in workspace is a table.
		local source = fs.readFile(path):gsub("Parent = workspace", "Parent = WORLD")
		source = source:gsub("IsDescendantOf%(workspace%)", "IsDescendantOf(WORLD)")
		cache[path] = luau.load(luau.compile(source), { debugName = path, environment = scope })()
	end
	return cache[path]
end

local shared = tree("src/shared", "Shared")
local server = tree("src/server", "Server")
local Modules = {
	Config = load(shared),
	PoseMath = load(shared.children.PoseMath),
	MatchRules = load(shared.children.MatchRules),
	MeshFit = load(shared.children.MeshFit),
}
-- `require(game.ReplicatedStorage.SlothModules)` resolves to the table above.
local entry = { path = "SlothModules" }
cache.SlothModules = Modules
services.ServerStorage = {
	FindFirstChild = function(_, name: string)
		return storage[name]
	end,
}
services.StarterPlayer = { CharacterJumpPower = 50, CharacterJumpHeight = 7.2 }
env.game = {
	ReplicatedStorage = { SlothModules = entry },
	GetService = function(_, name: string)
		return services[name]
	end,
}
(Modules :: any).Simulation = load(shared.children.Simulation)

print(load(tree("src/tests", "tests").children.PresentationChecks)(Modules))

-- Modes ---------------------------------------------------------------------------------------------------------
local S = Modules.Config
local V3, New: any = env.Vector3, env.Instance.new
local function fighter(name: string, at: any): any
	local model = New("Model")
	model.Name = name
	local root = New("Part")
	root.Name = "HumanoidRootPart"
	root.Position = at
	root:SetAttribute("Playing", true)
	root:SetAttribute("LockUntil", 0)
	root:SetAttribute("InvulnerableUntil", 0)
	root.Parent = model
	return model
end
local function count(stage: any, name: string): number
	local n = 0
	for _, child in stage:GetChildren() do
		if child.Name:match(name) then
			n += 1
		end
	end
	return n
end
env.WORLD = env.Instance.new("Folder")
-- Welds do nothing here, as in the engine outside the workspace: only a whole-model move brings every part along.
roblox.implementMethod("Model", "PivotTo", function(model: any, cf: any)
	local base = model.PrimaryPart
	local by = if base then cf * (base.CFrame * base.PivotOffset):Inverse() else cf
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.CFrame = by * p.CFrame
			p.Position = p.CFrame.Position
		end
	end
end)
-- Stand-in imports: right names, deliberately at twice the built size to exercise the scale fix.
local function import(set: string, prefix: string)
	local folder = storage[set] or New("Folder")
	storage[set] = folder
	for mesh, entryData in S.MeshManifest do
		if entryData.model:match(prefix) then
			local p = New("MeshPart")
			p.Name = mesh
			p.Size = entryData.size * 2
			p.CFrame = env.CFrame.Angles(0, math.pi, 0)
			p.Parent = folder
		end
	end
end
local function greed()
	clock = 100
	local stage = New("Folder")
	local A = S.Tuning.Arena
	local far, eater = fighter("Far", A.center + V3.new(0, 90, 0)), fighter("Eater", A.center + V3.new(0, 90, 0))
	local mode = load(server.children.Modes.children.GreedMode).new()
	mode:Init({ stage = { model = stage }, fighters = { far, eater } })
	mode:Start()
	mode:Tick(clock)
	local apple = stage:FindFirstChild("Apple")
	assert(apple and apple:HasTag("VfxApple") and apple:GetAttribute("Armed") == false, "an apple drops unarmed")
	local leaf = apple.Apple_Leaf.CFrame.Position - apple.Apple_Body.CFrame.Position
	assert(leaf.Magnitude < 3, "the leaf drops with its apple")
	local gilded = apple:FindFirstChild("Apple_BodyArmed")
	assert(not gilded or (gilded.Transparency == 1 and apple.Apple_Body.Transparency == 0), "falls in its red skin")
	local high = apple.PrimaryPart.CFrame.Position.Y
	for _ = 1, 90 do
		clock += 1 / 60
		mode:Tick(clock)
	end
	assert(apple:GetAttribute("Armed") == true, "arms after landing")
	assert(high - apple.PrimaryPart.CFrame.Position.Y > S.Tuning.Greed.dropHeight - 1, "falls the full height")
	assert(not gilded or (gilded.Transparency == 0 and apple.Apple_Body.Transparency == 1), "turns gold")
	eater.HumanoidRootPart.Position = mode:Advise(eater).goal
	mode:Tick(clock)
	assert(mode:GetScores()[eater] == 1 and mode:GetScores()[far] == 0, "one apple, one point")
	for _ = 1, 600 do
		clock += 1 / 60
		mode:Tick(clock)
	end
	assert(count(stage, "Apple") <= S.Tuning.Greed.maxApples, "never more than two apples")
	mode:End()
	assert(count(stage, "Apple") == 0, "no apples left behind")
end
local function wrath()
	clock = 200
	local stage = New("Folder")
	local A = S.Tuning.Arena
	local safe, target = fighter("Safe", A.center + V3.new(0, 200, 0)), fighter("Target", A.center + V3.new(0, 3, 0))
	local mode = load(server.children.Modes.children.WrathMode).new()
	mode:Init({ stage = { model = stage }, fighters = { safe, target } })
	mode:Start()
	local kinds, hit = {}, false
	local last, turned = {}, 0
	for _ = 1, 60 * 40 do
		clock += 1 / 60
		mode:Tick(clock)
		for _, bolt in stage:GetChildren() do
			local kind = bolt:GetAttribute("Kind")
			kinds[kind] = true
			assert(bolt.Name == kind .. "Bolt" and bolt:HasTag("VfxBolt"), "bolts are named and tagged")
			-- Only the lightning spins, evenly and round its flight line, so its path stays straight.
			local cf = bolt.PrimaryPart.CFrame * bolt.PrimaryPart.PivotOffset
			local before = last[bolt]
			last[bolt] = cf
			if before then
				local step = cf.Position - before.Position
				assert(cf.LookVector:Dot(step.Unit) > 0.999, kind .. " flies nose first")
				local turn = math.deg(math.acos(math.clamp(cf.UpVector:Dot(before.UpVector), -1, 1)))
				local want = if kind == "Shocked" then 360 * S.Tuning.Wrath.shockSpin / 60 else 0
				assert(math.abs(turn - want) < 0.1, `{kind} turns {turn} degrees a frame, not {want}`)
				turned += turn
			end
		end
		hit = hit or (target:GetAttribute("BoltAt") or 0) > 0
	end
	assert(kinds.Oil and kinds.Glue and kinds.Shocked, "all three bolts fly")
	assert(turned > 360, "the lightning spins")
	assert(hit and not safe:GetAttribute("BoltAt"), "bolts only touch the fighter in their path")
	assert(math.abs(mode:GetScores()[safe] - 40) < 1.01, "a point a second")
	mode:End()
	assert(count(stage, "Bolt") == 0, "no bolts left behind")
end
greed()
wrath()
import("ModeMeshes", "")
greed()
wrath()
print("Mode prop checks passed: Greed and Wrath, with part stand-ins and with imported meshes")

-- Pose exporter ---------------------------------------------------------------------------------------------------
do
	local place = New("Folder")
	services.ServerStorage = place
	-- The Hose clips read its grips off the real mesh model.
	local weapons = New("Folder")
	weapons.Name = "WeaponMeshes"
	weapons.Parent = place
	local hose = roblox.deserializeModel(fs.readFile("assets/models/WeaponMeshes/Hose.rbxm"))[1]
	hose.Parent = weapons
	roblox.implementMethod("Model", "GetPivot", function(model: any)
		return model.WorldPivotData or env.CFrame.identity
	end)
	services.Selection = {
		Get = function()
			return {}
		end,
	}
	services.ChangeHistoryService = {
		TryBeginRecording = function()
			return nil
		end,
	}
	load({ path = "tools/export_poses.luau" })
	local out = place:FindFirstChild("SlothPoses")
	assert(#out:GetChildren() == 6 * 2 + 6 * 2 + 4 + 4 + 1, "every clip is exported")
	for _, clip in out:GetChildren() do
		assert(#clip:GetChildren() >= 2, clip.Name .. " has keyframes")
		for _, key in clip:GetChildren() do
			assert(key:FindFirstChild("HumanoidRootPart"), clip.Name .. " keys hang from the root")
		end
	end
	-- Walk the exported right arm of each one-handed hold: the grip must end up where the game's IK puts it.
	local frame = env.CFrame
	local function joint(c0: any, pose: any, c1: any): any
		return frame.new(c0) * pose.CFrame * frame.new(-c1)
	end
	for id, hold in S.WeaponMeshes do
		if not hold.hands then
			local pose = out:FindFirstChild("Hold_" .. id):GetChildren()[1].HumanoidRootPart.LowerTorso
			local at = joint(V3.new(0, -1, 0), pose, V3.new(0, -0.2, 0))
			at *= joint(V3.new(0, 0.2, 0), pose.UpperTorso, V3.new(0, -0.8, 0))
			local arm = pose.UpperTorso.RightUpperArm
			at *= joint(V3.new(1, 0.563, 0), arm, V3.new(-0.5, 0.394, 0))
			at *= joint(V3.new(0, -0.334, 0), arm.RightLowerArm, V3.new(0, 0.259, 0))
			at *= joint(V3.new(0, -0.501, 0), arm.RightLowerArm.RightHand, V3.new(0, 0.125, 0))
			at *= frame.new(0, -0.15, 0) * frame.Angles(math.rad(-90), 0, 0)
			local want = if hold.pair then hold.pair.at else frame.new(1, 0.45, -1.7)
			assert(
				(at.Position - want.Position).Magnitude < 0.02,
				id .. " fist is on its hold: " .. tostring(at.Position)
			)
			assert(at.LookVector:Dot(want.LookVector) > 0.999, id .. " fist faces its way")
		end
	end
	print("Pose exporter checks passed: " .. #out:GetChildren() .. " clips")
end

-- Equipment and stages -------------------------------------------------------------------------------------------
do
	local frame, I = env.CFrame, env.CFrame.identity
	local defaults: { [string]: { [string]: any } } = {
		Attachment = { WorldCFrame = I, Position = V3.zero },
		Part = { CFrame = I, Position = V3.zero, PivotOffset = I },
		Motor6D = { C0 = I, C1 = I },
	}
	env.Instance = {
		new = function(class: string)
			local made = roblox.Instance.new(class)
			for name, value in defaults[class] or {} do
				made[name] = value
			end
			return made
		end,
	}
	New = env.Instance.new
	roblox.implementMethod("Model", "GetBoundingBox", function()
		return I, V3.new(18, 20, 5)
	end)
	local world = New("Folder")
	env.WORLD, env.workspace = world, world
	local place = New("Folder")
	for _, set in { "HeroMeshes", "WeaponMeshes" } do
		local folder = New("Folder")
		folder.Name = set
		for _, file in fs.readDir("assets/models/" .. set) do
			if file:match("%.rbxm$") then
				roblox.deserializeModel(fs.readFile(`assets/models/{set}/{file}`))[1].Parent = folder
			end
		end
		folder.Parent = place
	end
	services.ServerStorage = {
		WaitForChild = function(_, name)
			return place:FindFirstChild(name)
		end,
		FindFirstChild = function(_, name)
			return storage[name]
		end,
	}
	-- WaitForChild is a DataModel wait; here everything is already loaded.
	roblox.implementMethod("Instance", "WaitForChild", function(parent: any, name: string)
		return parent:FindFirstChild(name)
	end)
	local function reload(...: string)
		for _, path in { "src/server/Props.luau", ... } do
			cache[path] = nil
		end
	end
	-- A blocky R15 body: limb sizes and heights with the feet at y = 0.
	local function body(): any
		local model = New("Model")
		local function limb(name: string, size: any, at: any, hook: string?, where: any?)
			local p = New("Part")
			p.Name, p.Size, p.CFrame = name, size, frame.new(at)
			if hook then
				local a = New("Attachment")
				a.Name, a.Position, a.WorldCFrame = hook, where, frame.new(at + where)
				a.Parent = p
			end
			p.Parent = model
		end
		limb("HumanoidRootPart", V3.new(2, 2, 1), V3.new(0, 3, 0))
		limb("Head", V3.new(1.2, 1.2, 1.2), V3.new(0, 4.6, 0), "HatAttachment", V3.new(0, 0.6, 0))
		limb("UpperTorso", V3.new(2, 1.6, 1), V3.new(0, 3.2, 0), "BodyBackAttachment", V3.new(0, 0, 0.5))
		for _, side in { "Left", "Right" } do
			local x = if side == "Left" then -1 else 1
			limb(
				side .. "UpperArm",
				V3.new(1, 1.17, 1),
				V3.new(1.5 * x, 3.4, 0),
				side .. "ShoulderAttachment",
				V3.new(0, 0.58, 0)
			)
			limb(
				side .. "Hand",
				V3.new(1, 0.3, 1),
				V3.new(1.5 * x, 2, 0),
				side .. "GripAttachment",
				V3.new(0, -0.15, 0)
			)
			limb(side .. "Foot", V3.new(1, 0.3, 1), V3.new(0.5 * x, 0.15, 0))
		end
		local hum = New("Humanoid")
		hum.HipHeight = 2
		hum.Parent = model
		return model
	end
	local function span(p: any): (number, number)
		return p.CFrame.Position.Y - p.Size.Y / 2, p.CFrame.Position.Y + p.Size.Y / 2
	end
	for _, imported in { false, true } do
		if imported then
			for mesh, entryData in S.MeshManifest do
				local set = if S.Styles[mesh:match("^%a+")]
					then "StyleMeshes"
					elseif mesh:match("^Apple") or mesh:match("Bolt_") then "ModeMeshes"
					elseif mesh:match("^Clock_") then "ClockMeshes"
					else "StageMeshes"
				if set ~= "ModeMeshes" then
					storage[set] = storage[set] or New("Folder")
					local p = New("MeshPart")
					p.Name, p.Size, p.PivotOffset = mesh, entryData.size, I
					p.CFrame = env.CFrame.Angles(0, math.pi, 0)
					p.Parent = storage[set]
				end
			end
		end
		reload("src/server/Equipment.luau", "src/server/Stage.luau", "src/server/ArenaStage.luau")
		local equip = load(server.children.Equipment)
		for style in S.Styles do
			for weapon in S.Weapons do
				local model = body()
				for _, kind in { "Hair", "Hat", "Face" } do
					local own = New("Accessory")
					own.Name, own.AccessoryType, own.Parent = kind, env.Enum.AccessoryType[kind], model
				end
				equip(model, style, weapon)
				equip(model, style, weapon)
				for _, kind in { "Hair", "Hat" } do
					assert(
						(model:FindFirstChild(kind) == nil) == imported,
						`{style} hat replaces the player's own {kind}`
					)
				end
				assert(model:FindFirstChild("Face"), "other accessories stay")
				local kits = 0
				for _, child in model:GetChildren() do
					kits += if child.Name == "Kit" then 1 else 0
				end
				assert(kits == 1, "re-equipping replaces the kit")
				local kit = model.Kit
				assert((kit:FindFirstChild("WeaponMount", true) ~= nil) == (weapon == "Hose"), weapon .. " mount")
				if weapon == "Hose" then
					-- A fist each side of the barrel, far enough forward that the forearms clear the chest.
					for side, x in { Right = 1, Left = -1 } do
						local goal = model.Humanoid:FindFirstChild("KitIK" .. side).Target.WorldCFrame
						assert(
							goal.X * x > 0.3 and goal.Z < -1.2,
							side .. " arm stays out of the chest: " .. tostring(goal)
						)
					end
				end
				if weapon == "Cymbals" then
					-- One in each hand, each on its own side, with a mirrored goal for the left fist.
					for side, x in { Right = 1, Left = -1 } do
						local half = kit:FindFirstChild("Cymbal_Disk_" .. side:sub(1, 1), true)
						local weld = half:FindFirstChildOfClass("WeldConstraint")
						assert(weld.Part0.Name == side .. "Hand", side .. " cymbal is in the " .. side .. " hand")
						assert(math.abs(half.CFrame.X - 1.18 * x) < 0.01, side .. " cymbal sits inside its fist")
						local goal = model.Humanoid:FindFirstChild("KitIK" .. side).Target.WorldCFrame
						assert(math.abs(goal.X - 0.85 * x) < 0.01, side .. " fist is held on its own side")
					end
				end
				if imported then
					local hat = kit:FindFirstChild(style .. "_Hat")
					local low, high = span(hat)
					assert(low < 5.2 and high > 5.2, style .. " hat wraps the top of the head")
					assert(hat.CFrame.LookVector.Z > 0.99, style .. " hat keeps the turn its import needs")
					local boots = 0
					for _, p in kit:GetChildren() do
						if p.Name == style .. "_Boot" then
							boots += 1
							local sole = span(p)
							assert(math.abs(sole) < 0.12, style .. " boots stand on the floor: " .. sole)
						end
					end
					assert(boots == 2, style .. " wears two boots")
				elseif style == "Wizard" then
					local low, high = math.huge, -math.huge
					for _, p in kit:GetChildren() do
						if p:IsA("BasePart") and p.Name == style then
							-- These discs lie on their side: X is their height.
							low = math.min(low, p.CFrame.Position.Y - p.Size.X / 2)
							high = math.max(high, p.CFrame.Position.Y + p.Size.X / 2)
						end
					end
					assert(low < 5 and low > 4.7 and high > 6, "the stand-in wizard hat sits on the head, not above it")
				end
			end
		end
		local stage = load(server.children.Stage)
		local arena = stage.use("Arena").model
		assert((arena:FindFirstChild("ArenaDrape") ~= nil) == imported, "drapes swap in when imported")
		assert((arena:FindFirstChild("Drape") ~= nil) == not imported, "and replace the plain ones")
		assert((arena:FindFirstChild("BanquetTable") ~= nil) == imported, "tables swap in when imported")
		local candles = 0
		for _, p in arena:GetChildren() do
			candles += if p.Name == "Candle" then 1 else 0
		end
		assert(candles == 16 * 6, "ARENA candles stay parts: " .. candles)
		stage.use("Obby")
		local royale = stage.use("Royale")
		local function marked(): number
			local n = 0
			for _, p in royale.model:GetChildren() do
				n += if p:GetAttribute("Crumbling") then 1 else 0
			end
			return n
		end
		royale.tick(S.Tuning.Royale.firstCrumbleSeconds - 1)
		assert(marked() == S.Tuning.Arena.segments, "only the ring about to crumble is marked: " .. marked())
		royale.tick(S.Tuning.Royale.firstCrumbleSeconds)
		assert(marked() == 0, "a crumbled ring is not")
		stage.teardown()
	end
	print("Equipment and stage checks passed: 6 styles x 6 weapons, before and after import")
end

-- Client smoke test -----------------------------------------------------------------------------------------------
-- Drives the effects and the pose controller through a fight with every weapon and Style. Lune rejects unknown classes
-- and properties, so this catches typos and dead code paths; how it looks still needs Studio.
do
	local I = env.CFrame.identity
	local emitted = 0
	-- Lune keeps no defaults for properties the engine works out, so new instances get them here.
	local defaults: { [string]: { [string]: any } } = {
		Attachment = { WorldCFrame = I },
		Part = { AssemblyLinearVelocity = V3.zero },
		Motor6D = { Transform = I, C0 = I, C1 = I },
		AnimationConstraint = { Transform = I },
		Animator = { EvaluationThrottled = false },
		IKControl = { Offset = I, Weight = 1, Enabled = true },
	}
	New = function(class: string)
		local made = roblox.Instance.new(class)
		for name, value in defaults[class] or {} do
			made[name] = value
		end
		return made
	end
	roblox.implementMethod("ParticleEmitter", "Emit", function(_, n: number)
		assert(n >= 1 and n == math.floor(n), "bursts emit whole particles")
		emitted += n
	end)
	local world = New("Folder")
	env.workspace = setmetatable({}, {
		__index = function(_, key)
			if key == "CurrentCamera" then
				return { CFrame = env.CFrame.new(S.Tuning.Arena.center + V3.new(0, 20, 40)) }
			elseif key == "Raycast" then
				return function(_, from: any, by: any)
					return if from.Y + by.Y <= 0 then {} else nil
				end
			end
			return function(_, ...)
				return (world :: any)[key](world, ...)
			end
		end,
	})
	local function signal()
		local list = {}
		return {
			Connect = function(_, fn)
				local c = { Connected = true, fn = fn } :: any
				c.Disconnect = function()
					c.Connected = false
				end
				table.insert(list, c)
				return c
			end,
			fire = function(...)
				for _, c in table.clone(list) do
					if c.Connected then
						c.fn(...)
					end
				end
			end,
		}
	end
	local run: any = { PreRender = signal(), PreAnimation = signal() }
	local steps = {}
	run.BindToSimulation = function(_, fn)
		table.insert(steps, fn)
	end
	services.RunService = run
	services.UserInputService = { TouchEnabled = false, KeyboardEnabled = true }
	services.GuiService = { ReducedMotionEnabled = false }
	services.Players = {
		GetPlayers = function()
			return {}
		end,
	}
	local added, removed = signal(), signal()
	services.CollectionService = {
		GetInstanceAddedSignal = function(_, tag)
			return {
				Connect = function(_, fn)
					return added:Connect(function(t, m)
						if t == tag then
							fn(m)
						end
					end)
				end,
			}
		end,
		GetInstanceRemovedSignal = function(_, tag)
			return {
				Connect = function(_, fn)
					return removed:Connect(function(t, m)
						if t == tag then
							fn(m)
						end
					end)
				end,
			}
		end,
		GetTagged = function()
			return {}
		end,
	}
	env.RaycastParams = {
		new = function()
			return {}
		end,
	}
	local later = {}
	env.task = {
		delay = function(seconds: number, fn)
			table.insert(later, { at = clock + seconds, fn = fn })
		end,
	}
	env.os = {
		clock = function()
			return clock
		end,
	}
	env.Instance = { new = New }
	env.WORLD = world
	local client = tree("src/client", "Client")

	-- A rig with a kit and the attributes the server keeps on it. `upgraded` gives it the Avatar Joint Upgrade's joints
	-- and an Animator; without it, it is an old Motor6D rig with none.
	local function rig(name: string, x: number, upgraded: boolean): any
		local model = fighter(name, S.Tuning.Arena.center + V3.new(x, 3, 0))
		local root = model.HumanoidRootPart
		root.Size = V3.new(2, 2, 1)
		root.CFrame = env.CFrame.new(root.Position)
		local hum = New("Humanoid")
		hum.HipHeight = 2
		hum.Parent = model
		local ik = New("IKControl")
		ik.Name = "KitIKRight"
		ik.Parent = hum
		for _, limb in
			{
				"LowerTorso",
				"UpperTorso",
				"Head",
				"LeftUpperArm",
				"RightUpperArm",
				"RightLowerArm",
				"RightHand",
				"LeftUpperLeg",
				"LeftFoot",
				"RightFoot",
				"LeftHand",
			}
		do
			local p = New("Part")
			p.Name, p.Size = limb, V3.new(1, 0.3, 1)
			p.CFrame, p.Position = root.CFrame, root.Position
			p.Parent = model
			if upgraded then
				local a0, a1 = New("Attachment"), New("Attachment")
				a0.CFrame, a1.CFrame = I, I
				a0.Parent, a1.Parent = root, p
				-- Both classes share the limb, so the joint has to be picked by class.
				for _, class in { "BallSocketConstraint", "AnimationConstraint" } do
					local j = New(class)
					j.Attachment0, j.Attachment1 = a0, a1
					j.Parent = p
				end
			else
				local j = New("Motor6D")
				j.Part0, j.Part1 = root, p
				j.Parent = p
			end
		end
		if upgraded then
			New("Animator").Parent = hum
		end
		local kit = New("Model")
		kit.Name = "Kit"
		for _, fx in S.Vfx.weapons do
			local p = New("Part")
			p.Name = fx.part
			p.Size = V3.new(0.2, 1, 3)
			p.CFrame, p.Position = root.CFrame, root.Position
			p.Parent = kit
		end
		local target = New("Attachment")
		target.CFrame = env.CFrame.new(1, 0.45, -1.7)
		target.Parent = root
		ik.Target = target
		kit.Parent = model
		model.Parent = world
		return model
	end
	local bot = rig("Practice Bot", 0, true)
	services.Players.GetPlayers = function()
		return { { Character = rig("Rival", 4, false) } }
	end
	local rival = services.Players:GetPlayers()[1].Character
	services.Players.GetPlayers = function()
		return { { Character = rival } }
	end

	clock = 500
	load(
		client.children["PoseController.client"] or { path = "src/client/PoseController.client.luau", Parent = client }
	)
	local WeaponFx = load(client.children.Vfx.children.WeaponFx)
	local StyleFx = load(client.children.Vfx.children.StyleFx)
	local ModeFx = load(client.children.Vfx.children.ModeFx)
	local function frames(seconds: number, each: ((number) -> ())?)
		for i = 1, math.ceil(seconds * 60) do
			clock += 1 / 60
			if each then
				each(i)
			end
			run.PreAnimation.fire(1 / 60)
			for _, limb in bot:GetChildren() do
				local j = limb:FindFirstChildOfClass("AnimationConstraint")
				if j and not bot.Humanoid.Animator.EvaluationThrottled then
					j.Transform = I -- the Animator's fresh pose
				end
			end
			for _, fn in steps do
				fn()
				fn() -- a replayed step must not stack the offset twice
			end
			run.PreRender.fire(1 / 60)
			StyleFx.update()
			ModeFx.update()
			for k = #later, 1, -1 do
				if clock >= later[k].at then
					table.remove(later, k).fn()
				end
			end
		end
	end
	local function effects(): number
		return #world.SlothFx:GetDescendants()
	end
	local root = bot.HumanoidRootPart
	local moved = 0
	for style in S.Styles do
		for weapon in S.Weapons do
			root:SetAttribute("Style", style)
			root:SetAttribute("Weapon", weapon)
			rival.HumanoidRootPart:SetAttribute("Weapon", weapon)
			frames(0.1)
			root:SetAttribute("SwingAt", clock)
			WeaponFx.swing(root, weapon)
			frames(0.3, function()
				moved = math.max(moved, bot.Humanoid.KitIKRight.Offset.Position.Magnitude)
			end)
			root:SetAttribute("Push", V3.new(40, 0, 0))
			root:SetAttribute("HitAt", clock)
			WeaponFx.hit(root)
			frames(0.2, function()
				local pose = bot.UpperTorso.AnimationConstraint.Transform
				assert(pose.Position.Magnitude < 1 and pose.UpVector.Y > 0.3, "poses stay sane: " .. tostring(pose))
			end)
			root:SetAttribute("RollAt", clock)
			root:SetAttribute("RollUntil", clock + 0.4)
			frames(1.2)
			root:SetAttribute("SwingAt", 0)
		end
	end
	assert(moved > 0.5, "the fist moves in a swing")
	-- The Robot's thruster roll: flames at both heels only while it rolls, no light or sparks under Reduce Motion.
	local function burning(): (number, number, number)
		local flames, lights, trails = 0, 0, 0
		for _, d in world.SlothFx:GetDescendants() do
			local close = d.Parent:IsA("Attachment")
				and (d.Parent.WorldCFrame.Position - root.CFrame.Position).Magnitude < 3.5
			if d:IsA("Trail") and d.Enabled then
				trails += 1
			elseif close and d:IsA("PointLight") and d.Enabled then
				lights += 1
			elseif
				close
				and d:IsA("ParticleEmitter")
				and d.Enabled
				and d.Texture == S.Vfx.styles.Robot.jets.texture
			then
				flames += 1
			end
		end
		return flames, lights, trails
	end
	root:SetAttribute("Weapon", "StopSign")
	for _, style in { "Robot", "Hedgehog" } do
		for _, calm in { false, true } do
			services.GuiService.ReducedMotionEnabled = calm
			root:SetAttribute("Style", style)
			frames(0.5)
			local flames, lights, trails = burning()
			assert(flames == 0 and lights == 0 and trails == 0, style .. " is quiet before it rolls")
			root:SetAttribute("RollAt", clock)
			root:SetAttribute("RollUntil", clock + 0.4)
			frames(0.2)
			flames, lights, trails = burning()
			local robot = style == "Robot"
			assert(flames == (if robot then 2 else 0), `{style} rolls with {flames} thruster flames`)
			assert(lights == (if robot and not calm then 2 else 0), `{style} rolls with {lights} thruster lights`)
			if robot then
				assert(trails == (if calm then 0 else 1), "Reduce Motion drops the Robot's streak")
				local hips = bot.LowerTorso.AnimationConstraint.Transform
				assert(hips.UpVector.Z < -0.6, "the Robot dives forward: " .. tostring(hips))
				-- IK has let go, and the arm points dead ahead with the weapon level, however the body leans.
				local ik = bot.Humanoid.KitIKRight
				assert(not ik.Enabled and ik.Weight < 0.01, "IK lets go in the dash")
				local arm = hips * bot.UpperTorso.AnimationConstraint.Transform
				for _, limb in { "RightUpperArm", "RightLowerArm", "RightHand" } do
					arm *= bot[limb].AnimationConstraint.Transform
				end
				assert(
					arm.Rotation:FuzzyEq(env.CFrame.Angles(math.pi / 2, 0, 0), 0.05),
					"level weapon: " .. tostring(arm)
				)
			else
				assert(bot.Humanoid.KitIKRight.Enabled, style .. " keeps its hold")
			end
			frames(1)
			flames, lights, trails = burning()
			assert(flames == 0 and lights == 0 and trails == 0, style .. " stops with the roll")
			local ik = bot.Humanoid.KitIKRight
			assert(ik.Enabled and ik.Weight > 0.99, "IK takes the weapon back after the roll")
		end
	end
	services.GuiService.ReducedMotionEnabled = false
	assert(emitted > 500, "effects emit")
	-- The strike arc sits at the full reach from the instant the server checks the hit, for every weapon.
	for id, weapon in S.Weapons do
		root:SetAttribute("Weapon", id)
		root:SetAttribute("SwingAt", clock)
		WeaponFx.swing(root, id)
		local startup = weapon.windupSeconds or S.Tuning.Weapon.startup[weapon.weight]
		frames(startup + 0.02)
		local farthest = 0
		for _, beam in world.SlothFx:GetDescendants() do
			if beam:IsA("Beam") and beam.Attachment0 then
				local at = beam.Attachment0.WorldCFrame.Position
				farthest = math.max(farthest, (at - root.CFrame.Position).Magnitude)
			end
		end
		local reach = S.Tuning.Weapon.reach[weapon.reach]
		assert(math.abs(farthest - reach) < 0.05, `{id} strike arc shows {farthest} of {reach} studs`)
		frames(1)
		root:SetAttribute("SwingAt", 0)
	end
	-- Reduce Motion drops every flash and expanding ring.
	services.GuiService.ReducedMotionEnabled = true
	local quiet = emitted
	local Kit = load(client.children.Vfx.children.Kit)
	for _, name in { "Flash", "Ring", "JumpRing" } do
		Kit.burst(name, root.CFrame)
		assert(emitted == quiet, name .. " respects Reduce Motion")
	end
	services.GuiService.ReducedMotionEnabled = false
	-- Jump and land.
	local ground = root.Position
	root.CFrame, root.Position = root.CFrame + V3.new(0, 12, 0), ground + V3.new(0, 12, 0)
	root.AssemblyLinearVelocity = V3.new(0, 40, 0)
	frames(0.3)
	root.AssemblyLinearVelocity = V3.new(0, -50, 0)
	frames(0.3)
	root.CFrame, root.Position = root.CFrame - V3.new(0, 12, 0), ground
	root.AssemblyLinearVelocity = V3.zero
	local lowest = 0
	frames(0.4, function()
		lowest = math.min(lowest, bot.LowerTorso.AnimationConstraint.Transform.Position.Y)
	end)
	assert(lowest < -0.1, "a hard landing dips the hips")
	-- Mode props, debuffs, the trap door and the lava.
	local before = effects()
	local arena, obby = New("Model"), New("Model")
	arena.Name, obby.Name = "ARENA", "OBBY"
	arena.Parent = world
	for _, kind in { "Oil", "Glue", "Shocked" } do
		local bolt = New("Model")
		bolt:SetAttribute("Kind", kind)
		bolt.Parent = arena
		added.fire("VfxBolt", bolt)
		bot:SetAttribute(kind .. "Until", clock + 1)
		frames(0.3)
		removed.fire("VfxBolt", bolt)
		bolt:Destroy()
	end
	local apple = New("Model")
	apple.Parent = arena
	added.fire("VfxApple", apple)
	frames(0.2)
	apple:SetAttribute("Armed", true)
	frames(0.5)
	assert(world.SlothFx:FindFirstChild("AppleArmed"), "an armed apple pulses")
	removed.fire("VfxApple", apple)
	for _, state in { "WARNING", "OPEN", "CLOSED" } do
		ModeFx.trapDoor(state)
		frames(0.3)
	end
	-- Reduce Motion holds the flashing door on coral, only while it is neon, and leaves it alone otherwise.
	local plate = New("Part")
	plate.Name, plate.Parent = "Trap Door", arena
	for _, calm in { false, true } do
		services.GuiService.ReducedMotionEnabled = calm
		plate.Color, plate.Material = S.Theme.gold, env.Enum.Material.Neon
		frames(0.1)
		assert(plate.Color == (if calm then S.Theme.coral else S.Theme.gold), "Reduce Motion steadies the trap door")
		plate.Color, plate.Material = S.Theme.cream, env.Enum.Material.SmoothPlastic
		frames(0.1)
		assert(plate.Color == S.Theme.cream, "and lets go of it when the warning ends")
	end
	-- It also holds the blinking ROYALE ring lit, even through a dark blink, and puts the floor colour back afterwards.
	local royale, ring = New("Model"), New("Part")
	local floor = S.Theme.stages.Royale.floor
	royale.Name, ring.Parent, royale.Parent = "ROYALE", royale, world
	for _, calm in { false, true } do
		services.GuiService.ReducedMotionEnabled = calm
		ring.Color, ring.Material = floor, env.Enum.Material.SmoothPlastic
		ring:SetAttribute("Crumbling", floor)
		frames(0.1)
		local lit = ring.Color == S.Theme.stages.Royale.crumble and ring.Material == env.Enum.Material.Neon
		assert(lit == calm, "Reduce Motion holds the crumbling ring lit")
		ring:SetAttribute("Crumbling", nil)
		frames(0.1)
		assert(ring.Color == floor and ring.Material == env.Enum.Material.SmoothPlastic, "and then lets go of it")
	end
	royale:Destroy()
	services.GuiService.ReducedMotionEnabled = false
	local rim = effects()
	obby.Parent = world
	frames(0.2)
	assert(world.SlothFx:FindFirstChild("LavaFx"), "lava smoulders on OBBY")
	obby.Parent = nil
	frames(2)
	assert(not world.SlothFx:FindFirstChild("LavaFx"), "and stops with it")
	-- A throttled Animator leaves last frame's pose in the joints, so nothing may be added to it. A rig with no Animator
	-- never gets a fresh pose at all, and must not drift either.
	local waist, old = bot.UpperTorso.AnimationConstraint, rival.UpperTorso.Motor6D
	frames(0.5)
	bot.Humanoid.Animator.EvaluationThrottled = true
	local frozen = waist.Transform
	root:SetAttribute("SwingAt", clock)
	frames(0.3)
	assert(waist.Transform == frozen, "a throttled rig is left alone")
	bot.Humanoid.Animator.EvaluationThrottled = false
	frames(0.1)
	assert(waist.Transform ~= frozen, "and picks up again afterwards")
	frames(5)
	assert(old.Transform.UpVector.Y > 0.9, "a rig without an Animator does not drift: " .. tostring(old.Transform))
	-- Turning the pose layer off lets go of everything, and nothing keeps piling up.
	world:SetAttribute("PoseLayer", false)
	frames(0.1)
	assert(
		bot.Humanoid.KitIKRight.Offset == I and bot.UpperTorso.AnimationConstraint.Transform == I,
		"PoseLayer=false is clean"
	)
	local resting = effects()
	for _ = 1, 20 do
		root:SetAttribute("SwingAt", clock)
		WeaponFx.swing(root, "Hose")
		WeaponFx.hit(root)
		frames(0.5)
	end
	frames(3)
	assert(effects() <= resting + 30, `effects are cleaned up: {before}, {rim}, {resting} -> {effects()}`)
	print(`Client smoke checks passed: 6 styles x 6 weapons, {emitted} particles`)

	-- The round clock, projected back onto a phone's screen. No meshes yet: it has to say so, and leave no trace.
	local folder: any = nil
	services.ReplicatedStorage = {
		FindFirstChild = function()
			return folder
		end,
		WaitForChild = function() end,
	}
	services.ContentProvider = {}
	services.TweenService = {
		GetValue = function(_, alpha: number)
			return alpha
		end,
	}
	env.task.spawn = function(fn)
		fn()
	end
	local view = env.Vector2.new(812, 375)
	local cam =
		{ CFrame = env.CFrame.new(5, 9, 2) * env.CFrame.Angles(-0.3, 1.1, 0), FieldOfView = 70, ViewportSize = view }
	local inner = env.workspace
	env.workspace = setmetatable({}, {
		__index = function(_, key)
			return if key == "CurrentCamera" then cam else inner[key]
		end,
	})
	local bound: any = nil
	run.BindToRenderStep = function(_, _, _, fn)
		bound = fn
	end
	run.UnbindFromRenderStep = function()
		bound = nil
	end
	local Clock = load(client.children.Clock)
	local screen = { AbsoluteSize = env.Vector2.new(812, 317) }
	local gold = S.Theme.gold
	assert(
		Clock.show(screen, 270, gold, 1.5) == false and not world:FindFirstChild("GrandfatherClock"),
		"no meshes yet"
	)
	folder = New("Folder")
	for _, name in S.Clock.parts do
		local p = New("MeshPart")
		p.Name, p.Size = name, S.MeshManifest[name].size * 2 -- an import at double size is put right
		p.CFrame = env.CFrame.Angles(0, math.pi, 0) -- and a stored half turn, from Open Cloud, is kept
		p.Parent = folder
	end
	local function pixel(at: any): any
		local p = cam.CFrame:PointToObjectSpace(at)
		local k = view.Y / 2 / math.tan(math.rad(cam.FieldOfView) / 2) / -p.Z
		return env.Vector2.new(view.X / 2 + p.X * k, view.Y / 2 - p.Y * k)
	end
	assert(Clock.show(screen, 270, gold, 1.5), "the clock shows once imported")
	local clockModel = world.GrandfatherClock
	clock += 1.2
	bound()
	local l = S.Clock.layout(812, 317)
	local case = clockModel.Clock_Case
	local top = pixel((case.CFrame * env.CFrame.new(0, case.Size.Y / 2, 0)).Position)
	local foot = pixel((case.CFrame * env.CFrame.new(0, -case.Size.Y / 2, 0)).Position)
	assert(math.abs(foot.Y - top.Y - l.height) < 4, `{foot.Y - top.Y} px tall, not {l.height}`)
	assert(math.abs((foot.Y + top.Y) / 2 - (58 + 317 / 2)) < 4, "level with the title")
	assert(math.abs((foot.X + top.X) / 2 - (406 + l.clockX)) < 6, "left of the title")
	-- Nine o'clock: the hour hand points left, the minute hand up, and both turn about the middle of the dial.
	local face, shrink = clockModel.Clock_Dial, case.Size.Y / S.Clock.height
	local dial = pixel((face.CFrame * env.CFrame.new(-S.MeshManifest.Clock_Dial.center * shrink)).Position)
	local hourAt, minuteAt =
		pixel(clockModel.Clock_HourHand.CFrame.Position), pixel(clockModel.Clock_MinuteHand.CFrame.Position)
	assert(hourAt.X < dial.X - 2 and math.abs(hourAt.Y - dial.Y) < 1, `nine o'clock: {hourAt} from {dial}`)
	assert(minuteAt.Y < dial.Y - 4 and math.abs(minuteAt.X - dial.X) < 2.5, `on the hour: {minuteAt} from {dial}`)
	assert(
		case.CFrame.LookVector:Dot(cam.CFrame.LookVector) > 0.85,
		"it keeps the half turn that makes it face the camera"
	)
	-- A second round starting early replaces it, and it cleans up after itself.
	Clock.show(screen, 300, gold, 1.5)
	local count = 0
	for _, child in world:GetChildren() do
		count += if child.Name == "GrandfatherClock" then 1 else 0
	end
	assert(count == 1 and bound, "one clock at a time")
	clock += 2
	for k = #later, 1, -1 do
		if clock >= later[k].at then
			table.remove(later, k).fn()
		end
	end
	assert(not world:FindFirstChild("GrandfatherClock") and not bound, "the clock clears itself away")
	print("Round clock checks passed")
end

-- Avatar Joint Upgrade: nothing in the game may lean on the joints it replaces. The one Motor6D made here is the Hose's
-- mount, which is a mechanical joint, not an avatar's.
do
	local made = 0
	local function audit(path: string)
		for _, entry in fs.readDir(path) do
			local file = path .. "/" .. entry
			if fs.isDir(file) then
				audit(file)
			elseif entry:match("%.luau$") then
				local source = fs.readFile(file):gsub("%-%-[^\n]*", "")
				assert(not source:find("AccessoryWeld"), file .. " expects legacy accessory welds")
				assert(not source:find("RigAttachment"), file .. " touches rig attachments, which retargeting owns")
				for _ in source:gmatch('Instance%.new%("Motor6D"%)') do
					made += 1
				end
				for name in source:gmatch("([%w_]+)%.C[01]%s*=[^=]") do
					assert(file:match("Equipment") and name == "joint", `{file} writes {name}'s C0 or C1`)
				end
			end
		end
	end
	audit("src")
	assert(made == 1, `only the Hose mount is a Motor6D, found {made}`)
	print("Avatar Joint Upgrade audit passed")
end
