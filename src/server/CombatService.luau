--!strict
local Modules = require(game.ReplicatedStorage.SlothModules)
local S = Modules.Config
local Sim = Modules.Simulation
local W = S.Tuning.Weapon
local filters: { [string]: OverlapParams } = {}
for id in S.Weapons do
	filters[id] = OverlapParams.new()
end

-- There is exactly one possible victim. Consuming the strike/wave on contact
-- deduplicates limbs and prevents a second hit on the same fighter.
return function(b: Modules.Body, target: Modules.Body): boolean
	local r, v = b.root, target.root
	local now = time()
	local strike = r:GetAttribute("StrikeAt")
	local direct = strike > 0 and now >= strike
	local wave = now < r:GetAttribute("WaveUntil") and now >= r:GetAttribute("WaveNext")
	if not direct and not wave then
		return false
	end
	local w = S.Weapons[r:GetAttribute("Weapon")]
	local params = filters[w.id]
	params.IncludeInstances = { v.Parent :: Model }
	params.ExcludeInstances = { r.Parent :: Model }
	local facing = Sim.unit(r.CFrame.LookVector)
	local origin = r.Position
	local range = W.reach[w.reach]
	-- Captured when the clap fires, so a delayed wave can still be clipped to the swing that
	-- created it. The attacker may have moved or turned by the time the wave is re-checked.
	local waveFrom = origin
	local waveFacing = facing
	local parts
	if direct then
		r:SetAttribute("StrikeAt", 0)
		local mid = origin + facing * range / 2
		local box = CFrame.lookAt(mid, mid + facing)
		parts = workspace:GetPartBoundsInBox(box, Vector3.new(range * 2, range * 2, range), params)
		if w.lingerSeconds then
			r:SetAttribute("WaveOrigin", mid)
			r:SetAttribute("WaveFrom", origin)
			r:SetAttribute("WaveFacing", facing)
			r:SetAttribute("WaveUntil", now + w.lingerSeconds)
			r:SetAttribute("WaveNext", now + W.waveInterval)
		end
	else
		origin = r:GetAttribute("WaveOrigin")
		local storedFrom = r:GetAttribute("WaveFrom")
		local storedFacing = r:GetAttribute("WaveFacing")
		waveFrom = if typeof(storedFrom) == "Vector3" then storedFrom else origin
		waveFacing = if typeof(storedFacing) == "Vector3" then Sim.unit(storedFacing) else facing
		range = W.waveRadius
		parts = workspace:GetPartBoundsInRadius(origin, range, params)
		r:SetAttribute("WaveNext", now + W.waveInterval)
	end
	params.IncludeInstances = {}
	params.ExcludeInstances = {}
	local delta = v.Position - origin
	if #parts == 0 or delta.Magnitude > range or now < v:GetAttribute("LockUntil") then
		return false
	end
	if wave and not direct then
		-- The disjointed wave stays inside the clap that made it: no reach beyond the weapon and
		-- nothing behind the attacker. Without this a Low-reach Cymbals would out-reach itself.
		local from = Sim.flat(v.Position - waveFrom)
		if from.Magnitude > W.reach[w.reach] then
			return false
		end
		if from.Magnitude > 0.01 and from.Unit:Dot(waveFacing) < math.cos(math.rad(W.arcDegrees[w.arc] / 2)) then
			return false
		end
	end
	local dir = if Sim.flat(delta).Magnitude < 0.01 then facing else Sim.unit(delta)
	if direct and dir:Dot(facing) < math.cos(math.rad(W.arcDegrees[w.arc] / 2)) - 0.0001 then
		return false
	end
	r:SetAttribute("WaveUntil", 0)
	Sim.launch(target, dir, w.power, w.killsMomentum == true)
	return true
end
