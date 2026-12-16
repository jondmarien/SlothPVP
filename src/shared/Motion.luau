--!strict
-- Pure movement math shared by the server and every client, kept free of Roblox instances so the
-- acceleration / turn-speed A/B toggle (Config.Tuning.Movement.jukeInertia) can be unit tested.
-- Simulation.step and Fighters both read this module, so a flipped flag changes nothing else.

export type Feel = {
	acceleration: number, -- studs/s^2 toward the target velocity
	deceleration: number, -- studs/s^2 toward a stop
	turnSpeedDegrees: number, -- facing turn rate, degrees/s
	snapTurnSpeedDegrees: number, -- turn rate used instead when inertia is off
	inertia: boolean, -- the resolved A/B flag
}

local Motion = {}

-- One frame of the plane-velocity ramp. With inertia off the target velocity is used as-is, so
-- movement snaps; with it on the current velocity moves toward the target at the configured rate.
function Motion.ramp(prior: Vector3, target: Vector3, moving: boolean, feel: Feel, dt: number): Vector3
	if not feel.inertia then
		return target
	end
	local diff = target - prior
	local change = (if moving then feel.acceleration else feel.deceleration) * dt
	if diff.Magnitude <= change then
		return target
	end
	return prior + diff.Unit * change
end

-- Seconds the Character Controller Library should take to ramp to and from the target speed.
function Motion.rampTimes(speed: number, feel: Feel): (number, number)
	if not feel.inertia then
		return 0, 0
	end
	return speed / feel.acceleration, speed / feel.deceleration
end

-- Facing turn rate in degrees per second, and whether the facing constraint should be rigid
-- (snap to the target orientation) rather than rate limited.
function Motion.facing(feel: Feel): (number, boolean)
	if feel.inertia then
		return feel.turnSpeedDegrees, false
	end
	return feel.snapTurnSpeedDegrees, true
end

return table.freeze(Motion)
