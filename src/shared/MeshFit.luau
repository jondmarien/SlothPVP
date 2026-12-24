--!strict
-- Whether an imported mesh is the one that was modelled. An import scaled evenly is fine, because it is resized; one that
-- came in turned or squashed is not. Very thin parts lose a little to rounding, so the largest side gives them slack.
return function(actual: Vector3, built: Vector3): boolean
	local ratio = actual / built
	local low, high = math.min(ratio.X, ratio.Y, ratio.Z), math.max(ratio.X, ratio.Y, ratio.Z)
	local slack = math.max(built.X, built.Y, built.Z) * 0.02 * high
	local off = actual - built * (low + high) / 2
	return high / low < 1.05 or math.max(math.abs(off.X), math.abs(off.Y), math.abs(off.Z)) <= slack
end
