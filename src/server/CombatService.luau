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
	-- Check every simulation step. A roll can cross the cone in less than 0.1 seconds.
	if not direct and (waveEnd <= 0 or now - (dt or 0) > waveEnd) then
		return false
	end
	local w = S.Weapons[r:GetAttribute("Weapon")]
	local linger = w.lingerSeconds
	local facing = if direct then Sim.unit(r.CFrame.LookVector) else r:GetAttribute("WaveFacing")
	local origin = if direct then r.Position else r:GetAttribute("WaveOrigin")
	local range = W.reach[w.reach]
	if direct then
		r:SetAttribute("StrikeAt", 0)
		if linger then
			r:SetAttribute("WaveOrigin", origin)
			r:SetAttribute("WaveFacing", facing)
			r:SetAttribute("WaveUntil", now + linger)
		end
	else
		if not linger then
			return false
		end
		-- Sample once at full reach even if a simulation step straddles the end of the wave.
		if now >= waveEnd then
			r:SetAttribute("WaveUntil", 0)
		end
		range *= math.clamp(1 - (waveEnd - now) / linger, 0, 1)
	end
	-- Gluttony: a fat victim's body extends past its root, so pad reach and arc by the extra radius.
	-- Unchanged (zero padding) for every other fighter.
	local pad = S.Tuning.Gluttony.bodyRadius * (Sim.modifiers(v, now).hitbox - 1)
	-- Reject misses against the single opponent before issuing a spatial query.
	local delta = v.Position - origin
	if
		delta.Magnitude > range + pad
		or now < v:GetAttribute("LockUntil")
		or now < v:GetAttribute("InvulnerableUntil")
	then
		return false
	end
	local dir = if Sim.flat(delta).Magnitude < 0.01 then facing else Sim.unit(delta)
	-- The clap uses its horizontal swing arc. The disjoint wave also rejects targets above/below the cone.
	local angle = if direct then W.arcDegrees[w.arc] else W.cymbalsConeDegrees
	local direction = if direct or delta.Magnitude < 0.01 then dir else delta.Unit
	local slack = if pad > 0 then math.asin(math.clamp(pad / math.max(delta.Magnitude, 0.01), 0, 1)) else 0
	if direction:Dot(facing) < math.cos(math.min(math.pi, math.rad(angle / 2) + slack)) - 0.0001 then
		return false
	end
	local params = filters[w.id]
	params.IncludeInstances = { v.Parent :: Model }
	params.ExcludeInstances = { r.Parent :: Model }
	local parts
	if direct then
		local reach = range + pad
		local mid = origin + facing * reach / 2
		local box = CFrame.lookAt(mid, mid + facing)
		parts = workspace:GetPartBoundsInBox(box, Vector3.new(reach * 2, reach * 2, reach), params)
	else
		parts = workspace:GetPartBoundsInRadius(origin, range + pad, params)
	end
	params.IncludeInstances = {}
	params.ExcludeInstances = {}
	if #parts == 0 then
		return false
	end
	r:SetAttribute("WaveUntil", 0)
	Sim.launch(target, dir, w.power, w.killsMomentum == true)
	return true
end
