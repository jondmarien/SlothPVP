--!strict
-- ENVY (Obby, Demon Time Lust): Lust, plus auras that follow the opponent's role. Opponent Satisfied ->
-- you are Enraged (double stamina regen, not infinite). Opponent Lovestruck -> you are Spiteful (half
-- swing cooldown). Simulation reads the Aura attribute; numbers live in Config.Tuning.Lust.
local Types = require(script.Parent.ModeInterface)
local Lust = require(script.Parent.LustMode)

return {
	new = function(): Types.Mode
		return Lust.new("Envy", true)
	end,
}
