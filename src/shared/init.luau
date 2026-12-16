--!strict
-- Shared entry module for ReplicatedStorage.Shared (typed re-exports of Config data).

local Shared = {
	Tuning = require(script.Config.Tuning),
	Styles = require(script.Config.Styles),
	Weapons = require(script.Config.Weapons),
	Modes = require(script.Config.Modes),
}

return Shared
