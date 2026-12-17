--!strict
-- WRATH (Royale), later milestone: survive bullet-hell projectiles that apply debuffs (Oil = slow, Glue = no jump,
-- Shocked = no attack). ROYALE crumbles inward in rings. Falling off costs one point. Highest score wins.
-- TODO(Francis): In Phase 2, respawn on the edge of the remaining rings. Gradually crumble the outer
-- 60% of the diameter so the playable radius shrinks from 60 to 24 studs by round end (Dec 17 decision).
-- Demon Time PRIDE: a player leading by 2+ points cannot sprint.

local ModeInterface = require(script.Parent.ModeInterface)

local WrathMode = {}
WrathMode.__index = WrathMode

function WrathMode.new(): ModeInterface.Mode
	-- TODO (Milestone 2): implement the ModeInterface for Wrath and Pride.
	return (setmetatable({ id = "Wrath" }, WrathMode) :: any) :: ModeInterface.Mode
end

return WrathMode
