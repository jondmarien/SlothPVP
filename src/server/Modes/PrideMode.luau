--!strict
-- PRIDE (Royale, Demon Time Wrath): Wrath, plus whoever leads by Tuning.Pride.leadMargin (2) or more
-- cannot sprint. Checked on the server every tick (so on every score change); Simulation caps the
-- leader's speed at Tuning.Pride.noSprintSpeedMultiplier. Rolling stays allowed (provisional).
local Types = require(script.Parent.ModeInterface)
local Wrath = require(script.Parent.WrathMode)

return {
	new = function(): Types.Mode
		return Wrath.new("Pride", true)
	end,
}
