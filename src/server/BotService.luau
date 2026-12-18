--!strict
-- Practice bot. The mode says what it wants (BotHint: chase a goal, flee a threat, dodge bolts) and the
-- stage says where it may go (safe radius, trap door, obstacles), so the bot never branches on game ids.
local Players = game:GetService("Players")
local Pathfinding = game:GetService("PathfindingService")
local Modules = require(game.ReplicatedStorage.SlothModules)
local Types = require(script.Parent.Modes.ModeInterface)
local S = Modules.Config
local Sim = Modules.Simulation
local T = S.Tuning
local B, A = T.Bot, T.Arena
local Bot = {}
function Bot.spawn(): Model
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = S.Theme.mint
	desc.TorsoColor = S.Theme.panel
	local rig = Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	desc:Destroy()
	rig.Name = "Practice Bot"
	rig:PivotTo(CFrame.new(A.center + Vector3.yAxis * A.spawnHeight))
	rig.Parent = workspace
	return rig
end
function Bot.new()
	local path = Pathfinding:CreatePath({ AgentRadius = 2, AgentCanJump = false })
	local waypoints: { PathWaypoint } = {}
	local destination: Vector3? = nil
	local busy, done = false, false
	local blocked = path.Blocked:Connect(function()
		destination = nil
	end)
	local function plan(pos: Vector3, target: Vector3)
		if busy or (destination and (destination - target).Magnitude <= B.repathDistance) then
			return
		end
		busy = true
		destination = target
		task.spawn(function()
			local ok = pcall(function()
				path:ComputeAsync(pos, target)
			end)
			if done then
				return
			end
			waypoints = if ok and path.Status == Enum.PathStatus.Success then path:GetWaypoints() else {}
			busy = false
		end)
	end
	-- Follow the computed path from the nearest waypoint onward; fall back to a straight line.
	local function follow(pos: Vector3, target: Vector3): Vector3
		plan(pos, target)
		local best, first = math.huge, 1
		for i, pt in waypoints do
			local d = Sim.flat(pt.Position - pos).Magnitude
			if d < best then
				best, first = d, i
			end
		end
		for i = first, #waypoints do
			local v = Sim.flat(waypoints[i].Position - pos)
			if v.Magnitude > 2 then
				return v.Unit
			end
		end
		return Sim.unit(target - pos)
	end
	local function steer(pos: Vector3, goal: Vector3, stage: Types.StageApi): Vector3
		local delta = Sim.flat(goal - pos)
		if delta.Magnitude < 0.7 then
			return Vector3.zero
		end
		if stage.obstacles then
			return follow(pos, goal)
		end
		if not stage.blocked(stage.center) then
			return delta.Unit
		end
		-- Route around the open hole even before its collision disappears from the navmesh.
		local offset = Sim.flat(pos - stage.center)
		local safe = A.trapDoorRadius + B.clearance
		local near = offset + delta.Unit * math.clamp(-offset:Dot(delta.Unit), 0, delta.Magnitude)
		if near.Magnitude > safe then
			return delta.Unit
		end
		local radial = Sim.unit(offset)
		local tangent = radial:Cross(Vector3.yAxis)
		local sign = if delta:Dot(tangent) < 0 then -1 else 1
		return follow(pos, stage.center + radial * safe + tangent * sign * safe * 0.62)
	end
	local function decide(b: Modules.Body, other: Modules.Body, hint: Types.BotHint, stage: Types.StageApi)
		local r = b.root
		local pos = r.Position
		local enemy = other.root
		local gap = (enemy.Position - pos).Magnitude
		local weapon = S.Weapons[r:GetAttribute("Weapon")]
		local safe = stage.safeRadius()
		local offset = Sim.flat(pos - stage.center)
		local danger = enemy:GetAttribute("StrikeAt") > time()
			and gap < T.Weapon.reach[S.Weapons[enemy:GetAttribute("Weapon")].reach]
		local recovering = time() - r:GetAttribute("HitAt") < B.recovery or offset.Magnitude > safe
		local goal = hint.goal or enemy.Position
		if hint.flee then
			-- Run for the far side of the stage from the threat.
			goal = stage.center - Sim.unit(hint.flee - stage.center) * safe * 0.8
		end
		if recovering then
			goal = stage.center + Sim.unit(offset) * math.min(safe - 4, A.trapDoorRadius + B.clearance)
		end
		local attack = hint.attack and gap <= T.Weapon.reach[weapon.reach] and not recovering
		local move = steer(pos, goal, stage)
		local threats = hint.dodge or {}
		if (danger or #threats > 0) and not recovering then
			local from = if #threats > 0 then threats[1] else enemy.Position
			move = Sim.unit(from - pos):Cross(Vector3.yAxis)
			-- Sidestep toward the centre so dodging never walks off a shrinking stage.
			if move:Dot(-offset) < 0 then
				move = -move
			end
		end
		local landing = offset + move * T.Roll.distance[S.Styles[r:GetAttribute("Style")].roll]
		local roll = not recovering
			and (danger or #threats > 0 or (goal - pos).Magnitude > B.rollDistance)
			and landing.Magnitude < safe
			and not stage.blocked(stage.center + landing)
		return move, roll, attack
	end
	return {
		decide = decide,
		cleanup = function()
			done = true
			blocked:Disconnect()
			path:Destroy()
		end,
	}
end
return Bot
