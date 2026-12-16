--!strict
-- LUST (Obby), later milestone: a random player starts Lovestruck, the other Satisfied. Lovestruck tags the
-- opponent to swap statuses; the tagged player is blown to the edge with 2s immobility. Most Satisfied time wins.
-- Demon Time ENVY: opponent Satisfied -> you are Enraged (infinite stamina); opponent Lovestruck -> Spiteful (half cooldown).

local ModeInterface = require(script.Parent.ModeInterface)

local LustMode = {}
LustMode.__index = LustMode

function LustMode.new(): ModeInterface.Mode
	-- TODO (Milestone 2): implement the ModeInterface for Lust and Envy.
	return (setmetatable({ id = "Lust" }, LustMode) :: any) :: ModeInterface.Mode
end

return LustMode
