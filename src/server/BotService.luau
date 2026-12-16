--!strict
local Players = game:GetService("Players")
local Pathfinding = game:GetService("PathfindingService")
local Modules = require(game.ReplicatedStorage.SlothModules)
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
	local function steer(pos: Vector3, goal: Vector3, hazard: boolean): Vector3
		local delta = Sim.flat(goal - pos)
		if delta.Magnitude < 0.7 then
			return Vector3.zero
		end
		if not hazard then
			return delta.Unit
		end
		local offset = Sim.flat(pos - A.center)
		local safe = A.trapDoorRadius + B.clearance
		local near = offset + delta.Unit * math.clamp(-offset:Dot(delta.Unit), 0, delta.Magnitude)
		if near.Magnitude > safe then
			return delta.Unit
		end
		-- Route around the hole even before its collision disappears from the navmesh.
		local radial = Sim.unit(offset)
		local tangent = radial:Cross(Vector3.yAxis)
		local sign = if delta:Dot(tangent) < 0 then -1 else 1
		local via = A.center + radial * safe + tangent * sign * safe * 0.62
		if not busy and (not destination or (destination - via).Magnitude > B.repathDistance) then
			busy = true
			destination = via
			table.clear(waypoints)
			task.spawn(function()
				local ok = pcall(function()
					path:ComputeAsync(pos, via)
				end)
				if done then
					return
				end
				if ok and path.Status == Enum.PathStatus.Success then
					waypoints = path:GetWaypoints()
				end
				busy = false
			end)
		end
		for _, pt in waypoints do
			local v = Sim.flat(pt.Position - pos)
			if v.Magnitude > 3 and v:Dot(via - pos) > 0 and (offset + v.Unit * 3).Magnitude >= safe then
				return v.Unit
			end
		end
		return Sim.unit(via - pos)
	end
	local function decide(b: Modules.Body, other: Modules.Body, apple: Vector3?, hazard: boolean)
		local r = b.root
		local pos = r.Position
		local enemy = other.root
		local gap = (enemy.Position - pos).Magnitude
		local weapon = S.Weapons[r:GetAttribute("Weapon")]
		local contest = not apple or (enemy.Position - apple).Magnitude < B.contestRadius
		local danger = enemy:GetAttribute("StrikeAt") > time()
			and gap < T.Weapon.reach[S.Weapons[enemy:GetAttribute("Weapon")].reach]
		local recovering = time() - r:GetAttribute("HitAt") < B.recovery
			or Sim.flat(pos - A.center).Magnitude > A.radius - A.edgeInset
		local goal = if recovering
			then A.center + Sim.unit(pos - A.center) * (A.trapDoorRadius + B.clearance)
			else apple or enemy.Position
		local attack = contest and gap <= T.Weapon.reach[weapon.reach] and not recovering
		if attack then
			goal = enemy.Position
		end
		local move = steer(pos, goal, hazard)
		if danger and not recovering then
			move = Sim.unit(enemy.Position - pos):Cross(Vector3.yAxis)
		end
		local landing = Sim.flat(pos - A.center) + move * T.Roll.distance[S.Styles[r:GetAttribute("Style")].roll]
		local roll = not recovering
			and (danger or (goal - pos).Magnitude > B.rollDistance)
			and landing.Magnitude < A.radius - A.edgeInset
			and (not hazard or landing.Magnitude > A.trapDoorRadius + B.clearance)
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
