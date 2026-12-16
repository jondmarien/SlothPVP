--!strict
-- Only mapped by tests.project.json. Run this place in Studio and inspect Output.
local Run = game:GetService("RunService")
local Modules = require(game.ReplicatedStorage.SlothModules)
local S = Modules.Config
local Sim = Modules.Simulation
local strike = require(game.ServerScriptService.CombatService)
local T = S.Tuning
local function rig(x: number): Modules.Body
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.one
	root.CFrame = CFrame.new(x, 10, 0)
	root.Parent = model
	local hum = Instance.new("Humanoid")
	hum.RequiresNeck = false
	hum.EvaluateStateMachine = false
	hum.Parent = model
	local drive = Instance.new("LinearVelocity")
	drive.Parent = root
	local face = Instance.new("AlignOrientation")
	face.Parent = root
	model.Parent = workspace
	return { root = root, hum = hum, drive = drive, face = face }
end
local a, b = rig(0), rig(4)
local frame = CFrame.new(0, 10, 0)
local function close(actual: number, expected: number)
	assert(math.abs(actual - expected) < 0.005, string.format("got %.4f expected %.4f", actual, expected))
end
local function reset(style: string, weapon: string)
	Sim.reset(a, frame, 0, true, style, weapon)
	Sim.reset(b, frame * CFrame.new(0, 0, -4), 0, true, style, weapon)
	Sim.step(a, 0, Vector3.zero, false, false)
end
local controller = Instance.new("ControllerManager")
controller.RootPart = a.root
local ground = Instance.new("GroundController")
ground.Parent = controller
controller.Parent = a.root.Parent
local function exercise()
	for id, style in S.Styles do
		reset(id, "StopSign")
		Sim.step(a, 1, Vector3.xAxis, false, false)
		close(a.root:GetAttribute("Energy"), 100 - T.Stamina.drainPerSecond[style.stamina])
		close(a.drive.PlaneVelocity.X, T.Movement.speed[style.speed])
		Sim.step(a, 10, Vector3.xAxis, false, false)
		close(a.drive.PlaneVelocity.X, T.Movement.speed[style.speed] * 0.7)
		Sim.step(a, 2.5, Vector3.zero, false, false)
		close(a.root:GetAttribute("Energy"), 100)
		Sim.step(a, 1 / 60, Vector3.xAxis, true, false)
		close(a.root:GetAttribute("Energy"), 0)
		local seconds = a.root:GetAttribute("RollUntil") - time()
		close(a.drive.PlaneVelocity.X * seconds, T.Roll.distance[style.roll])
		reset(id, "StopSign")
		a.root:SetAttribute("Energy", 0)
		Sim.step(a, 1 / 60, Vector3.xAxis, true, false)
		assert(a.root:GetAttribute("RollUntil") > time(), "roll at zero")
		reset(id, "StopSign")
		Sim.step(a, 1 / 60, Vector3.xAxis, false, false, controller)
		assert(not a.drive.Enabled and not a.face.Enabled, "controller should own running")
		close(controller.BaseMoveSpeed, T.Movement.speed[style.speed])
		close(ground.AccelerationTime, controller.BaseMoveSpeed / T.Movement.acceleration)
		Sim.step(a, 1 / 60, Vector3.xAxis, true, false, controller)
		assert(a.drive.Enabled, "roll takes over horizontal motion")
	end
	for id, w in S.Weapons do
		reset("Caveman", id)
		Sim.step(a, 1 / 60, Vector3.zero, false, true)
		close(a.root:GetAttribute("Energy"), 100)
		local at = a.root:GetAttribute("StrikeAt")
		close(at - time(), w.windupSeconds or T.Weapon.startup[w.weight])
		close(a.root:GetAttribute("NextSwing") - at, w.reloadSeconds or T.Weapon.cooldown[w.weight])
		assert(not strike(a, b), "premature swing")
		b.root.AssemblyLinearVelocity = Vector3.xAxis * 20
		a.root:SetAttribute("StrikeAt", time())
		assert(strike(a, b), id)
		close(-b.root:GetAttribute("Push").Z, T.Weapon.knockbackSpeed[w.power])
		if w.killsMomentum then
			close(b.root:GetAttribute("Push").X, 0)
		end
		assert(not strike(a, b), "double hit")
		reset("Caveman", id)
		b.root.CFrame = frame * CFrame.new(0, 0, -T.Weapon.reach[w.reach] - 0.1)
		a.root:SetAttribute("StrikeAt", time())
		assert(not strike(a, b), "beyond reach")
		reset("Caveman", id)
		b.root.CFrame = frame * CFrame.new(0, 0, 4)
		a.root:SetAttribute("StrikeAt", time())
		assert(not strike(a, b), "rear hit")
		if w.lingerSeconds then
			close(a.root:GetAttribute("WaveUntil") - time(), w.lingerSeconds)
			b.root.CFrame = frame * CFrame.new(0, 0, -4)
			a.root:SetAttribute("WaveNext", time())
			assert(strike(a, b), "missed wave")
			assert(not strike(a, b), "repeated wave")
		end
	end
end
local ran = false
Run:BindToSimulation(function()
	if ran or time() < 0.1 then
		return
	end
	ran = true
	exercise()
	print("M1 simulation checks passed: 6 styles, 5 weapons")
end, Enum.StepFrequency.Hz60)
Run.PostSimulation:Connect(function()
	if ran and a.root.Parent then
		(a.root.Parent :: Model):Destroy()
		local other = b.root.Parent :: Model
		other:Destroy()
	end
end)
