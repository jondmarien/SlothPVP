--!strict
-- GREED (Arena): players collect the most apples that drop from the ceiling at random locations.
-- An apple arms 1s after dropping and stays until picked up; at most 2 apples exist at once.
-- Demon Time GLUTTONY (later): every 2 apples eaten adds a fat stage (slower, bigger hitbox); being hit removes one.

local ModeInterface = require(script.Parent.ModeInterface)

local GreedMode = {}
GreedMode.__index = GreedMode

function GreedMode.new(): ModeInterface.Mode
	-- TODO: implement Init/Start/OnHit/OnRingOut/GetScores/End for Greed (apple spawning, arming, pickups, scoring).
	-- TODO: Gluttony rules behind context.isDemonTime (later milestone).
	return (setmetatable({ id = "Greed" }, GreedMode) :: any) :: ModeInterface.Mode
end

return GreedMode
