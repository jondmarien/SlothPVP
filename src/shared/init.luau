--!strict
-- Shared entry module for ReplicatedStorage.Shared (typed re-exports of Config data).

local Shared = {
	Theme = require(script.Config.Theme),
	Tuning = require(script.Config.Tuning),
	Styles = require(script.Config.Styles),
	Weapons = require(script.Config.Weapons),
	Modes = require(script.Config.Modes),
	HeroMeshes = require(script.Config.HeroMeshes),
	WeaponMeshes = require(script.Config.WeaponMeshes),
	Grade = require(script.Config.Grade),
}

return Shared
