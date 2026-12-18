--!strict
-- Loser-picks lifecycle plus the Forfeit remote (folded in here: both are between-round requests).
-- Every request is validated in order: rate limit, argument count and types, known ids, then whether it
-- is legal for this player right now. Rejected requests are dropped and counted.
local RS = game:GetService("ReplicatedStorage")
local Modules = require(RS.SlothModules)
local S = Modules.Config
local T = S.Tuning
local R = RS.Remotes

local PickService = {}
PickService.rejected = { rate = 0, args = 0, id = 0, state = 0 } :: { [string]: number }

local picker: Player? = nil
local options: { string } = {}
local choice: string? = nil
local gates: { [string]: { [Player]: number } } = { pick = {}, forfeit = {} }

local function reject(reason: string): ()
	PickService.rejected[reason] += 1
end
local function limited(kind: string, p: Player, cooldown: number): boolean
	local now = os.clock()
	if now < (gates[kind][p] or 0) then
		reject("rate")
		return true
	end
	gates[kind][p] = now + cooldown
	return false
end

-- Opens a pick for `who` (a player) from `legal`, which MatchRules computed for this round.
function PickService.open(who: Player, legal: { string })
	picker, options, choice = who, table.clone(legal), nil
end
function PickService.close()
	picker, options, choice = nil, {}, nil
end
function PickService.choice(): string?
	return choice
end

function PickService.bind(onForfeit: (Player) -> boolean)
	R.PickGame.OnServerEvent:Connect(function(p: Player, ...)
		if limited("pick", p, T.Pick.requestCooldown) then
			return
		end
		local id = ...
		if select("#", ...) ~= 1 or typeof(id) ~= "string" or #id > 16 then
			reject("args")
			return
		end
		if not S.Modes.games[id] then
			reject("id")
			return
		end
		if p ~= picker or choice ~= nil or not table.find(options, id) then
			reject("state")
			return
		end
		choice = id
	end)
	R.Forfeit.OnServerEvent:Connect(function(p: Player, ...)
		if limited("forfeit", p, T.Forfeit.requestCooldown) then
			return
		end
		if select("#", ...) ~= 0 then
			reject("args")
			return
		end
		if not onForfeit(p) then
			reject("state")
		end
	end)
end

function PickService.forget(p: Player)
	gates.pick[p], gates.forfeit[p] = nil, nil
	if picker == p then
		PickService.close()
	end
end

return PickService
