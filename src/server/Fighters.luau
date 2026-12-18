--!strict
local Modules = require(game.ReplicatedStorage.SlothModules)
local S = Modules.Config
local Sim = Modules.Simulation
local Equip = require(script.Parent.Equipment)
local Fighters = {}

export type Fighter = {
	actor: Player | Model,
	player: Player?,
	model: Model,
	name: string,
	style: string,
	weapon: string,
	body: Modules.Body,
	wins: number,
	score: number,
	DistanceTravelled: number,
	WeaponSwings: number,
	RollsUsed: number,
	pose: CFrame?,
	lock: number,
	invuln: number?,
	playing: boolean,
	previous: Vector3?,
}
function Fighters.place(f: Fighter, pose: CFrame, lock: number, playing: boolean, invuln: number?)
	f.pose = pose
	f.lock = lock
	f.invuln = invuln
	f.playing = playing
	f.previous = nil
end
function Fighters.equip(f: Fighter, style: string, weapon: string)
	f.style = style
	f.weapon = weapon
	Equip(f.model, style, weapon)
end
function Fighters.new(c: Model, p: Player?, style: string, weapon: string): Fighter
	local root = c:WaitForChild("HumanoidRootPart") :: BasePart
	local hum = c:WaitForChild("Humanoid") :: Humanoid
	local anchor = Instance.new("Attachment")
	anchor.Name = "ArenaMotion"
	anchor.Parent = root
	local drive = Instance.new("LinearVelocity")
	drive.Name = "Drive"
	drive.Attachment0 = anchor
	drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	drive.RelativeTo = Enum.ActuatorRelativeTo.World
	drive.PrimaryTangentAxis = Vector3.xAxis
	drive.SecondaryTangentAxis = Vector3.zAxis
	drive.ForceLimitsEnabled = false
	drive.Parent = root
	local face = Instance.new("AlignOrientation")
	face.Name = "Facing"
	face.Mode = Enum.OrientationAlignmentMode.OneAttachment
	face.Attachment0 = anchor
	face.MaxTorque = math.huge
	face.Responsiveness = 60
	face.CFrame = root.CFrame.Rotation
	face.Parent = root
	Sim.applyFacing({ root = root, hum = hum, drive = drive, face = face })
	-- Avatar Settings can provision the controller after CharacterAdded.
	if p then
		task.spawn(function()
			local cm = c:FindFirstChildOfClass("ControllerManager") or c:WaitForChild("ControllerManager", 10)
			if not cm or not c.Parent then
				return
			end
			local abilities = require("@rbx/AvatarAbilities")
			-- Only the style and stamina should scale BaseMoveSpeed. In particular,
			-- the default Shift ability must not stack with auto-sprint.
			local running = abilities.getAbilityConfigurationForCharacter(c, "Running")
			if running then
				running:SetAttribute("SpeedMultiplier", 1)
			end
			-- removeAbilityForCharacter is exported but not documented; the documented fallback is
			-- unchecking these abilities in Avatar Settings. A failure only leaves the default hints.
			for _, name in S.Tuning.Movement.unusedAbilities do
				local ok, err = pcall(abilities.removeAbilityForCharacter, c, name)
				if not ok then
					warn("Could not remove CCL ability", name, err)
				end
			end
		end)
	end
	local f: Fighter = {
		actor = p or c,
		player = p,
		model = c,
		name = if p then p.DisplayName else c.Name,
		style = style,
		weapon = weapon,
		body = { root = root, hum = hum, drive = drive, face = face },
		wins = 0,
		score = 0,
		DistanceTravelled = 0,
		WeaponSwings = 0,
		RollsUsed = 0,
		pose = nil,
		lock = 0,
		playing = false,
		previous = nil,
	}
	Fighters.equip(f, style, weapon)
	Fighters.place(f, CFrame.new(S.Tuning.Match.lobby), 0, false)
	return f
end
function Fighters.prepare(f: Fighter)
	local r = f.body.root
	if f.pose then
		Sim.reset(f.body, f.pose, f.lock, f.playing, f.style, f.weapon, f.invuln)
		f.pose = nil
	elseif r:GetAttribute("Style") ~= f.style or r:GetAttribute("Weapon") ~= f.weapon then
		r:SetAttribute("Style", f.style)
		r:SetAttribute("Weapon", f.weapon)
	end
end
function Fighters.track(f: Fighter)
	local r = f.body.root
	if f.previous then
		f.DistanceTravelled += Sim.flat(r.Position - f.previous).Magnitude
	end
	f.previous = r.Position
	if r:GetAttribute("RollAt") == time() then
		f.RollsUsed += 1
	end
	if r:GetAttribute("SwingAt") == time() then
		f.WeaponSwings += 1
	end
end
return Fighters
