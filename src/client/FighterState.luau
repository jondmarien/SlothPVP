--!strict
-- What each visible fighter is doing right now (speed, in the air, just jumped or landed), measured once per frame from
-- the replicated root. The effects and the pose layer both read it. Presentation only: it never writes to a character.
local Players = game:GetService("Players")
local PoseMath = require(game.ReplicatedStorage.SlothModules).PoseMath

export type State = {
	model: Model,
	root: BasePart,
	hum: Humanoid,
	style: string,
	weapon: string,
	playing: boolean,
	velocity: Vector3,
	speed: number, -- along the ground
	turn: number, -- radians/s, left is positive
	grounded: boolean,
	jumped: boolean, -- left the ground going up, this frame
	landed: number, -- fall speed on the frame it lands, else 0
	feet: Vector3,
	-- internal
	air: number,
	fall: number,
	yaw: number,
	params: RaycastParams,
}

local FighterState = {}
local states: { [Model]: State } = {}

local function create(model: Model, root: BasePart, hum: Humanoid): State
	local params = RaycastParams.new()
	params.ExcludeInstances = { model }
	return {
		model = model,
		root = root,
		hum = hum,
		style = "",
		weapon = "",
		playing = false,
		velocity = Vector3.zero,
		speed = 0,
		turn = 0,
		grounded = true,
		jumped = false,
		landed = 0,
		feet = root.Position,
		air = 0,
		fall = 0,
		yaw = 0,
		params = params,
	}
end
local function track(model: Model?, dt: number)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not model or not root or not hum then
		return
	end
	local known = states[model]
	local s = if known and known.root == root then known else create(model, root, hum)
	states[model] = s
	s.hum = hum
	s.style = root:GetAttribute("Style") or ""
	s.weapon = root:GetAttribute("Weapon") or ""
	s.playing = root:GetAttribute("Playing") == true
	local velocity = root.AssemblyLinearVelocity
	s.velocity = velocity
	s.speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local look = root.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local delta = (yaw - s.yaw + math.pi) % (2 * math.pi) - math.pi
	s.yaw = yaw
	s.turn = if dt > 0 then math.clamp(delta / dt, -20, 20) else 0
	local stand = hum.HipHeight + root.Size.Y / 2
	local touching = workspace:Raycast(root.Position, Vector3.new(0, -stand - 0.7, 0), s.params) ~= nil
	s.feet = root.Position - Vector3.yAxis * stand
	s.grounded, s.jumped, s.landed = PoseMath.contact(s.grounded, touching, s.air, velocity.Y, s.fall)
	s.air = if s.grounded then 0 else s.air + dt
	s.fall = if s.grounded then 0 else -velocity.Y
end

-- Called once per frame by the pose controller, before anything reads `list`.
function FighterState.step(dt: number)
	for model in states do
		if not model.Parent then
			states[model] = nil
		end
	end
	for _, p in Players:GetPlayers() do
		track(p.Character, dt)
	end
	track(workspace:FindFirstChild("Practice Bot") :: Model?, dt)
end

function FighterState.list(): { [Model]: State }
	return states
end

-- The other fighter in this 1v1: the nearest one playing.
function FighterState.rival(root: BasePart): State?
	local best, nearest = math.huge, nil :: State?
	for _, s in states do
		if s.root ~= root and s.playing then
			local d = (s.root.Position - root.Position).Magnitude
			if d < best then
				best, nearest = d, s
			end
		end
	end
	return nearest
end

return FighterState
