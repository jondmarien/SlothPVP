--!strict
-- Pure, deterministic match rules. No Roblox instances: the server and the test place both run them.
local Modes = require(script.Parent.Config.Modes)
local Tuning = require(script.Parent.Config.Tuning)
local Sloth = require(script.Parent.Sloth)
local M = Tuning.Match

export type BaseId = Modes.BaseId
export type GameId = Modes.GameId
export type Outcome = "Win" | "Loss" | "Draw"
export type Played = { [string]: boolean }
export type MatchResult = { winner: number, sloth: boolean, verdict: Sloth.Verdict? }

local Rules = {}

function Rules.isDemonTime(round: number): boolean
	return round >= M.firstDemonTimeRound
end

-- The game a base pick plays in this round: its Demon Time variant in rounds 4-6.
function Rules.resolve(base: BaseId, round: number): GameId
	local def = Modes.games[base]
	return if Rules.isDemonTime(round) then def.variant else def.base
end

-- Base games whose game for this round has not been played yet this match, in config order.
function Rules.unplayed(round: number, played: Played): { BaseId }
	local out = {}
	for _, base in Modes.bases do
		if not played[Rules.resolve(base, round)] then
			table.insert(out, base)
		end
	end
	return out
end

-- What the round's loser may pick: unplayed games except their own most recent pick (per player).
-- If the exclusion would leave nothing, the unplayed set stands, so a pick is always possible.
function Rules.legalPicks(round: number, played: Played, lastPick: BaseId?): { BaseId }
	local pool = Rules.unplayed(round, played)
	local out = {}
	for _, base in pool do
		if base ~= lastPick then
			table.insert(out, base)
		end
	end
	return if #out > 0 then out else pool
end

function Rules.isLegal(round: number, played: Played, lastPick: BaseId?, choice: unknown): boolean
	if typeof(choice) ~= "string" then
		return false
	end
	return table.find(Rules.legalPicks(round, played, lastPick), choice :: any) ~= nil
end

function Rules.randomPick(options: { BaseId }, rng: Random): BaseId
	return options[rng:NextInteger(1, #options)]
end

-- Round 1 is random over the base games (rounds 1-3 are never Demon Time).
function Rules.firstGame(rng: Random): BaseId
	return Rules.randomPick(Rules.unplayed(1, {}), rng)
end

-- Consecutive-loss streak. A win relocks forfeit; a drawn round leaves the streak as it is.
function Rules.nextStreak(streak: number, outcome: Outcome): number
	if outcome == "Win" then
		return 0
	elseif outcome == "Loss" then
		return streak + 1
	end
	return streak
end

function Rules.canForfeit(streak: number): boolean
	return streak >= Tuning.Forfeit.lossStreak
end

function Rules.nextIdle(idle: number, moved: boolean): number
	return if moved then 0 else idle + 1
end

-- AFK termination after `round` ends. Returns nil to keep playing, "NoResult", or "AfkLoss" with the
-- losing fighter's index (1 or 2).
function Rules.afkOutcome(round: number, idle1: number, idle2: number): (string?, number)
	local a, b = idle1 >= Tuning.AFK.idleRounds, idle2 >= Tuning.AFK.idleRounds
	if not a and not b then
		return nil, 0
	end
	if (a and b) or round <= Tuning.AFK.noResultThroughRound then
		return "NoResult", 0
	end
	return "AfkLoss", if a then 1 else 2
end

-- After six rounds: most round wins, otherwise Sloth (least effort, best two of three, else a draw).
function Rules.matchResult(wins1: number, wins2: number, effort1: Sloth.Effort, effort2: Sloth.Effort): MatchResult
	if wins1 ~= wins2 then
		return { winner = if wins1 > wins2 then 1 else 2, sloth = false, verdict = nil }
	end
	local verdict = Sloth.compare(effort1, effort2)
	return { winner = verdict.winner, sloth = true, verdict = verdict }
end

-- Clock index (1-6 rounds, 7 = Midnight) and its ClockTime. Midnight only when Sloth decides.
function Rules.clock(round: number, sloth: boolean): (number, number)
	if sloth then
		return M.rounds + 1, M.endClockTime
	end
	local index = math.clamp(round, 1, M.rounds)
	return index, M.clockTimes[index]
end

function Rules.titleCard(index: number): string
	if index > M.rounds then
		return "MIDNIGHT"
	elseif index == 1 then
		return "DUSK"
	elseif index == M.firstDemonTimeRound then
		return "DEMON TIME"
	end
	return "ROUND " .. index
end

-- LUST: a tag in the final stretch resets (not extends) the round clock. nil = no change.
function Rules.lustTagClock(remaining: number): number?
	if remaining <= Tuning.Lust.finalStretchSeconds then
		return Tuning.Lust.finalResetSeconds
	end
	return nil
end

function Rules.lustAutoSwap(now: number, lastChange: number): boolean
	return now - lastChange >= Tuning.Lust.autoSwapSeconds
end

-- Most time Satisfied wins; a tie goes to whoever holds Satisfied at the end.
function Rules.lustWinner(time1: number, time2: number, holder: number): number
	if math.abs(time1 - time2) > 1e-6 then
		return if time1 > time2 then 1 else 2
	end
	return holder
end

-- GLUTTONY: one fat stage per applesPerStage apples, capped at the last stage.
function Rules.fatAfterApple(stage: number, progress: number): (number, number)
	progress += 1
	if progress >= Tuning.Gluttony.applesPerStage then
		return math.min(stage + 1, #Tuning.Gluttony.stages), 0
	end
	return stage, progress
end

function Rules.wrathScore(aliveSeconds: number, ringOuts: number): number
	return math.floor(aliveSeconds * Tuning.Wrath.scorePerSecond) - ringOuts * Tuning.Wrath.ringOutPenalty
end

-- PRIDE: the leader by leadMargin or more cannot sprint.
function Rules.prideCapped(score: number, rival: number): boolean
	return score - rival >= Tuning.Pride.leadMargin
end

-- Generic round winner from scores: 1, 2 or 0 for a draw.
function Rules.higher(score1: number, score2: number): number
	if score1 == score2 then
		return 0
	end
	return if score1 > score2 then 1 else 2
end

return table.freeze(Rules)
