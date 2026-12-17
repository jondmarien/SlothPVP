--!strict
-- LUST (Obby), later milestone: a random player starts Lovestruck, the other Satisfied. Lovestruck tags the
-- opponent to swap statuses; the tagged player is blown to the edge with 2s immobility and becomes Lovestruck.
-- After 15s without a tag, Lovestruck auto-swaps. A tag in the final 10s resets the round clock to 18s.
-- Most time Satisfied wins. A tie goes to whoever finished Satisfied.
-- Demon Time ENVY: opponent Satisfied -> you are Enraged (double stamina regen); opponent Lovestruck -> you are
-- Spiteful (half weapon cooldown). Numbers live in Config.Tuning.Lust.

local ModeInterface = require(script.Parent.ModeInterface)

local LustMode = {}
LustMode.__index = LustMode

function LustMode.new(): ModeInterface.Mode
	-- TODO (Milestone 2): implement the ModeInterface for Lust and Envy.
	return (setmetatable({ id = "Lust" }, LustMode) :: any) :: ModeInterface.Mode
end

return LustMode
