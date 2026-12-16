--!strict
-- SLOTH: the tiebreaker for a match drawn after six rounds. Design doc v2: "the winner will be decided
-- by whoever used the least effort, according to three stats tracked over the entire match: distance
-- travelled, weapon swings, rolls used. Best two out of three."
-- Pure comparison with no Roblox state, so the server (and the tests) can run it.

export type Effort = {
	DistanceTravelled: number,
	WeaponSwings: number,
	RollsUsed: number,
}

export type Verdict = {
	-- 1 or 2 for the winner, 0 when the three stats are split and nobody takes two of three.
	winner: number,
	-- Per stat: 1 when the first fighter used less, 2 when the second did, 0 when equal.
	distance: number,
	swings: number,
	rolls: number,
}

local Sloth = {}

-- Lower is better for every stat: less distance, fewer swings and fewer rolls all mean less effort.
local function less(a: number, b: number): number
	if a < b then
		return 1
	elseif b < a then
		return 2
	end
	return 0
end

function Sloth.compare(a: Effort, b: Effort): Verdict
	local verdict: Verdict = {
		winner = 0,
		distance = less(a.DistanceTravelled, b.DistanceTravelled),
		swings = less(a.WeaponSwings, b.WeaponSwings),
		rolls = less(a.RollsUsed, b.RollsUsed),
	}
	local first, second = 0, 0
	for _, pick in { verdict.distance, verdict.swings, verdict.rolls } do
		if pick == 1 then
			first += 1
		elseif pick == 2 then
			second += 1
		end
	end
	if first >= 2 and second < 2 then
		verdict.winner = 1
	elseif second >= 2 and first < 2 then
		verdict.winner = 2
	end
	return verdict
end

function Sloth.decide(name1: string, a: Effort, name2: string, b: Effort): string
	local verdict = Sloth.compare(a, b)
	if verdict.winner == 1 then
		return name1 .. " wins the Sloth tiebreaker (less effort)"
	elseif verdict.winner == 2 then
		return name2 .. " wins the Sloth tiebreaker (less effort)"
	end
	return "Match drawn: Sloth could not split it"
end

return table.freeze(Sloth)
