--!strict
-- WRATH (Royale), later milestone: survive bullet-hell projectiles that apply debuffs (Oil = slow, Glue = no jump,
-- Shocked = no attack) on a shrinking stage with a lethal outer ring. Falling off = -1 point; highest score wins.
-- Demon Time PRIDE: leading by 2+ points disables your jump.

local ModeInterface = require(script.Parent.ModeInterface)

local WrathMode = {}
WrathMode.__index = WrathMode

function WrathMode.new(): ModeInterface.Mode
	-- TODO (Milestone 2): implement the ModeInterface for Wrath and Pride.
	return (setmetatable({ id = "Wrath" }, WrathMode) :: any) :: ModeInterface.Mode
end

return WrathMode
