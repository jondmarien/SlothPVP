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
-- Weapon data from design doc v2 and the pure movement / tiebreaker logic behind the A/B toggle.
local function pureChecks()
	local count = 0
	for _ in S.Weapons do
		count += 1
	end
	assert(count == 6, "expected 6 weapons, got " .. count)
	assert(S.Weapons.Scissors ~= nil, "Scissors missing")
	assert(S.Weapons.Scissors.reach == "Medium" and S.Weapons.Scissors.weight == "Low", "Scissors tiers")
	assert(S.Weapons.Scissors.power == "Low", "Scissors power")
	assert(S.Weapons.Scissors.arc == "Slice", "Scissors arc")
	assert(S.Weapons.Cymbals.reach == "Low" and S.Weapons.Cymbals.power == "Medium", "Cymbals tiers")
	assert(S.Tuning.Lust.autoSwapSeconds == 15, "Lust auto-swap")
	assert(S.Tuning.Lust.finalStretchSeconds == 10, "Lust final stretch")

	local M = Modules.Motion
	local on =
		{ acceleration = 90, deceleration = 120, turnSpeedDegrees = 540, snapTurnSpeedDegrees = 36000, inertia = true }
	local off =
		{ acceleration = 90, deceleration = 120, turnSpeedDegrees = 540, snapTurnSpeedDegrees = 36000, inertia = false }
	local prior, target = Vector3.zero, Vector3.new(20, 0, 0)
	-- Inertia on ramps toward the target at acceleration * dt.
	close(M.ramp(prior, target, true, on, 1 / 60).X, 90 / 60)
	-- Inertia off snaps straight to the target.
	close(M.ramp(prior, target, true, off, 1 / 60).X, 20)
	close(M.ramp(target, Vector3.zero, false, off, 1 / 60).Magnitude, 0)
	assert(M.ramp(prior, target, true, on, 1).X == 20, "full second reaches target")
	local accel, decel = M.rampTimes(20, on)
	close(accel, 20 / 90)
	close(decel, 20 / 120)
	assert(select(1, M.rampTimes(20, off)) == 0 and select(2, M.rampTimes(20, off)) == 0, "no ramp when off")
	assert(select(1, M.facing(on)) == 540 and select(2, M.facing(on)) == false, "inertia facing")
	assert(select(1, M.facing(off)) == 36000 and select(2, M.facing(off)) == true, "snap facing")

	-- The Workspace attribute overrides the config, and removing it restores the default (on).
	local saved = workspace:GetAttribute("JukeInertia")
	workspace:SetAttribute("JukeInertia", nil)
	assert(Sim.jukeInertia() == true, "toggle defaults on")
	-- ON: one frame of input ramps at acceleration * dt rather than reaching top speed.
	reset("Caveman", "StopSign")
	Sim.step(a, 1 / 60, Vector3.xAxis, false, false)
	close(a.drive.PlaneVelocity.X, T.Movement.acceleration / 60)
	-- OFF: the same frame snaps straight to the Caveman top speed.
	workspace:SetAttribute("JukeInertia", false)
	assert(Sim.jukeInertia() == false, "attribute turns it off")
	reset("Caveman", "StopSign")
	Sim.step(a, 1 / 60, Vector3.xAxis, false, false)
	close(a.drive.PlaneVelocity.X, T.Movement.speed.Caveman)
	workspace:SetAttribute("JukeInertia", nil)
	assert(Sim.jukeInertia() == true, "attribute removed restores config")
	reset("Caveman", "StopSign")
	Sim.step(a, 1 / 60, Vector3.xAxis, false, false)
	close(a.drive.PlaneVelocity.X, T.Movement.acceleration / 60)
	workspace:SetAttribute("JukeInertia", saved)

	-- Scissors only hits a thin slice. At (1.15, 0, -4) the target sits ~16 degrees off the facing
	-- axis: outside Scissors' 24-degree Slice (half-angle 12) but inside the Stop Sign's 40-degree
	-- Narrow swing (half-angle 20), at a range both weapons reach.
	for _, case in { { id = "Scissors", hit = false }, { id = "StopSign", hit = true } } do
		reset("Caveman", case.id)
		b.root.CFrame = frame * CFrame.new(1.15, 0, -4)
		a.root:SetAttribute("StrikeAt", time())
		assert(strike(a, b) == case.hit, case.id .. " thin slice")
	end
	reset("Caveman", "Scissors")
	b.root.CFrame = frame * CFrame.new(0, 0, -4)
	a.root:SetAttribute("StrikeAt", time())
	assert(strike(a, b), "Scissors straight hit")
	close(-b.root:GetAttribute("Push").Z, T.Weapon.knockbackSpeed.Low)

	-- The Cymbals wave stays inside the clap that made it. With Low reach (5) the 4-stud wave
	-- would otherwise reach 6.5 studs forward and 1.5 studs behind the attacker.
	local cymbals = S.Weapons.Cymbals
	local reach = T.Weapon.reach[cymbals.reach]
	close(reach, 5)
	-- Fire a clap that hits nothing, so only the lingering wave is live.
	local linger = cymbals.lingerSeconds or 0.5
	local function clap(): ()
		reset("Caveman", "Cymbals")
		b.root.CFrame = frame * CFrame.new(0, 0, -reach - 3)
		a.root:SetAttribute("StrikeAt", time())
		assert(not strike(a, b), "clap misses past reach")
		a.root:SetAttribute("WaveUntil", time() + linger)
	end
	-- Inside the intended area: a delayed hit still lands.
	clap()
	b.root.CFrame = frame * CFrame.new(0, 0, -3)
	a.root:SetAttribute("WaveNext", time())
	assert(strike(a, b), "wave hits inside reach")
	-- Beyond reach: no delayed hit from the wave.
	clap()
	b.root.CFrame = frame * CFrame.new(0, 0, -6)
	a.root:SetAttribute("WaveNext", time())
	assert(not strike(a, b), "wave does not reach past the weapon")
	-- Behind the attacker: no delayed hit from the wave.
	clap()
	b.root.CFrame = frame * CFrame.new(0, 0, 1)
	a.root:SetAttribute("WaveNext", time())
	assert(not strike(a, b), "wave does not reach behind")

	-- Sloth: the fighter who used less effort takes best two of three.
	local Sloth = Modules.Sloth
	local less = { DistanceTravelled = 10, WeaponSwings = 2, RollsUsed = 1 }
	local more = { DistanceTravelled = 90, WeaponSwings = 9, RollsUsed = 4 }
	assert(Sloth.compare(less, more).winner == 1, "less effort wins")
	assert(Sloth.compare(more, less).winner == 2, "less effort wins reversed")
	assert(Sloth.compare(less, less).winner == 0, "identical effort is a draw")
	-- Wins distance and rolls, loses swings.
	local split = { DistanceTravelled = 90, WeaponSwings = 2, RollsUsed = 4 }
	assert(Sloth.compare(less, split).winner == 1, "two of three wins")
	-- Wins swings only, so it is not a two-of-three win.
	local tieish = { DistanceTravelled = 10, WeaponSwings = 9, RollsUsed = 1 }
	assert(Sloth.compare(less, tieish).winner == 0, "one of three is a draw")
	assert(string.find(Sloth.decide("A", less, "B", more), "A wins") ~= nil, "Sloth names the winner")
end
local ran = false
Run:BindToSimulation(function()
	if ran or time() < 0.1 then
		return
	end
	ran = true
	exercise()
	pureChecks()
	print("M1 simulation checks passed: 6 styles, 6 weapons")
end, Enum.StepFrequency.Hz60)
Run.PostSimulation:Connect(function()
	if ran and a.root.Parent then
		(a.root.Parent :: Model):Destroy()
		local other = b.root.Parent :: Model
		other:Destroy()
	end
end)
