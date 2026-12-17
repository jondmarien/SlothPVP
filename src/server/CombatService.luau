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
return function(b: Modules.Body, target: Modules.Body, dt: number?): boolean
	local r, v = b.root, target.root
	local now = time()
	local strike = r:GetAttribute("StrikeAt")
	local direct = strike > 0 and now >= strike
	local waveEnd = r:GetAttribute("WaveUntil")
	-- Include the step that crosses the end time, never a stale wave from an earlier step.
	local wave = waveEnd > 0 and now - (dt or 0) <= waveEnd and now >= r:GetAttribute("WaveNext")
	if not direct and not wave then
		return false
	end
	local w = S.Weapons[r:GetAttribute("Weapon")]
	local linger = w.lingerSeconds
	if not direct and not linger then
		return false
	end
	local params = filters[w.id]
	params.IncludeInstances = { v.Parent :: Model }
	params.ExcludeInstances = { r.Parent :: Model }
	local facing = Sim.unit(r.CFrame.LookVector)
	local origin = r.Position
	local range = W.reach[w.reach]
	local parts
	if direct then
		r:SetAttribute("StrikeAt", 0)
		local mid = origin + facing * range / 2
		local box = CFrame.lookAt(mid, mid + facing)
		parts = workspace:GetPartBoundsInBox(box, Vector3.new(range * 2, range * 2, range), params)
		if linger then
			r:SetAttribute("WaveOrigin", origin)
			r:SetAttribute("WaveFacing", facing)
			r:SetAttribute("WaveUntil", now + linger)
			r:SetAttribute("WaveNext", now + W.waveInterval)
		end
	else
		-- Sample once at full reach even if a simulation step straddles the end of the wave.
		if now >= waveEnd then
			r:SetAttribute("WaveUntil", 0)
		else
			r:SetAttribute("WaveNext", math.min(waveEnd, now + W.waveInterval))
		end
		origin = r:GetAttribute("WaveOrigin")
		facing = r:GetAttribute("WaveFacing")
		range *= math.clamp(1 - (waveEnd - now) / (linger :: number), 0, 1)
		parts = workspace:GetPartBoundsInRadius(origin, range, params)
	end
	params.IncludeInstances = {}
	params.ExcludeInstances = {}
	local delta = v.Position - origin
	if
		#parts == 0
		or delta.Magnitude > range
		or now < v:GetAttribute("LockUntil")
		or now < v:GetAttribute("InvulnerableUntil")
	then
		return false
	end
	local dir = if Sim.flat(delta).Magnitude < 0.01 then facing else Sim.unit(delta)
	-- The clap uses its horizontal swing arc. The disjoint wave also rejects targets above/below the cone.
	local angle = if direct then W.arcDegrees[w.arc] else W.cymbalsConeDegrees
	local direction = if direct or delta.Magnitude < 0.01 then dir else delta.Unit
	if direction:Dot(facing) < math.cos(math.rad(angle / 2)) - 0.0001 then
		return false
	end
	r:SetAttribute("WaveUntil", 0)
	Sim.launch(target, dir, w.power, w.killsMomentum == true)
	return true
end
